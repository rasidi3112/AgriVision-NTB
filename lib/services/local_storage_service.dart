/// AgriVision NTB - Local Storage Service
/// Service untuk offline mode dan penyimpanan lokal
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import '../models/farm.dart';
import '../models/scan_result.dart';
import '../models/treatment_schedule.dart';
import '../models/user.dart';

class LocalStorageService {
  static Database? _database;
  static const String _dbName = 'agrivision_ntb.db';
  static const int _dbVersion = 3;

  /// Set by tests to use a database outside the documents folder.
  @visibleForTesting
  static String? testDatabasePath;

  @visibleForTesting
  static Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  /// Initialize database
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath =
        testDatabasePath ??
        path.join((await getApplicationDocumentsDirectory()).path, _dbName);

    return await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        village TEXT,
        district TEXT,
        regency TEXT,
        latitude REAL,
        longitude REAL,
        profile_image TEXT,
        farm_types TEXT,
        farm_area REAL,
        registered_at TEXT,
        total_scans INTEGER DEFAULT 0,
        diseases_detected INTEGER DEFAULT 0
      )
    ''');

    // Scan results table (for offline storage)
    await db.execute('''
      CREATE TABLE scan_results (
        id TEXT PRIMARY KEY,
        image_path TEXT NOT NULL,
        cloud_image_url TEXT,
        scan_date TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        location_name TEXT,
        plant_type TEXT,
        diagnosis_status TEXT,
        disease_data TEXT,
        confidence_score REAL,
        severity_level INTEGER,
        severity_percentage REAL,
        is_synced INTEGER DEFAULT 0,
        ai_response TEXT,
        treatments TEXT
      )
    ''');

    // Treatment schedules table
    await db.execute('''
      CREATE TABLE treatment_schedules (
        id TEXT PRIMARY KEY,
        scan_result_id TEXT,
        treatment_name TEXT NOT NULL,
        treatment_type TEXT,
        description TEXT,
        dosage TEXT,
        scheduled_date TEXT NOT NULL,
        completed_date TEXT,
        is_completed INTEGER DEFAULT 0,
        notification_enabled INTEGER DEFAULT 1,
        notes TEXT,
        reminder_days_before INTEGER DEFAULT 1,
        recurrence INTEGER DEFAULT 0,
        priority INTEGER DEFAULT 1,
        weather_sensitive INTEGER DEFAULT 0,
        linked_farm_id TEXT,
        reminder_minutes_before INTEGER DEFAULT 30,
        tags TEXT,
        FOREIGN KEY (scan_result_id) REFERENCES scan_results (id)
      )
    ''');

    // Farms table (for user's farm management)
    await db.execute('''
      CREATE TABLE farms (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        plant_type TEXT NOT NULL,
        area REAL NOT NULL,
        latitude REAL,
        longitude REAL,
        village TEXT,
        district TEXT,
        regency TEXT,
        planting_date TEXT,
        current_growth_stage TEXT,
        status TEXT DEFAULT 'active',
        notes TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    await _createVersion3Tables(db);
  }

  Future<void> _createVersion3Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS farm_activities (
        id TEXT PRIMARY KEY,
        farm_id TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        description TEXT,
        cost REAL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migration from version 1 to 2: Add farms table
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS farms (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          name TEXT NOT NULL,
          plant_type TEXT NOT NULL,
          area REAL NOT NULL,
          latitude REAL,
          longitude REAL,
          village TEXT,
          district TEXT,
          regency TEXT,
          planting_date TEXT,
          current_growth_stage TEXT,
          status TEXT DEFAULT 'active',
          notes TEXT,
          created_at TEXT,
          updated_at TEXT
        )
      ''');
    }

    // Version 3: the schedule columns that the app already wrote but the table
    // never had, the diagnosis status, and the settings and activity tables.
    if (oldVersion < 3) {
      const columns = {
        'recurrence': 'INTEGER DEFAULT 0',
        'priority': 'INTEGER DEFAULT 1',
        'weather_sensitive': 'INTEGER DEFAULT 0',
        'linked_farm_id': 'TEXT',
        'reminder_minutes_before': 'INTEGER DEFAULT 30',
        'tags': 'TEXT',
      };
      for (final column in columns.entries) {
        await db.execute(
          'ALTER TABLE treatment_schedules '
          'ADD COLUMN ${column.key} ${column.value}',
        );
      }
      await db.execute(
        'ALTER TABLE scan_results ADD COLUMN diagnosis_status TEXT',
      );
      // Same rule as ScanResult: a score of zero was never analyzed.
      await db.execute('''
        UPDATE scan_results SET diagnosis_status = CASE
          WHEN COALESCE(confidence_score, 0) = 0 THEN 'pending'
          WHEN disease_data IS NOT NULL THEN 'diseased'
          ELSE 'healthy'
        END
      ''');
      await db.execute('DROP TABLE IF EXISTS pending_uploads');
      await _createVersion3Tables(db);
    }
  }

  // ============ USER METHODS ============

  Future<void> saveUser(User user) async {
    final db = await database;
    await db.insert('users', {
      ...user.toJson(),
      'farm_types': json.encode(user.farmTypes),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<User?> getUser() async {
    final db = await database;
    final results = await db.query('users', limit: 1);
    if (results.isEmpty) return null;

    final userData = results.first;
    return User.fromJson({
      ...userData,
      'farm_types': json.decode(userData['farm_types'] as String? ?? '[]'),
    });
  }

  // ============ SCAN RESULT METHODS ============

  Future<void> saveScanResult(ScanResult result) async {
    final db = await database;
    await db.insert('scan_results', {
      'id': result.id,
      'image_path': result.imagePath,
      'cloud_image_url': result.cloudImageUrl,
      'scan_date': result.scanDate.toIso8601String(),
      'latitude': result.latitude,
      'longitude': result.longitude,
      'location_name': result.locationName,
      'plant_type': result.plantType,
      'diagnosis_status': result.status.name,
      'disease_data': result.detectedDisease != null
          ? json.encode(result.detectedDisease!.toJson())
          : null,
      'confidence_score': result.confidenceScore,
      'severity_level': result.severityLevel.index,
      'severity_percentage': result.severityPercentage,
      'is_synced': result.isSynced ? 1 : 0,
      'ai_response': result.aiConsultationResponse,
      'treatments': result.recommendedTreatments != null
          ? json.encode(
              result.recommendedTreatments!.map((t) => t.toJson()).toList(),
            )
          : null,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ScanResult>> getAllScanResults() async {
    final db = await database;
    final results = await db.query('scan_results', orderBy: 'scan_date DESC');

    return results.map((row) => _rowToScanResult(row)).toList();
  }

  Future<void> deleteScanResult(String id) async {
    final db = await database;
    await db.delete('scan_results', where: 'id = ?', whereArgs: [id]);
  }

  ScanResult _rowToScanResult(Map<String, dynamic> row) {
    return ScanResult.fromJson({
      'id': row['id'],
      'image_path': row['image_path'],
      'cloud_image_url': row['cloud_image_url'],
      'scan_date': row['scan_date'],
      'latitude': row['latitude'],
      'longitude': row['longitude'],
      'location_name': row['location_name'],
      'plant_type': row['plant_type'],
      'diagnosis_status': row['diagnosis_status'],
      'disease': row['disease_data'] != null
          ? json.decode(row['disease_data'])
          : null,
      'confidence_score': row['confidence_score'],
      'severity_level': row['severity_level'],
      'severity_percentage': row['severity_percentage'],
      'is_synced': row['is_synced'] == 1,
      'ai_response': row['ai_response'],
      'treatments': row['treatments'] != null
          ? json.decode(row['treatments'])
          : null,
    });
  }

  // ============ TREATMENT SCHEDULE METHODS ============

  Future<void> saveTreatmentSchedule(TreatmentSchedule schedule) async {
    final db = await database;
    await db.insert(
      'treatment_schedules',
      schedule.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TreatmentSchedule>> getAllSchedules() async {
    final db = await database;
    final results = await db.query(
      'treatment_schedules',
      orderBy: 'scheduled_date ASC',
    );

    return results.map((row) => TreatmentSchedule.fromJson(row)).toList();
  }

  Future<void> deleteSchedule(String id) async {
    final db = await database;
    await db.delete('treatment_schedules', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markScheduleCompleted(String id) async {
    final db = await database;
    await db.update(
      'treatment_schedules',
      {'is_completed': 1, 'completed_date': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ============ IMAGE STORAGE METHODS ============

  Future<String> saveImageLocally(File imageFile) async {
    final directory = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(path.join(directory.path, 'leaf_images'));

    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final fileName = 'leaf_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedPath = path.join(imagesDir.path, fileName);

    await imageFile.copy(savedPath);
    return savedPath;
  }

  Future<void> deleteLocalImage(String imagePath) async {
    final file = File(imagePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // ============ STATISTICS ============

  Future<Map<String, dynamic>> getStatistics() async {
    final db = await database;

    final totalScans =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM scan_results'),
        ) ??
        0;

    final diseasesDetected =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM scan_results WHERE diagnosis_status = 'diseased'",
          ),
        ) ??
        0;

    final pendingDiagnosis =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM scan_results WHERE diagnosis_status = 'pending'",
          ),
        ) ??
        0;

    final upcomingTreatments =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM treatment_schedules WHERE is_completed = 0',
          ),
        ) ??
        0;

    return {
      'total_scans': totalScans,
      'diseases_detected': diseasesDetected,
      'pending_diagnosis': pendingDiagnosis,
      'upcoming_treatments': upcomingTreatments,
    };
  }

  // ============ FARM METHODS ============

  Future<void> saveFarm(Map<String, dynamic> farm) async {
    final db = await database;
    farm['created_at'] ??= DateTime.now().toIso8601String();
    farm['updated_at'] = DateTime.now().toIso8601String();
    await db.insert(
      'farms',
      farm,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getFarms({String? userId}) async {
    final db = await database;
    if (userId != null) {
      return await db.query(
        'farms',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );
    }
    return await db.query('farms', orderBy: 'created_at DESC');
  }

  Future<Map<String, dynamic>?> getFarmById(String id) async {
    final db = await database;
    final results = await db.query(
      'farms',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<void> updateFarm(String id, Map<String, dynamic> updates) async {
    final db = await database;
    updates['updated_at'] = DateTime.now().toIso8601String();
    await db.update('farms', updates, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteFarm(String id) async {
    final db = await database;
    await db.delete('farms', where: 'id = ?', whereArgs: [id]);
    await db.delete('farm_activities', where: 'farm_id = ?', whereArgs: [id]);
  }

  Future<int> getFarmCount({String? userId}) async {
    final db = await database;
    if (userId != null) {
      return Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM farms WHERE user_id = ?', [
              userId,
            ]),
          ) ??
          0;
    }
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM farms'),
        ) ??
        0;
  }

  // ============ FARM ACTIVITIES ============

  Future<void> saveFarmActivity(FarmActivity activity) async {
    final db = await database;
    await db.insert('farm_activities', {
      'id': activity.id,
      'farm_id': activity.farmId,
      'date': activity.date.toIso8601String(),
      'type': activity.type.name,
      'description': activity.description,
      'cost': activity.cost,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<FarmActivity>> getFarmActivities(String farmId) async {
    final db = await database;
    final rows = await db.query(
      'farm_activities',
      where: 'farm_id = ?',
      whereArgs: [farmId],
      orderBy: 'date DESC',
    );
    return [
      for (final row in rows)
        FarmActivity(
          id: row['id'] as String,
          farmId: row['farm_id'] as String,
          date: DateTime.parse(row['date'] as String),
          type:
              ActivityType.values.asNameMap()[row['type']] ??
              ActivityType.other,
          description: row['description'] as String? ?? '',
          cost: (row['cost'] as num?)?.toDouble(),
        ),
    ];
  }

  Future<void> deleteFarmActivity(String id) async {
    final db = await database;
    await db.delete('farm_activities', where: 'id = ?', whereArgs: [id]);
  }

  // ============ SETTINGS ============

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveNotificationSetting(bool enabled) =>
      setSetting('notifications_enabled', enabled ? '1' : '0');

  /// Notifications are on until the user turns them off.
  Future<bool> getNotificationSetting() async =>
      await getSetting('notifications_enabled') != '0';

  // ============ CLEAR ALL DATA (LOGOUT) ============

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('users');
    await db.delete('scan_results');
    await db.delete('treatment_schedules');
    await db.delete('farms');
    await db.delete('farm_activities');
    await db.delete('app_settings');
  }
}
