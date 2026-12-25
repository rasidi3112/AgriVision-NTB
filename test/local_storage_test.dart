import 'dart:io';

import 'package:agrivision_ntb/models/farm.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/models/treatment_schedule.dart';
import 'package:agrivision_ntb/services/local_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

TreatmentSchedule schedule(String id, DateTime date) => TreatmentSchedule(
  id: id,
  scanResultId: '',
  treatmentName: 'Semprot',
  treatmentType: 'fungisida',
  description: '',
  dosage: '2 g/liter',
  scheduledDate: date,
  recurrence: RecurrenceType.weekly,
  priority: SchedulePriority.high,
  tags: const ['padi'],
);

void main() {
  useTestDatabase();
  final storage = LocalStorageService();

  test('stores every field of a schedule', () async {
    await storage.saveTreatmentSchedule(schedule('1', DateTime(2027, 1, 5, 7)));
    final saved = (await storage.getAllSchedules()).single;
    expect(saved.recurrence, RecurrenceType.weekly);
    expect(saved.priority, SchedulePriority.high);
    expect(saved.tags, ['padi']);
    expect(saved.scheduledDate, DateTime(2027, 1, 5, 7));
  });

  test('stores a scan with its diagnosis status', () async {
    await storage.saveScanResult(scanResult());
    await storage.saveScanResult(
      scanResult(
        id: 'scan-0002',
        status: DiagnosisStatus.pending,
        diseaseId: null,
      ),
    );
    final statuses = {
      for (final scan in await storage.getAllScanResults())
        scan.id: scan.status,
    };
    expect(statuses, {
      'scan-0001': DiagnosisStatus.diseased,
      'scan-0002': DiagnosisStatus.pending,
    });
    final statistics = await storage.getStatistics();
    expect(statistics['total_scans'], 2);
    expect(statistics['diseases_detected'], 1);
    expect(statistics['pending_diagnosis'], 1);
  });

  test('deleting a farm also deletes its activities', () async {
    await storage.saveFarm({
      'id': 'f1',
      'user_id': 'u1',
      'name': 'Sawah',
      'plant_type': 'padi',
      'area': 0.5,
      'status': FarmStatus.flowering.name,
    });
    final farm = Farm.fromDatabase((await storage.getFarms()).single);
    expect(farm.status, FarmStatus.flowering);
    await storage.saveFarmActivity(
      FarmActivity(
        id: 'a1',
        farmId: 'f1',
        date: DateTime(2027, 1, 2),
        type: ActivityType.fertilizing,
        description: 'Urea',
        cost: 150000,
      ),
    );
    expect((await storage.getFarmActivities('f1')).single.cost, 150000);
    await storage.deleteFarm('f1');
    expect(await storage.getFarmActivities('f1'), isEmpty);
  });

  test('upgrades a version 2 database without losing data', () async {
    final folder = await Directory.systemTemp.createTemp('agrivision');
    addTearDown(() => folder.delete(recursive: true));
    final path = '${folder.path}/old.db';
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE scan_results (id TEXT PRIMARY KEY, image_path TEXT, '
            'cloud_image_url TEXT, scan_date TEXT, latitude REAL, '
            'longitude REAL, location_name TEXT, plant_type TEXT, '
            'disease_data TEXT, confidence_score REAL, severity_level INTEGER, '
            'severity_percentage REAL, is_synced INTEGER, ai_response TEXT, '
            'treatments TEXT)',
          );
          await db.execute(
            'CREATE TABLE treatment_schedules (id TEXT PRIMARY KEY, '
            'scan_result_id TEXT, treatment_name TEXT, treatment_type TEXT, '
            'description TEXT, dosage TEXT, scheduled_date TEXT, '
            'completed_date TEXT, is_completed INTEGER, '
            'notification_enabled INTEGER, notes TEXT, '
            'reminder_days_before INTEGER)',
          );
          await db.execute('CREATE TABLE pending_uploads (id TEXT)');
          for (final (id, confidence) in [('failed', 0), ('good', 93)]) {
            await db.insert('scan_results', {
              'id': id,
              'image_path': '/x.jpg',
              'scan_date': '2026-01-05T08:00:00.000',
              'confidence_score': confidence,
              'severity_level': 0,
            });
          }
        },
      ),
    );
    await old.close();

    LocalStorageService.testDatabasePath = path;
    final statuses = {
      for (final scan in await storage.getAllScanResults())
        scan.id: scan.status,
    };
    // Version 1 showed the failed scan as a healthy plant.
    expect(statuses, {
      'failed': DiagnosisStatus.pending,
      'good': DiagnosisStatus.healthy,
    });
    await storage.saveTreatmentSchedule(schedule('1', DateTime(2027)));
    expect(await storage.getAllSchedules(), hasLength(1));
    await storage.setSetting('theme_mode', 'dark');
    expect(await storage.getSetting('theme_mode'), 'dark');
  });
}
