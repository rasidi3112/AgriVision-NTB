import 'dart:convert';

import 'package:agrivision_ntb/data/ntb_regions.dart';
import 'package:agrivision_ntb/models/outbreak_data.dart';
import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/services/api_client.dart';
import 'package:agrivision_ntb/services/outbreak_service.dart';
import 'package:agrivision_ntb/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'helpers.dart';

void main() {
  group('SyncService', () {
    test('reports nothing unless the farmer agreed', () async {
      var requests = 0;
      final sync = SyncService(
        api: fakeApi((_) async {
          requests++;
          return jsonResponse({}, 201);
        }),
      );
      await sync.sync([scanResult()], shareReports: false, save: (_) async {});
      expect(requests, 0);
    });

    test('sends an anonymous report with a rounded position', () async {
      late Map<String, dynamic> sent;
      final saved = <ScanResult>[];
      final sync = SyncService(
        api: fakeApi((request) async {
          sent = json.decode(request.body) as Map<String, dynamic>;
          return jsonResponse({}, 201);
        }),
      );
      final result = await sync.sync(
        [scanResult(imagePath: '/data/user/Pak Amaq/leaf.jpg')],
        shareReports: true,
        save: (scan) async => saved.add(scan),
      );
      expect(result.reported, 1);
      expect(saved.single.isSynced, isTrue);
      expect((sent['latitude'], sent['longitude']), (-8.71, 116.28));
      expect(sent.keys, {
        'id',
        'scanned_at',
        'latitude',
        'longitude',
        'plant',
        'disease_id',
        'disease_name',
        'confidence',
        'severity',
      });
      expect(json.encode(sent), isNot(contains('Amaq')));
    });

    test('skips scans without a clear finding or a position in NTB', () async {
      final sync = SyncService(api: fakeApi((_) async => fail('not expected')));
      final result = await sync.sync(
        [
          scanResult(status: DiagnosisStatus.uncertain),
          scanResult(status: DiagnosisStatus.healthy, diseaseId: null),
          scanResult(latitude: 0, longitude: 0),
          scanResult(latitude: -6.2, longitude: 106.8),
        ],
        shareReports: true,
        save: (_) async {},
      );
      expect(result.changed + result.failed, 0);
    });

    test('keeps a scan for later when the server fails', () async {
      final sync = SyncService(
        api: fakeApi((_) async => http.Response('', 500)),
      );
      final result = await sync.sync(
        [scanResult()],
        shareReports: true,
        save: (_) async => fail('must not be marked as sent'),
      );
      expect(result.failed, 1);
      expect(result.success, isFalse);
    });
  });

  group('OutbreakService', () {
    test('maps malformed community timestamps to a service error', () async {
      final service = OutbreakService(
        api: fakeApi(
          (_) async => jsonResponse({
            'outbreaks': [
              {
                'id': 'report-area',
                'disease_id': 'rice_blast',
                'disease_name': 'Blas Padi',
                'latitude': -8.71,
                'longitude': 116.28,
                'report_count': 1,
                'average_severity': 20,
                'first_reported_at': 'not-a-date',
                'last_reported_at': '2026-12-25T00:00:00Z',
                'status': 'active',
                'affected_crop': 'Padi',
              },
            ],
          }),
        ),
      );

      await expectLater(
        service.loadCommunity(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.failure,
            'failure',
            ApiFailure.serviceError,
          ),
        ),
      );
    });

    test('groups own findings by disease and district', () {
      final areas = OutbreakService.fromScans([
        for (var i = 0; i < 3; i++) scanResult(id: 'scan-$i', severity: 30),
        scanResult(id: 'other', diseaseId: 'rice_tungro'),
        scanResult(id: 'old', date: DateTime(2020)),
        scanResult(id: 'unclear', status: DiagnosisStatus.uncertain),
      ]);
      expect(areas.map((a) => a.reportCount), [3, 1]);
      expect(areas.first.status, OutbreakStatus.active);
      expect(areas.first.averageSeverity, 30);
      expect(areas.first.regency, 'Lombok Tengah');
    });
  });

  group('NTBRegions', () {
    test('has the 117 districts, each with its own code', () {
      expect(NTBRegions.all, hasLength(117));
      expect({for (final d in NTBRegions.all) d.adm4}, hasLength(117));
      expect(NTBRegions.regencies, hasLength(10));
      expect(
        NTBRegions.all.every(
          (d) => RegExp(r'^52\.\d\d\.\d\d\.\d{4}$').hasMatch(d.adm4),
        ),
        isTrue,
      );
    });

    test('uses the official codes', () {
      expect(
        NTBRegions.find('Lombok Timur', 'Selong')!.adm4,
        startsWith('52.03.07'),
      );
      expect(
        NTBRegions.find('Sumbawa', 'Lunyuk')!.adm4,
        startsWith('52.04.02'),
      );
    });

    test('still finds the names that version 1 stored', () {
      expect(NTBRegions.resolve('Kabupaten Bima', 'Woha').name, 'Woha');
      expect(NTBRegions.resolve('Lombok Timur', 'Suela').name, 'Suwela');
      expect(NTBRegions.resolve('Sumbawa', 'Batulanteh').name, 'Batu Lanteh');
      expect(
        NTBRegions.resolve('Lombok Tengah', 'Mantang').regency,
        'Lombok Tengah',
      );
      expect(NTBRegions.resolve('Bali', ''), NTBRegions.fallback);
    });
  });
}
