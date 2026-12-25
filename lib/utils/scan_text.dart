// AgriVision NTB - Teks hasil scan
// Kalimat yang sama untuk beranda, riwayat, hasil scan, dan sinkronisasi.

import 'package:easy_localization/easy_localization.dart';

import '../models/scan_result.dart';
import '../services/sync_service.dart';

String scanTitle(ScanResult scan) {
  final name = scan.detectedDisease?.nameIndonesia;
  switch (scan.status) {
    case DiagnosisStatus.pending:
      return 'scan.pending_title'.tr();
    case DiagnosisStatus.healthy:
      return 'scan.healthy_plant'.tr();
    case DiagnosisStatus.diseased:
      return name ?? 'scan.uncertain_title'.tr();
    case DiagnosisStatus.uncertain:
      return name == null
          ? 'scan.uncertain_title'.tr()
          : 'scan.possibly'.tr(namedArgs: {'disease': name});
  }
}

String scanStatusText(ScanResult scan) {
  switch (scan.status) {
    case DiagnosisStatus.pending:
      return 'scan.status_pending'.tr();
    case DiagnosisStatus.healthy:
      return 'common.healthy'.tr();
    case DiagnosisStatus.diseased:
      return scan.severityText;
    case DiagnosisStatus.uncertain:
      return 'scan.status_uncertain'.tr();
  }
}

String syncMessage(SyncResult result) {
  switch (result.skipped) {
    case SyncSkip.alreadyRunning:
      return 'sync.running'.tr();
    case SyncSkip.offline:
      return 'sync.offline'.tr();
    case SyncSkip.notConfigured:
      return 'sync.not_configured'.tr();
    case null:
      break;
  }
  if (result.failed > 0) {
    return 'sync.partial'.tr(namedArgs: {'count': '${result.failed}'});
  }
  return 'sync.done'.tr(namedArgs: {'count': '${result.changed}'});
}
