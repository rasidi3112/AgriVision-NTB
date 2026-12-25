// AgriVision NTB - Weather Service
// Prakiraan cuaca BMKG per kecamatan, dengan simpanan untuk saat offline.
// Sumber data: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ntb_regions.dart';
import '../models/weather.dart';

class WeatherReport {
  final NtbDistrict district;
  final Weather current;
  final WeatherForecast forecast;
  final DateTime fetchedAt;

  /// True when BMKG could not be reached and this is an earlier forecast.
  final bool isStale;

  const WeatherReport({
    required this.district,
    required this.current,
    required this.forecast,
    required this.fetchedAt,
    this.isStale = false,
  });
}

class WeatherUnavailable implements Exception {
  const WeatherUnavailable();

  @override
  String toString() => 'WeatherUnavailable';
}

class WeatherService {
  WeatherService({http.Client? httpClient, DateTime Function()? clock})
    : _http = httpClient ?? http.Client(),
      _now = clock ?? DateTime.now;

  final http.Client _http;
  final DateTime Function() _now;

  static const String _endpoint = 'https://www.bmkg.go.id/publik/cuaca/';
  static const Duration _fresh = Duration(minutes: 60);
  static const Duration _usable = Duration(days: 2);
  static const Duration _wita = Duration(hours: 8);

  /// The forecast for [district]. A forecast younger than an hour is reused, and
  /// one of up to two days old is used when BMKG cannot be reached. Throws
  /// [WeatherUnavailable] when there is nothing to show.
  Future<WeatherReport> load(
    NtbDistrict district, {
    bool refresh = false,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final key = 'weather_${district.adm4}';
    final cached = _readCache(preferences.getString(key), district);
    if (!refresh &&
        cached != null &&
        _now().difference(cached.fetchedAt) < _fresh) {
      return cached;
    }

    try {
      final response = await _http
          .get(Uri.parse('$_endpoint${district.adm4}'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException('BMKG answered ${response.statusCode}');
      }
      final body = json.decode(response.body) as Map<String, dynamic>;
      final fetchedAt = _now();
      final report = parse(body, district, now: fetchedAt);
      await preferences.setString(
        key,
        json.encode({'fetched_at': fetchedAt.toIso8601String(), 'body': body}),
      );
      return report;
    } catch (error) {
      debugPrint('WeatherService: $error');
      if (cached == null || _now().difference(cached.fetchedAt) > _usable) {
        throw const WeatherUnavailable();
      }
      return WeatherReport(
        district: cached.district,
        current: cached.current,
        forecast: cached.forecast,
        fetchedAt: cached.fetchedAt,
        isStale: true,
      );
    }
  }

  WeatherReport? _readCache(String? text, NtbDistrict district) {
    if (text == null) return null;
    try {
      final entry = json.decode(text) as Map<String, dynamic>;
      return parse(
        entry['body'] as Map<String, dynamic>,
        district,
        now: _now(),
        fetchedAt: DateTime.parse(entry['fetched_at'] as String),
      );
    } on Object {
      return null; // An unreadable or expired cache is the same as none.
    }
  }

  /// Reads a BMKG answer. Slots that are already over are dropped, so an old
  /// cached forecast never shows yesterday as today.
  @visibleForTesting
  static WeatherReport parse(
    Map<String, dynamic> body,
    NtbDistrict district, {
    required DateTime now,
    DateTime? fetchedAt,
  }) {
    final days = (body['data'] as List).first['cuaca'] as List;
    final slots = [
      for (final day in days)
        for (final slot in day as List)
          _Slot.fromJson(slot as Map<String, dynamic>),
    ]..sort((a, b) => a.time.compareTo(b.time));

    final today = now.toUtc().add(_wita);
    final startOfToday = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).subtract(_wita);
    final relevant = slots
        .where((slot) => !slot.time.isBefore(startOfToday))
        .toList();
    if (relevant.isEmpty) throw const FormatException('No current forecast');

    final current = relevant.reduce((a, b) {
      final da = a.time.difference(now).abs();
      final db = b.time.difference(now).abs();
      return db < da ? b : a;
    });

    final byDay = <DateTime, List<_Slot>>{};
    for (final slot in relevant) {
      final local = slot.time.add(_wita);
      byDay
          .putIfAbsent(DateTime(local.year, local.month, local.day), () => [])
          .add(slot);
    }

    final name = '${district.name}, ${district.regency}';
    return WeatherReport(
      district: district,
      fetchedAt: fetchedAt ?? now,
      current: Weather(
        date: now,
        temperature: current.temperature,
        humidity: current.humidity,
        windSpeed: current.windSpeed,
        condition: conditionFor(current.description),
        description: current.description,
        cloudCover: current.cloudCover,
        locationName: name,
      ),
      forecast: WeatherForecast(
        locationName: name,
        lastUpdated: fetchedAt ?? now,
        dailyForecast: [
          for (final day in byDay.entries) _summarize(day.key, day.value, name),
        ],
      ),
    );
  }

  /// One day: average temperature and humidity, strongest wind, and the
  /// wettest condition.
  static Weather _summarize(DateTime date, List<_Slot> slots, String name) {
    double average(double Function(_Slot) value) =>
        slots.fold<double>(0, (sum, slot) => sum + value(slot)) / slots.length;
    final temperatures = [for (final slot in slots) slot.temperature]..sort();
    final description = slots
        .reduce(
          (a, b) => _wetness(b.description) > _wetness(a.description) ? b : a,
        )
        .description;

    return Weather(
      date: date,
      temperature: average((slot) => slot.temperature),
      minTemperature: temperatures.first,
      maxTemperature: temperatures.last,
      humidity: average((slot) => slot.humidity),
      rainyHours: _rainyHours(slots),
      windSpeed: slots
          .map((slot) => slot.windSpeed)
          .reduce((a, b) => b > a ? b : a),
      condition: conditionFor(description),
      description: description,
      cloudCover: average((slot) => slot.cloudCover),
      locationName: name,
    );
  }

  /// BMKG gives one slot for every three hours.
  static int _rainyHours(List<_Slot> slots) =>
      3 *
      slots.where((slot) => _wetness(slot.description) >= _firstRain).length;

  static const int _firstRain = 4;

  static int _wetness(String description) => const [
    'sunny',
    'partly_cloudy',
    'cloudy',
    'fog',
    'light_rain',
    'rain',
    'heavy_rain',
    'thunderstorm',
  ].indexOf(conditionFor(description));

  /// Maps a BMKG description to a condition code. More specific texts come
  /// first: "Cerah Berawan" is partly cloudy, not sunny.
  @visibleForTesting
  static String conditionFor(String description) {
    final text = description.toLowerCase();
    if (text.contains('petir')) return 'thunderstorm';
    if (text.contains('lebat')) return 'heavy_rain';
    if (text.contains('ringan') || text.contains('gerimis')) {
      return 'light_rain';
    }
    if (text.contains('hujan')) return 'rain';
    if (RegExp('kabut|asap|kabur').hasMatch(text)) return 'fog';
    if (text.contains('cerah berawan')) return 'partly_cloudy';
    if (text.contains('berawan') || text.contains('mendung')) return 'cloudy';
    if (text.contains('cerah')) return 'sunny';
    return 'partly_cloudy';
  }
}

class _Slot {
  final DateTime time;
  final double temperature;
  final double humidity;
  final double windSpeed;
  final double cloudCover;
  final String description;

  const _Slot({
    required this.time,
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.cloudCover,
    required this.description,
  });

  factory _Slot.fromJson(Map<String, dynamic> json) => _Slot(
    time: DateTime.parse(json['datetime'] as String).toUtc(),
    temperature: (json['t'] as num).toDouble(),
    humidity: (json['hu'] as num).toDouble(),
    windSpeed: (json['ws'] as num?)?.toDouble() ?? 0,
    cloudCover: (json['tcc'] as num?)?.toDouble() ?? 0,
    description: json['weather_desc'] as String? ?? '',
  );
}
