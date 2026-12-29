// AgriVision NTB - Outbreak Service
// Area wabah dari laporan pengguna, dan dari scan di HP ini.

import '../data/ntb_regions.dart';
import '../models/outbreak_data.dart';
import '../models/scan_result.dart';
import 'api_client.dart';

class OutbreakService {
  OutbreakService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  static const int periodDays = 30;

  /// Areas computed by the backend from everyone's anonymous reports. Throws
  /// [ApiException].
  Future<List<OutbreakData>> loadCommunity({int days = periodDays}) async {
    final body = await _api.getJson(
      '/api/v1/outbreaks',
      query: {'days': '$days'},
    );
    try {
      return [
        for (final item in body['outbreaks'] as List)
          OutbreakData.fromJson(item as Map<String, dynamic>),
      ];
    } on TypeError {
      throw const ApiException(ApiFailure.serviceError);
    } on FormatException {
      throw const ApiException(ApiFailure.serviceError);
    }
  }

  /// The farmer's own findings, grouped by disease, crop and district. Works
  /// without internet.
  static List<OutbreakData> fromScans(
    List<ScanResult> scans, {
    int days = periodDays,
    DateTime? now,
  }) {
    final start = (now ?? DateTime.now()).subtract(Duration(days: days));
    final groups = <String, List<ScanResult>>{};
    for (final scan in scans) {
      if (!scan.canBeReported || scan.scanDate.isBefore(start)) continue;
      final place = NTBRegions.nearest(scan.latitude, scan.longitude);
      final key = '${scan.detectedDisease!.id}|${scan.plantType}|${place.adm4}';
      groups.putIfAbsent(key, () => []).add(scan);
    }

    double average(List<ScanResult> group, double Function(ScanResult) value) =>
        group.fold<double>(0, (sum, scan) => sum + value(scan)) / group.length;

    final outbreaks = [
      for (final MapEntry(:key, value: group) in groups.entries)
        () {
          final latitude = average(group, (scan) => scan.latitude);
          final longitude = average(group, (scan) => scan.longitude);
          final place = NTBRegions.nearest(latitude, longitude);
          final dates = [for (final scan in group) scan.scanDate]..sort();
          return OutbreakData(
            id: key,
            diseaseId: group.first.detectedDisease!.id,
            diseaseName: group.first.detectedDisease!.nameIndonesia,
            latitude: latitude,
            longitude: longitude,
            locationName: place.name,
            regency: place.regency,
            district: place.name,
            reportCount: group.length,
            averageSeverity: average(group, (scan) => scan.severityPercentage),
            firstReportedAt: dates.first,
            lastReportedAt: dates.last,
            status: group.length >= 3
                ? OutbreakStatus.active
                : OutbreakStatus.monitoring,
            affectedCrop: group.first.plantType,
          );
        }(),
    ];
    return outbreaks..sort((a, b) => b.reportCount.compareTo(a.reportCount));
  }
}
