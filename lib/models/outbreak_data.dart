// AgriVision NTB - Outbreak Data Model
// Model untuk data wabah penyakit

import '../data/ntb_regions.dart';

class OutbreakData {
  final String id;
  final String diseaseId;
  final String diseaseName;
  final double latitude;
  final double longitude;
  final String locationName;
  final String regency;
  final String district;
  final int reportCount;
  final double averageSeverity;
  final DateTime firstReportedAt;
  final DateTime lastReportedAt;
  final OutbreakStatus status;
  final String affectedCrop;

  OutbreakData({
    required this.id,
    required this.diseaseId,
    required this.diseaseName,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.regency,
    required this.district,
    required this.reportCount,
    required this.averageSeverity,
    required this.firstReportedAt,
    required this.lastReportedAt,
    required this.status,
    required this.affectedCrop,
  });

  /// Reads one area from the backend. It sends no place names, so the nearest
  /// district is looked up here.
  factory OutbreakData.fromJson(Map<String, dynamic> json) {
    final latitude = (json['latitude'] as num).toDouble();
    final longitude = (json['longitude'] as num).toDouble();
    final place = NTBRegions.nearest(latitude, longitude);
    return OutbreakData(
      id: json['id'] as String,
      diseaseId: json['disease_id'] as String,
      diseaseName: json['disease_name'] as String,
      latitude: latitude,
      longitude: longitude,
      locationName: place.name,
      regency: place.regency,
      district: place.name,
      reportCount: json['report_count'] as int,
      averageSeverity: (json['average_severity'] as num).toDouble(),
      firstReportedAt: DateTime.parse(json['first_reported_at'] as String),
      lastReportedAt: DateTime.parse(json['last_reported_at'] as String),
      status:
          OutbreakStatus.values.asNameMap()[json['status']] ??
          OutbreakStatus.monitoring,
      affectedCrop: json['affected_crop'] as String,
    );
  }

  bool get isOngoing =>
      status != OutbreakStatus.contained && status != OutbreakStatus.resolved;

  String get statusText {
    switch (status) {
      case OutbreakStatus.monitoring:
        return 'Pemantauan';
      case OutbreakStatus.active:
        return 'Aktif';
      case OutbreakStatus.spreading:
        return 'Menyebar';
      case OutbreakStatus.critical:
        return 'Kritis';
      case OutbreakStatus.contained:
        return 'Terkendali';
      case OutbreakStatus.resolved:
        return 'Teratasi';
    }
  }

  String get statusEmoji {
    switch (status) {
      case OutbreakStatus.monitoring:
        return '👁️';
      case OutbreakStatus.active:
        return '🟡';
      case OutbreakStatus.spreading:
        return '🟠';
      case OutbreakStatus.critical:
        return '🔴';
      case OutbreakStatus.contained:
        return '🟢';
      case OutbreakStatus.resolved:
        return '✅';
    }
  }

  int get severityColor {
    // The same limits as SeverityLevel, so map and scan agree.
    if (averageSeverity <= 5) return 0xFF8BC34A; // Green
    if (averageSeverity <= 20) return 0xFFFFEB3B; // Yellow
    if (averageSeverity <= 50) return 0xFFFF9800; // Orange
    return 0xFFE53935; // Red
  }
}

enum OutbreakStatus {
  monitoring,
  active,
  spreading,
  critical,
  contained,
  resolved,
}
