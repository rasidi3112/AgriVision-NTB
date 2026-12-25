// AgriVision NTB - App Provider
// Provider utama untuk state management aplikasi

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/scan_result.dart';
import '../models/treatment_schedule.dart';
import '../models/user.dart';
import '../services/gamification_service.dart';
import '../services/groq_service.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import '../services/sync_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider({
    LocalStorageService? storage,
    SyncService? sync,
    NotificationService? notifications,
  }) : _localStorage = storage ?? LocalStorageService(),
       _syncService = sync ?? SyncService(),
       _notificationService = notifications ?? NotificationService();

  final LocalStorageService _localStorage;
  final SyncService _syncService;
  final NotificationService _notificationService;
  final GamificationService _gamification = GamificationService();
  final GroqService _groq = GroqService();
  StreamSubscription<bool>? _connectivity;

  static const String _themeKey = 'theme_mode';
  static const String _shareKey = 'share_reports';

  User? _currentUser;
  User? get currentUser => _currentUser;

  List<ScanResult> _scanResults = [];
  List<ScanResult> get scanResults => List.unmodifiable(_scanResults);

  ScanResult? _currentScanResult;
  ScanResult? get currentScanResult => _currentScanResult;

  /// Every schedule, completed ones included, earliest first.
  List<TreatmentSchedule> _schedules = [];
  List<TreatmentSchedule> get schedules => List.unmodifiable(_schedules);

  /// Unfinished schedules. Overdue ones stay here until they are done.
  List<TreatmentSchedule> get upcomingSchedules =>
      _schedules.where((s) => !s.isCompleted).toList();

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  // True from the start, so that the first frame is the splash screen and not
  // the registration form.
  bool _isLoading = true;
  bool get isLoading => _isLoading;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  Map<String, dynamic> _statistics = {};
  Map<String, dynamic> get statistics => _statistics;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  /// Whether clear findings are shared anonymously for the outbreak map. Off
  /// until the farmer turns it on.
  bool _shareReports = false;
  bool get shareReports => _shareReports;

  /// Initialize the app
  Future<void> initialize() async {
    await _guard('notifications', () async {
      await _notificationService.initialize();
      await _notificationService.requestPermissions();
    });
    await _guard('stored data', () async {
      _notificationService.setNotificationsEnabled(
        await _localStorage.getNotificationSetting(),
      );
      _themeMode = await _localStorage.getSetting(_themeKey) == 'dark'
          ? ThemeMode.dark
          : ThemeMode.light;
      _shareReports = await _localStorage.getSetting(_shareKey) == '1';
      _currentUser = await _localStorage.getUser();
      await _reload();
    });
    await _guard('Groq key', () async {
      _hasGroqKey = await _groq.isConfigured;
    });
    await _guard('connectivity', () async {
      _isOnline = await _syncService.isOnline();
      _connectivity = _syncService.connectivityStream.listen((online) {
        _isOnline = online;
        notifyListeners();
        if (online) unawaited(syncPendingData());
      });
    });

    _isLoading = false;
    notifyListeners();
    if (_isOnline) unawaited(syncPendingData());
  }

  /// One failing part must not keep the others from loading.
  Future<void> _guard(String part, Future<void> Function() load) async {
    try {
      await load();
    } catch (error) {
      debugPrint('AppProvider: could not load $part: $error');
    }
  }

  Future<void> _reload() async {
    _scanResults = await _localStorage.getAllScanResults();
    _schedules = await _localStorage.getAllSchedules();
    _statistics = await _localStorage.getStatistics();
  }

  @override
  void dispose() {
    _connectivity?.cancel();
    super.dispose();
  }

  Future<void> setUser(User user) async {
    _currentUser = user;
    await _localStorage.saveUser(user);
    notifyListeners();
  }

  Future<void> updateUser(User user) => setUser(user);

  // ============ SCANS ============

  Future<void> addScanResult(ScanResult result) async {
    await _localStorage.saveScanResult(result);
    _scanResults.insert(0, result);
    await _refreshScanCounts();
    notifyListeners();
    if (_isOnline && _shareReports) unawaited(syncPendingData());
  }

  Future<void> deleteScanResult(ScanResult result) async {
    await _localStorage.deleteScanResult(result.id);
    await _localStorage.deleteLocalImage(result.imagePath);
    _scanResults.removeWhere((r) => r.id == result.id);
    if (_currentScanResult?.id == result.id) _currentScanResult = null;
    await _refreshScanCounts();
    notifyListeners();
  }

  /// Replaces a stored scan, for example after a delayed diagnosis.
  Future<void> _saveScan(ScanResult result) async {
    await _localStorage.saveScanResult(result);
    final index = _scanResults.indexWhere((r) => r.id == result.id);
    if (index != -1) _scanResults[index] = result;
    if (_currentScanResult?.id == result.id) _currentScanResult = result;
  }

  Future<void> _refreshScanCounts() async {
    _statistics = await _localStorage.getStatistics();
    final user = _currentUser;
    if (user == null) return;
    _currentUser = user.copyWith(
      totalScans: _statistics['total_scans'] as int,
      diseasesDetected: _statistics['diseases_detected'] as int,
    );
    await _localStorage.saveUser(_currentUser!);
  }

  void setCurrentScanResult(ScanResult? result) {
    _currentScanResult = result;
    notifyListeners();
  }

  Future<void> updateScanResultWithAIResponse(
    String scanId,
    String response,
  ) async {
    final index = _scanResults.indexWhere((r) => r.id == scanId);
    if (index == -1) return;
    await _saveScan(
      _scanResults[index].copyWith(aiConsultationResponse: response),
    );
    notifyListeners();
  }

  // ============ SCHEDULES ============

  Future<void> addTreatmentSchedule(TreatmentSchedule schedule) async {
    await _addSchedule(schedule);
    await _guard('progress', _gamification.recordScheduleCreated);
  }

  Future<void> _addSchedule(TreatmentSchedule schedule) async {
    await _localStorage.saveTreatmentSchedule(schedule);
    _schedules
      ..add(schedule)
      ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    _statistics = await _localStorage.getStatistics();
    notifyListeners();
    await _guard(
      'reminder',
      () => _notificationService.scheduleTreatmentReminder(schedule),
    );
  }

  /// Completes a schedule. A recurring one gets its next round.
  Future<void> completeSchedule(String scheduleId) async {
    final index = _schedules.indexWhere((s) => s.id == scheduleId);
    if (index == -1 || _schedules[index].isCompleted) return;

    final schedule = _schedules[index];
    await _localStorage.markScheduleCompleted(scheduleId);
    _schedules[index] = schedule.copyWith(
      isCompleted: true,
      completedDate: DateTime.now(),
    );
    _statistics = await _localStorage.getStatistics();
    notifyListeners();
    await _guard(
      'reminder',
      () => _notificationService.cancelTreatmentReminder(scheduleId),
    );

    await _guard('progress', _gamification.recordScheduleCompleted);

    final next = schedule.nextRound(const Uuid().v4());
    if (next != null) await _addSchedule(next);
  }

  Future<void> deleteSchedule(String scheduleId) async {
    await _localStorage.deleteSchedule(scheduleId);
    _schedules.removeWhere((s) => s.id == scheduleId);
    _statistics = await _localStorage.getStatistics();
    notifyListeners();
    await _guard(
      'reminder',
      () => _notificationService.cancelTreatmentReminder(scheduleId),
    );
  }

  // ============ SYNC ============

  /// Diagnoses scans made offline and sends reports when sharing is on.
  Future<SyncResult> syncPendingData() async {
    if (_isSyncing) return const SyncResult(skipped: SyncSkip.alreadyRunning);
    if (!await _syncService.isConfigured) {
      return const SyncResult(skipped: SyncSkip.notConfigured);
    }
    if (!_isOnline) return const SyncResult(skipped: SyncSkip.offline);

    _isSyncing = true;
    notifyListeners();
    try {
      final result = await _syncService.sync(
        List.of(_scanResults),
        shareReports: _shareReports,
        save: _saveScan,
      );
      if (result.changed > 0) await _refreshScanCounts();
      return result;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // ============ SETTINGS ============

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.light
        ? ThemeMode.dark
        : ThemeMode.light;
    notifyListeners();
    await _localStorage.setSetting(_themeKey, _themeMode.name);
  }

  /// Whether a Groq key is saved on this phone.
  bool _hasGroqKey = false;
  bool get hasGroqKey => _hasGroqKey;

  /// Checks the key with Groq before saving it. Throws [ApiException].
  Future<void> saveGroqKey(String key) async {
    await _groq.verify(key);
    await _groq.saveKey(key);
    _hasGroqKey = true;
    notifyListeners();
    if (_isOnline) unawaited(syncPendingData());
  }

  Future<void> removeGroqKey() async {
    await _groq.removeKey();
    _hasGroqKey = false;
    notifyListeners();
  }

  Future<void> setShareReports(bool value) async {
    _shareReports = value;
    notifyListeners();
    await _localStorage.setSetting(_shareKey, value ? '1' : '0');
    if (value && _isOnline) unawaited(syncPendingData());
  }

  /// Logout: remove everything about this user from the phone.
  Future<void> logout() async {
    for (final scan in _scanResults) {
      await _localStorage.deleteLocalImage(scan.imagePath);
    }
    await _localStorage.clearAllData();
    await _guard('reminders', _notificationService.cancelAllNotifications);
    await _guard('progress', _gamification.resetData);
    await _guard('Groq key', _groq.removeKey);
    _hasGroqKey = false;
    _currentUser = null;
    _currentScanResult = null;
    _scanResults = [];
    _schedules = [];
    _statistics = {};
    _themeMode = ThemeMode.light;
    _shareReports = false;
    notifyListeners();
  }
}
