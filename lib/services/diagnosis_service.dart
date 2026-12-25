// AgriVision NTB - Diagnosis Service
// Menggabungkan klasifikasi dari server dengan pengukuran keparahan di HP.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/disease.dart';
import '../models/leaf_prediction.dart';
import '../models/scan_result.dart';
import 'api_client.dart';
import 'groq_service.dart';
import 'severity_analyzer.dart';

class DiagnosisService {
  DiagnosisService({
    ApiClient? api,
    GroqService? groq,
    SeverityAnalyzer? analyzer,
  }) : _api = api ?? ApiClient(),
       _groq = groq ?? GroqService(),
       _analyzer = analyzer ?? const SeverityAnalyzer();

  final ApiClient _api;

  /// Used instead of the server when the farmer saved a Groq key.
  final GroqService _groq;
  final SeverityAnalyzer _analyzer;

  /// Below this probability the answer is shown as uncertain.
  static const double minimumProbability = 0.6;

  /// A leaf with more symptoms than this is not called healthy.
  static const double maximumHealthySeverity = 20;

  /// Scans a photo. Without a connection the result is still useful: it holds
  /// the measured severity and waits for a diagnosis.
  Future<ScanResult> scan({
    required String imagePath,
    required String plantType,
    double? latitude,
    double? longitude,
    String? locationName,
    bool classify = true,
  }) async {
    final bytes = await File(imagePath).readAsBytes();
    final measurement = await _analyzer.analyze(bytes);
    final pending = ScanResult(
      id: const Uuid().v4(),
      imagePath: imagePath,
      scanDate: DateTime.now(),
      latitude: latitude ?? 0,
      longitude: longitude ?? 0,
      locationName: locationName,
      plantType: plantType,
      status: DiagnosisStatus.pending,
      confidenceScore: 0,
      severityLevel: measurement.level,
      severityPercentage: measurement.percentage,
    );
    if (!classify) return pending;
    return await _classify(pending, bytes, measurement) ?? pending;
  }

  /// Tries again to classify a scan that was made offline. Returns null when
  /// there is still no answer.
  Future<ScanResult?> retry(ScanResult scan) async {
    final file = File(scan.imagePath);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return _classify(scan, bytes, await _analyzer.analyze(bytes));
  }

  Future<ScanResult?> _classify(
    ScanResult scan,
    Uint8List bytes,
    SeverityMeasurement measurement,
  ) async {
    try {
      final assessment = await _groq.isConfigured
          ? await _groq.classify(bytes, scan.plantType)
          : LeafAssessment.fromJson(
              await _api.postImage(
                '/api/v1/classify',
                bytes,
                fields: {'plant': scan.plantType},
              ),
            );
      return interpret(scan, assessment, measurement);
    } on ApiException catch (error) {
      debugPrint('Diagnosis: $error');
      return null;
    } on TypeError catch (error) {
      debugPrint('Diagnosis: unexpected answer: $error');
      return null;
    }
  }

  /// Turns the classifier's answer into a result. Severity comes from the
  /// photo and never from the classifier's confidence.
  static ScanResult interpret(
    ScanResult scan,
    LeafAssessment assessment,
    SeverityMeasurement photo,
  ) {
    final predictions = assessment.predictions;
    final measurement = assessment.isLeafCloseup
        ? photo
        : SeverityMeasurement.none;
    if (predictions.isEmpty) {
      return scan.copyWith(
        status: DiagnosisStatus.uncertain,
        severityLevel: measurement.level,
        severityPercentage: measurement.percentage,
      );
    }
    final top = predictions.reduce(
      (a, b) => b.probability > a.probability ? b : a,
    );
    final healthyTag = isHealthyTag(top.tag);
    final clear = top.probability >= minimumProbability && photo.leafDetected;

    final DiagnosisStatus status;
    if (!clear) {
      status = DiagnosisStatus.uncertain;
    } else if (!healthyTag) {
      status = DiagnosisStatus.diseased;
    } else if (measurement.percentage > maximumHealthySeverity) {
      status = DiagnosisStatus.uncertain;
    } else {
      status = DiagnosisStatus.healthy;
    }

    return scan.copyWith(
      status: status,
      detectedDisease: healthyTag ? null : diseaseFor(top.tag, scan.plantType),
      confidenceScore: top.probability * 100,
      severityLevel: status == DiagnosisStatus.healthy
          ? SeverityLevel.healthy
          : measurement.level,
      severityPercentage: measurement.percentage,
    );
  }

  static bool isHealthyTag(String tag) {
    final words = _words(tag);
    return words.contains('healthy') || words.contains('sehat');
  }

  /// Finds the encyclopedia entry for a classifier tag. "Leaf blight" exists
  /// for several crops, so a disease of the scanned crop is preferred.
  static Disease diseaseFor(String tag, String plantType) {
    final wanted = _words(tag);
    final name = wanted.join(' ');

    for (final disease in Disease.commonDiseases) {
      final exact = [disease.id, disease.name, disease.nameIndonesia];
      if (exact.any((value) => _words(value).join(' ') == name)) {
        return disease;
      }
    }

    bool matches(Disease disease) => {
      ..._words(disease.id),
      ..._words(disease.name),
      ..._words(disease.nameIndonesia),
    }.containsAll(wanted);

    if (wanted.isNotEmpty) {
      final ofPlant = Disease.getByPlant(plantType).where(matches);
      if (ofPlant.isNotEmpty) return ofPlant.first;
      final others = Disease.commonDiseases.where(matches);
      if (others.length == 1) return others.first;
    }

    return Disease(
      id: wanted.join('_'),
      name: tag,
      nameIndonesia: tag,
      description: 'Penyakit ini belum ada di ensiklopedia AgriVision.',
      symptoms: 'Tanyakan lewat konsultasi atau kepada penyuluh setempat.',
      causes: 'Belum diketahui.',
      affectedPlants: [plantType],
    );
  }

  static List<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
}
