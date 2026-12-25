// AgriVision NTB - Sync Service
// Mendiagnosis scan yang tertunda dan mengirim laporan anonim.

import 'package:connectivity_plus/connectivity_plus.dart';

import '../models/scan_result.dart';
import 'api_client.dart';
import 'diagnosis_service.dart';
import 'groq_service.dart';

class SyncService {
  SyncService({ApiClient? api, DiagnosisService? diagnosis, GroqService? groq})
    : _api = api ?? ApiClient(),
      _groq = groq ?? GroqService(),
      _diagnosis = diagnosis ?? DiagnosisService(api: api);

  final ApiClient _api;
  final DiagnosisService _diagnosis;
  final GroqService _groq;

  Future<bool> get isConfigured async =>
      _api.isConfigured || await _groq.isConfigured;

  Future<bool> isOnline() async =>
      await Connectivity().checkConnectivity() != ConnectivityResult.none;

  Stream<bool> get connectivityStream => Connectivity().onConnectivityChanged
      .map((result) => result != ConnectivityResult.none)
      .distinct();

  /// Classifies pending scans and, when [shareReports] is on, reports clear
  /// findings. [save] is called for every scan that changed.
  Future<SyncResult> sync(
    List<ScanResult> scans, {
    required bool shareReports,
    required Future<void> Function(ScanResult scan) save,
  }) async {
    var diagnosed = 0;
    var reported = 0;
    var failed = 0;

    for (var scan in scans) {
      if (scan.isPending) {
        final updated = await _diagnosis.retry(scan);
        if (updated == null) {
          failed++;
          continue;
        }
        scan = updated;
        await save(scan);
        diagnosed++;
      }
      // Reports need the shared server; a Groq key alone cannot collect them.
      if (shareReports &&
          _api.isConfigured &&
          scan.canBeReported &&
          !scan.isSynced) {
        try {
          await _api.postJson('/api/v1/reports', reportFor(scan));
          await save(scan.copyWith(isSynced: true));
          reported++;
        } on ApiException {
          failed++;
        }
      }
    }
    return SyncResult(diagnosed: diagnosed, reported: reported, failed: failed);
  }

  /// The anonymous report: no name, photo, or exact position. The position is
  /// rounded to 0.01 degree, about 1 km, before it leaves the phone.
  static Map<String, dynamic> reportFor(ScanResult scan) => {
    'id': scan.id,
    'scanned_at': scan.scanDate.toUtc().toIso8601String(),
    'latitude': _round(scan.latitude),
    'longitude': _round(scan.longitude),
    'plant': scan.plantType,
    'disease_id': scan.detectedDisease!.id,
    'disease_name': scan.detectedDisease!.nameIndonesia,
    'confidence': scan.confidenceScore.clamp(0, 100),
    'severity': scan.severityPercentage.clamp(0, 100),
  };

  static double _round(double value) => (value * 100).round() / 100;
}

class SyncResult {
  final int diagnosed;
  final int reported;
  final int failed;

  /// Set when nothing was attempted.
  final SyncSkip? skipped;

  const SyncResult({
    this.diagnosed = 0,
    this.reported = 0,
    this.failed = 0,
    this.skipped,
  });

  bool get success => skipped == null && failed == 0;
  int get changed => diagnosed + reported;
}

enum SyncSkip { alreadyRunning, offline, notConfigured }
