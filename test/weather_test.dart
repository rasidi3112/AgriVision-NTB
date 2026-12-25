import 'package:agrivision_ntb/data/ntb_regions.dart';
import 'package:agrivision_ntb/models/outbreak_data.dart';
import 'package:agrivision_ntb/models/prediction.dart';
import 'package:agrivision_ntb/models/weather.dart';
import 'package:agrivision_ntb/services/weather_alert_service.dart';
import 'package:agrivision_ntb/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// 25 December 2026, 14:30 WITA.
final now = DateTime.utc(2026, 12, 25, 6, 30);

Map<String, dynamic> slot(
  String utc,
  String description, {
  num t = 26,
  num hu = 90,
}) => {
  'datetime': utc,
  't': t,
  'hu': hu,
  'ws': 8.5,
  'tcc': 80,
  'weather_desc': description,
};

Map<String, dynamic> bmkg(List<List<Map<String, dynamic>>> days) => {
  'data': [
    {'cuaca': days},
  ],
};

final rainyBody = bmkg([
  [
    slot('2026-12-25T06:00:00Z', 'Berawan', t: 30, hu: 70),
    slot('2026-12-25T09:00:00Z', 'Hujan Ringan', t: 28),
  ],
  [
    // 16:00 UTC is already 26 December in NTB.
    slot('2026-12-25T16:00:00Z', 'Hujan Petir', t: 24, hu: 95),
    slot('2026-12-26T06:00:00Z', 'Cerah Berawan', t: 29, hu: 80),
  ],
]);

final district = NTBRegions.fallback;

WeatherService service(
  Future<http.Response> Function(http.Request) handler, {
  DateTime? time,
}) => WeatherService(httpClient: MockClient(handler), clock: () => time ?? now);

Weather day({
  String condition = 'light_rain',
  double humidity = 90,
  double temperature = 26,
  int rainyHours = 9,
}) => Weather(
  date: now,
  temperature: temperature,
  humidity: humidity,
  windSpeed: 5,
  condition: condition,
  rainyHours: rainyHours,
);

WeatherForecast forecast(List<Weather> days) =>
    WeatherForecast(dailyForecast: days, locationName: 'X', lastUpdated: now);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('BMKG', () {
    test('asks for the chosen district and groups slots by NTB day', () async {
      late Uri asked;
      final report = await service((request) async {
        asked = request.url;
        return jsonResponse(rainyBody);
      }).load(district);
      expect(
        asked.toString(),
        'https://www.bmkg.go.id/publik/cuaca/${district.adm4}',
      );
      expect(report.current.condition, 'cloudy');
      final days = report.forecast.dailyForecast;
      expect(days.map((d) => d.date.day), [25, 26]);
      expect(days.first.temperature, 29);
      expect(days.first.maxTemperature, 30);
      expect(days.first.rainyHours, 3);
      expect(days.last.condition, 'thunderstorm');
    });

    test('reads BMKG descriptions', () {
      const expected = {
        'Cerah': 'sunny',
        'Cerah Berawan': 'partly_cloudy',
        'Berawan': 'cloudy',
        'Udara Kabur': 'fog',
        'Hujan Ringan': 'light_rain',
        'Hujan Sedang': 'rain',
        'Hujan Lebat': 'heavy_rain',
        'Hujan Petir': 'thunderstorm',
      };
      expect({
        for (final text in expected.keys)
          text: WeatherService.conditionFor(text),
      }, expected);
    });

    test('uses the stored forecast when BMKG is down, and says so', () async {
      await service((_) async => jsonResponse(rainyBody)).load(district);
      final later = now.add(const Duration(hours: 3));
      final report = await service(
        (_) async => http.Response('', 500),
        time: later,
      ).load(district);
      expect(report.isStale, isTrue);
      expect(report.fetchedAt, now);
    });

    test('never shows an expired forecast', () async {
      await service((_) async => jsonResponse(rainyBody)).load(district);
      expect(
        service(
          (_) async => http.Response('', 500),
          time: now.add(const Duration(days: 4)),
        ).load(district),
        throwsA(isA<WeatherUnavailable>()),
      );
    });
  });

  group('PredictionEngine', () {
    test('three wet days are a high risk, one is a low risk', () {
      RiskLevel blast(List<Weather> days) => PredictionEngine.predict(
        forecast(days),
        plants: const ['Padi'],
      ).firstWhere((p) => p.diseaseId == 'rice_blast').riskLevel;
      final dry = day(condition: 'sunny', humidity: 70);
      expect(blast([day(), day(), day()]), RiskLevel.critical);
      expect(
        blast([day(rainyHours: 3), day(rainyHours: 3), day(rainyHours: 3)]),
        RiskLevel.high,
      );
      expect(blast([day(), day(), dry]), RiskLevel.moderate);
      expect(blast([day(), dry, dry]), RiskLevel.low);
    });

    test('dry weather favours insects, but never critically', () {
      final dry = day(condition: 'sunny', humidity: 65, temperature: 30);
      final result = PredictionEngine.predict(forecast([dry, dry, dry]));
      expect(result.map((p) => p.diseaseId), {
        'chili_yellow_leaf_curl',
        'rice_tungro',
      });
      expect(result.every((p) => p.riskLevel == RiskLevel.moderate), isTrue);
    });

    test('mild weather gives no risk', () {
      final mild = day(condition: 'cloudy', humidity: 78, temperature: 26);
      expect(PredictionEngine.predict(forecast([mild, mild])), isEmpty);
    });
  });

  test('spraying is only advised on dry days', () {
    final rain = day();
    final dry = day(condition: 'cloudy', humidity: 75);
    expect(forecast([rain, dry]).bestDayForSpraying, same(dry));
    expect(forecast([rain, rain]).bestDayForSpraying, isNull);
  });

  test('alerts include nearby outbreaks and leave out distant ones', () async {
    final report = await service(
      (_) async => jsonResponse(rainyBody),
    ).load(district);
    OutbreakData outbreak(String id, double lat, double lng) =>
        OutbreakData.fromJson({
          'id': id,
          'disease_id': 'rice_blast',
          'disease_name': 'Blas Padi',
          'affected_crop': 'Padi',
          'latitude': lat,
          'longitude': lng,
          'report_count': 6,
          'average_severity': 30,
          'first_reported_at': '2026-12-20T00:00:00Z',
          'last_reported_at': '2026-12-24T00:00:00Z',
          'status': 'spreading',
        });
    final alerts = const WeatherAlertService().generateAlerts(
      report,
      outbreaks: [
        outbreak('near', -8.65, 116.15),
        outbreak('far', -8.46, 118.73),
      ],
    );
    final ids = alerts.map((a) => a.id);
    expect(ids.first, 'outbreak_near');
    expect(ids, isNot(contains('outbreak_far')));
    expect(ids, contains('rain'));
  });
}
