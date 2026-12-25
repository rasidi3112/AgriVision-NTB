import 'dart:convert';
import 'dart:io';

import 'package:agrivision_ntb/models/disease.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/services/api_client.dart';
import 'package:agrivision_ntb/services/local_storage_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A 100x100 green leaf on white. The first [sickColumns] columns are brown.
Uint8List leafImage({int sickColumns = 0}) {
  final image = img.Image(width: 200, height: 200);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  img.fillRect(
    image,
    x1: 50,
    y1: 50,
    x2: 149,
    y2: 149,
    color: img.ColorRgb8(60, 160, 60),
  );
  if (sickColumns > 0) {
    img.fillRect(
      image,
      x1: 50,
      y1: 50,
      x2: 49 + sickColumns,
      y2: 149,
      color: img.ColorRgb8(150, 90, 30),
    );
  }
  return img.encodePng(image);
}

ApiClient fakeApi(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(httpClient: MockClient(handler), baseUrl: 'https://api.test');

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(json.encode(body)), status);

ScanResult scanResult({
  String id = 'scan-0001',
  String imagePath = '/none.jpg',
  DiagnosisStatus status = DiagnosisStatus.diseased,
  String? diseaseId = 'rice_blast',
  String plantType = 'Padi',
  double latitude = -8.7123,
  double longitude = 116.2789,
  double severity = 20,
  DateTime? date,
}) => ScanResult(
  id: id,
  imagePath: imagePath,
  scanDate: date ?? DateTime.now(),
  latitude: latitude,
  longitude: longitude,
  plantType: plantType,
  status: status,
  detectedDisease: diseaseId == null ? null : Disease.getById(diseaseId),
  confidenceScore: status == DiagnosisStatus.pending ? 0 : 90,
  severityLevel: SeverityLevel.medium,
  severityPercentage: severity,
);

/// Uses a fresh in-memory database for every test in the current file.
void useTestDatabase() {
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    databaseFactory = databaseFactoryFfiNoIsolate;
    await LocalStorageService.close();
    LocalStorageService.testDatabasePath = inMemoryDatabasePath;
  });
  tearDown(LocalStorageService.close);
}

/// Answers calls to the notification plugin, which does not exist in tests.
void ignoreNotifications() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async => call.method == 'initialize' ? true : null,
      );
}

/// Loads Roboto from the Flutter SDK. The default test font draws every letter
/// as a wide square, which makes real layouts overflow.
Future<void> loadRoboto() async {
  final folder =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = await File('$folder/Roboto-$weight.ttf').readAsBytes();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
