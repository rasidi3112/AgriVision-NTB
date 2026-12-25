// AgriVision NTB - Field Provider
// Cuaca dan laporan wabah untuk kecamatan yang dipilih petani. Dipakai bersama
// oleh beranda, dasbor cuaca, prediksi, dan peta.

import 'package:flutter/foundation.dart';

import '../data/ntb_regions.dart';
import '../models/outbreak_data.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/local_storage_service.dart';
import '../services/outbreak_service.dart';
import '../services/weather_alert_service.dart';
import '../services/weather_service.dart';

class FieldProvider extends ChangeNotifier {
  FieldProvider({
    WeatherService? weather,
    OutbreakService? outbreaks,
    LocalStorageService? storage,
  }) : _weatherService = weather ?? WeatherService(),
       _outbreakService = outbreaks ?? OutbreakService(),
       _storage = storage ?? LocalStorageService();

  final WeatherService _weatherService;
  final OutbreakService _outbreakService;
  final LocalStorageService _storage;

  static const String _districtKey = 'weather_district';

  NtbDistrict? _district;
  NtbDistrict get district => _district ?? NTBRegions.fallback;

  WeatherReport? _weather;
  WeatherReport? get weather => _weather;

  bool _isLoadingWeather = false;
  bool get isLoadingWeather => _isLoadingWeather;

  /// Community outbreak areas, or null while they are unknown.
  List<OutbreakData>? _outbreaks;
  List<OutbreakData>? get outbreaks => _outbreaks;

  ApiFailure? _outbreakFailure;
  ApiFailure? get outbreakFailure => _outbreakFailure;

  /// Loads everything for the saved district, or for the farmer's own.
  Future<void> initialize(User? user) async {
    if (_district == null) {
      final saved = await _storage.getSetting(_districtKey);
      _district =
          NTBRegions.byCode(saved) ??
          (user == null
              ? NTBRegions.fallback
              : NTBRegions.resolve(user.regency, user.district));
    }
    await Future.wait([loadWeather(), loadOutbreaks()]);
  }

  Future<void> selectDistrict(NtbDistrict district) async {
    _district = district;
    _weather = null;
    await _storage.setSetting(_districtKey, district.adm4);
    await loadWeather();
  }

  Future<void> loadWeather({bool refresh = false}) async {
    final wanted = district;
    _isLoadingWeather = true;
    notifyListeners();
    WeatherReport? report;
    try {
      report = await _weatherService.load(wanted, refresh: refresh);
    } on WeatherUnavailable {
      report = null;
    }
    // The farmer may have picked another district in the meantime.
    if (wanted.adm4 != district.adm4) return;
    _weather = report ?? _weather;
    _isLoadingWeather = false;
    notifyListeners();
  }

  Future<void> loadOutbreaks() async {
    try {
      _outbreaks = await _outbreakService.loadCommunity();
      _outbreakFailure = null;
    } on ApiException catch (error) {
      _outbreakFailure = error.failure;
    }
    notifyListeners();
  }

  /// Empty while there is no forecast: no data means no warning, and also no
  /// all-clear.
  List<WeatherAlert> alertsFor(List<String> plants) {
    final report = _weather;
    if (report == null) return const [];
    return const WeatherAlertService().generateAlerts(
      report,
      plants: plants,
      outbreaks: _outbreaks ?? const [],
    );
  }
}
