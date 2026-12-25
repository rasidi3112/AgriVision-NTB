import 'dart:convert';

import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/services/gamification_service.dart';
import 'package:agrivision_ntb/services/offline_advisor.dart';
import 'package:agrivision_ntb/services/pdf_export_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a scan keeps the progress that was already saved', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      'gamification_data': json.encode({
        'total_xp': 250,
        'unlocked_badge_ids': ['registered', 'first_scan'],
        'badge_unlock_dates': <String, String>{},
        'total_scans': 4,
        'scan_streak': 2,
        'last_scan_date': yesterday.toIso8601String(),
      }),
    });
    final service = GamificationService();
    await service.recordScan();
    expect(service.data.totalXP, greaterThanOrEqualTo(255));
    expect(service.data.totalScans, 5);
    expect(service.data.scanStreak, 3);
  });

  test('builds a report for every status, also with an old short id', () async {
    await initializeDateFormatting('id');
    for (final status in DiagnosisStatus.values) {
      final bytes = await PdfExportService().buildScanReport(
        scanResult(id: '1', status: status),
      );
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });

  group('OfflineAdvisor', () {
    test('finds the disease in a question', () {
      expect(
        OfflineAdvisor.findDisease('Bagaimana mengatasi blas pada padi?')!.id,
        'rice_blast',
      );
      expect(OfflineAdvisor.findDisease('Harga gabah hari ini?'), isNull);
    });

    test('falls back to the scanned disease', () {
      final scan = scanResult();
      expect(
        OfflineAdvisor.answer('Obatnya apa?', scanned: scan.detectedDisease),
        contains('Blas'),
      );
      expect(OfflineAdvisor.answer('Obatnya apa?'), isNull);
    });
  });
}
