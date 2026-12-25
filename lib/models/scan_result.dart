import '../config/app_config.dart';
import 'disease.dart';

enum SeverityLevel { healthy, low, medium, high, critical }

/// What is known about a scan. A scan without an answer is never "healthy".
enum DiagnosisStatus {
  /// Not classified yet: offline, or the server did not answer.
  pending,

  /// The classifier found no disease.
  healthy,

  /// The classifier found a disease with enough confidence.
  diseased,

  /// The classifier answered, but not clearly enough to rely on.
  uncertain,
}

class ScanResult {
  final String id;
  final String imagePath;
  final String? cloudImageUrl;
  final DateTime scanDate;
  final double latitude;
  final double longitude;
  final String? locationName;
  final String plantType;
  final DiagnosisStatus status;
  final Disease? detectedDisease;
  final double confidenceScore;
  final SeverityLevel severityLevel;
  final double severityPercentage;
  final bool isSynced;
  final String? aiConsultationResponse;
  final List<Treatment>? recommendedTreatments;

  ScanResult({
    required this.id,
    required this.imagePath,
    this.cloudImageUrl,
    required this.scanDate,
    required this.latitude,
    required this.longitude,
    this.locationName,
    required this.plantType,
    required this.status,
    this.detectedDisease,
    required this.confidenceScore,
    required this.severityLevel,
    required this.severityPercentage,
    this.isSynced = false,
    this.aiConsultationResponse,
    this.recommendedTreatments,
  });

  bool get isPending => status == DiagnosisStatus.pending;
  bool get isHealthy => status == DiagnosisStatus.healthy;
  bool get isDiseased => status == DiagnosisStatus.diseased;
  bool get isUncertain => status == DiagnosisStatus.uncertain;

  /// False when the phone had no GPS position for this scan.
  bool get hasLocation => latitude != 0 || longitude != 0;

  bool get isInNTB =>
      latitude >= AppConfig.ntbMinLat &&
      latitude <= AppConfig.ntbMaxLat &&
      longitude >= AppConfig.ntbMinLng &&
      longitude <= AppConfig.ntbMaxLng;

  /// Only a clear finding inside NTB belongs on the outbreak map.
  bool get canBeReported => isDiseased && detectedDisease != null && isInNTB;

  /// The model states how sure it is in words, not as a measured accuracy, so a
  /// percentage would promise too much.
  String get confidenceText {
    if (isPending || confidenceScore <= 0) return '-';
    if (confidenceScore < 60) return 'Rendah';
    if (confidenceScore < 80) return 'Sedang';
    return 'Tinggi';
  }

  /// False when the photo shows no leaf from close by, so nothing was measured.
  bool get hasSeverity => !isHealthy && severityPercentage > 0;

  String get severityPercentText =>
      hasSeverity ? '${severityPercentage.toStringAsFixed(0)}%' : '-';

  String get severityText {
    if (isDiseased && !hasSeverity) return 'Terdeteksi';
    if (isDiseased && severityLevel == SeverityLevel.healthy) return 'Ringan';
    switch (severityLevel) {
      case SeverityLevel.healthy:
        return 'Sehat';
      case SeverityLevel.low:
        return 'Ringan';
      case SeverityLevel.medium:
        return 'Sedang';
      case SeverityLevel.high:
        return 'Parah';
      case SeverityLevel.critical:
        return 'Kritis';
    }
  }

  String get severityEmoji {
    switch (severityLevel) {
      case SeverityLevel.healthy:
        return '✅';
      case SeverityLevel.low:
        return '🟡';
      case SeverityLevel.medium:
        return '🟠';
      case SeverityLevel.high:
        return '🔴';
      case SeverityLevel.critical:
        return '⚠️';
    }
  }

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      id: json['id'] ?? '',
      imagePath: json['image_path'] ?? '',
      cloudImageUrl: json['cloud_image_url'],
      scanDate: DateTime.parse(
        json['scan_date'] ?? DateTime.now().toIso8601String(),
      ),
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      locationName: json['location_name'],
      plantType: json['plant_type'] ?? '',
      status: _parseStatus(json),
      detectedDisease: json['disease'] != null
          ? Disease.fromJson(json['disease'])
          : null,
      confidenceScore: (json['confidence_score'] ?? 0).toDouble(),
      severityLevel: SeverityLevel.values[json['severity_level'] ?? 0],
      severityPercentage: (json['severity_percentage'] ?? 0).toDouble(),
      isSynced: _parseBool(json['is_synced'], false),
      aiConsultationResponse: json['ai_response'],
      recommendedTreatments: json['treatments'] != null
          ? (json['treatments'] as List)
                .map((t) => Treatment.fromJson(t))
                .toList()
          : null,
    );
  }

  /// Scans saved by version 1 have no status. A score of zero meant that the
  /// photo was never analyzed.
  static DiagnosisStatus _parseStatus(Map<String, dynamic> json) {
    final saved = DiagnosisStatus.values.asNameMap()[json['diagnosis_status']];
    if (saved != null) return saved;
    if ((json['confidence_score'] ?? 0) == 0) return DiagnosisStatus.pending;
    return json['disease'] != null
        ? DiagnosisStatus.diseased
        : DiagnosisStatus.healthy;
  }

  static bool _parseBool(dynamic value, bool defaultValue) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value == 1;
    return defaultValue;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'image_path': imagePath,
      'cloud_image_url': cloudImageUrl,
      'scan_date': scanDate.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'plant_type': plantType,
      'diagnosis_status': status.name,
      'disease': detectedDisease?.toJson(),
      'confidence_score': confidenceScore,
      'severity_level': severityLevel.index,
      'severity_percentage': severityPercentage,
      'is_synced': isSynced ? 1 : 0, // Convert bool to int for sqflite
      'ai_response': aiConsultationResponse,
      'treatments': recommendedTreatments?.map((t) => t.toJson()).toList(),
    };
  }

  ScanResult copyWith({
    String? id,
    String? imagePath,
    String? cloudImageUrl,
    DateTime? scanDate,
    double? latitude,
    double? longitude,
    String? locationName,
    String? plantType,
    DiagnosisStatus? status,
    Disease? detectedDisease,
    double? confidenceScore,
    SeverityLevel? severityLevel,
    double? severityPercentage,
    bool? isSynced,
    String? aiConsultationResponse,
    List<Treatment>? recommendedTreatments,
  }) {
    return ScanResult(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      cloudImageUrl: cloudImageUrl ?? this.cloudImageUrl,
      scanDate: scanDate ?? this.scanDate,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      plantType: plantType ?? this.plantType,
      status: status ?? this.status,
      detectedDisease: detectedDisease ?? this.detectedDisease,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      severityLevel: severityLevel ?? this.severityLevel,
      severityPercentage: severityPercentage ?? this.severityPercentage,
      isSynced: isSynced ?? this.isSynced,
      aiConsultationResponse:
          aiConsultationResponse ?? this.aiConsultationResponse,
      recommendedTreatments:
          recommendedTreatments ?? this.recommendedTreatments,
    );
  }
}

class Treatment {
  final String id;
  final String name;
  final String type; // pesticide, fungicide, organic, cultural
  final String description;
  final String dosage;
  final String applicationMethod;
  final String frequency;
  final int daysUntilNextApplication;
  final List<String> warnings;
  final double estimatedCost;

  Treatment({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.dosage,
    required this.applicationMethod,
    required this.frequency,
    this.daysUntilNextApplication = 7,
    this.warnings = const [],
    this.estimatedCost = 0,
  });

  factory Treatment.fromJson(Map<String, dynamic> json) {
    return Treatment(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      dosage: json['dosage'] ?? '',
      applicationMethod: json['application_method'] ?? '',
      frequency: json['frequency'] ?? '',
      daysUntilNextApplication: json['days_until_next'] ?? 7,
      warnings: List<String>.from(json['warnings'] ?? []),
      estimatedCost: (json['estimated_cost'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'description': description,
      'dosage': dosage,
      'application_method': applicationMethod,
      'frequency': frequency,
      'days_until_next': daysUntilNextApplication,
      'warnings': warnings,
      'estimated_cost': estimatedCost,
    };
  }
}
