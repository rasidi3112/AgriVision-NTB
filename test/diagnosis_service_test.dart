import 'dart:io';

import 'package:agrivision_ntb/models/leaf_prediction.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/services/diagnosis_service.dart';
import 'package:agrivision_ntb/services/severity_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'helpers.dart';

const leaf12 = SeverityMeasurement(leafDetected: true, percentage: 12);
const cleanLeaf = SeverityMeasurement(leafDetected: true, percentage: 0);

ScanResult interpret(
  String tag,
  double probability, [
  SeverityMeasurement measurement = leaf12,
  bool isCloseup = true,
]) => DiagnosisService.interpret(
  scanResult(status: DiagnosisStatus.pending, diseaseId: null),
  LeafAssessment(
    predictions: [Prediction(tag: tag, probability: probability)],
    isLeafCloseup: isCloseup,
  ),
  measurement,
);

void main() {
  group('interpret', () {
    test('severity comes from the photo, not from the confidence', () {
      final result = interpret('rice_blast', 0.97);
      expect(result.status, DiagnosisStatus.diseased);
      expect(result.confidenceScore, closeTo(97, 0.01));
      expect(result.severityPercentage, 12);
      expect(result.severityLevel, SeverityLevel.medium);
    });

    test('a confident healthy leaf is healthy, not critical', () {
      final result = interpret('Healthy', 0.99, cleanLeaf);
      expect(result.status, DiagnosisStatus.healthy);
      expect(result.severityLevel, SeverityLevel.healthy);
      expect(result.detectedDisease, isNull);
    });

    test('a weak answer stays uncertain', () {
      expect(interpret('rice_blast', 0.4).status, DiagnosisStatus.uncertain);
    });

    test('a healthy answer for a very yellow leaf stays uncertain', () {
      const yellow = SeverityMeasurement(leafDetected: true, percentage: 45);
      expect(
        interpret('healthy', 0.95, yellow).status,
        DiagnosisStatus.uncertain,
      );
    });

    test('ripe grain on a whole plant is not measured as symptoms', () {
      const grain = SeverityMeasurement(leafDetected: true, percentage: 67);
      final healthy = interpret('healthy', 0.9, grain, false);
      expect(healthy.status, DiagnosisStatus.healthy);
      final sick = interpret('rice_blast', 0.9, grain, false);
      expect(sick.status, DiagnosisStatus.diseased);
      expect(sick.severityPercentText, '-');
      expect(sick.severityText, 'Terdeteksi');
    });

    test('a photo without a leaf stays uncertain', () {
      expect(
        interpret('rice_blast', 0.95, SeverityMeasurement.none).status,
        DiagnosisStatus.uncertain,
      );
    });
  });

  group('diseaseFor', () {
    test('reads ids and names in any spelling', () {
      for (final tag in ['rice_blast', 'Rice Blast', 'Blas Padi']) {
        expect(DiagnosisService.diseaseFor(tag, 'Jagung').id, 'rice_blast');
      }
    });

    test('prefers a disease of the scanned crop', () {
      expect(
        DiagnosisService.diseaseFor('leaf blight', 'Jagung').id,
        'corn_leaf_blight',
      );
      expect(
        DiagnosisService.diseaseFor('leaf blight', 'Padi').id,
        'rice_bacterial_leaf_blight',
      );
    });

    test('keeps an unknown tag instead of guessing', () {
      final disease = DiagnosisService.diseaseFor('Cocoa Pod Rot', 'Padi');
      expect(disease.id, 'cocoa_pod_rot');
      expect(disease.name, 'Cocoa Pod Rot');
    });
  });

  group('scan', () {
    late File photo;

    setUp(() async {
      final folder = await Directory.systemTemp.createTemp('agrivision');
      photo = File('${folder.path}/leaf.png');
      await photo.writeAsBytes(leafImage(sickColumns: 30));
      addTearDown(() => folder.delete(recursive: true));
    });

    test(
      'a server failure gives a pending scan, never a healthy one',
      () async {
        final service = DiagnosisService(
          api: fakeApi((_) async => http.Response('{}', 503)),
        );
        final result = await service.scan(
          imagePath: photo.path,
          plantType: 'Padi',
        );
        expect(result.status, DiagnosisStatus.pending);
        expect(result.isHealthy, isFalse);
        expect(result.severityPercentage, closeTo(30, 0.5));
        expect(result.hasLocation, isFalse);
      },
    );

    test('a pending scan is diagnosed later', () async {
      final service = DiagnosisService(
        api: fakeApi(
          (_) async => jsonResponse({
            'predictions': [
              {'tag': 'rice_blast', 'probability': 0.9},
            ],
          }),
        ),
      );
      final pending = await service.scan(
        imagePath: photo.path,
        plantType: 'Padi',
        classify: false,
      );
      expect(pending.isPending, isTrue);
      final result = await service.retry(pending);
      expect(result!.id, pending.id);
      expect(result.isDiseased, isTrue);
      expect(result.detectedDisease!.id, 'rice_blast');
    });
  });
}
