// AgriVision NTB - Weather Alert Service
// Peringatan dari cuaca, risiko penyakit, dan laporan wabah di sekitar.

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../models/outbreak_data.dart';
import '../models/prediction.dart';
import '../models/weather.dart';
import 'weather_service.dart';

/// Tingkat urgensi alert
enum AlertLevel {
  info, // Informasi umum
  warning, // Perlu perhatian
  danger, // Bahaya, perlu tindakan segera
}

extension AlertLevelExtension on AlertLevel {
  String get name {
    switch (this) {
      case AlertLevel.info:
        return 'Info';
      case AlertLevel.warning:
        return 'Peringatan';
      case AlertLevel.danger:
        return 'Bahaya';
    }
  }

  Color get color {
    switch (this) {
      case AlertLevel.info:
        return const Color(0xFF2196F3); // Blue
      case AlertLevel.warning:
        return const Color(0xFFFF9800); // Orange
      case AlertLevel.danger:
        return const Color(0xFFF44336); // Red
    }
  }

  IconData get icon {
    switch (this) {
      case AlertLevel.info:
        return Icons.info_outline;
      case AlertLevel.warning:
        return Icons.warning_amber_rounded;
      case AlertLevel.danger:
        return Icons.dangerous_rounded;
    }
  }

  String get emoji {
    switch (this) {
      case AlertLevel.info:
        return 'ℹ️';
      case AlertLevel.warning:
        return '⚠️';
      case AlertLevel.danger:
        return '🚨';
    }
  }
}

/// Kategori alert
enum AlertCategory {
  disease, // Risiko penyakit
  weather, // Kondisi cuaca
  activity, // Rekomendasi aktivitas
  seasonal, // Musim/kalender tanam
}

extension AlertCategoryExtension on AlertCategory {
  String get name {
    switch (this) {
      case AlertCategory.disease:
        return 'Risiko Penyakit';
      case AlertCategory.weather:
        return 'Kondisi Cuaca';
      case AlertCategory.activity:
        return 'Aktivitas Pertanian';
      case AlertCategory.seasonal:
        return 'Musim Tanam';
    }
  }

  IconData get icon {
    switch (this) {
      case AlertCategory.disease:
        return Icons.coronavirus_outlined;
      case AlertCategory.weather:
        return Icons.thunderstorm_outlined;
      case AlertCategory.activity:
        return Icons.agriculture_outlined;
      case AlertCategory.seasonal:
        return Icons.calendar_month_outlined;
    }
  }
}

/// Model untuk single alert
class WeatherAlert {
  final String id;
  final String title;
  final String message;
  final AlertLevel level;
  final AlertCategory category;
  final DateTime timestamp;
  final String? actionText;
  final String? diseaseId;
  final List<String> affectedPlants;
  final Map<String, dynamic>? metadata;

  const WeatherAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.level,
    required this.category,
    required this.timestamp,
    this.actionText,
    this.diseaseId,
    this.affectedPlants = const [],
    this.metadata,
  });

  String get emoji {
    return '${level.emoji} ${_getCategoryEmoji()}';
  }

  String _getCategoryEmoji() {
    switch (category) {
      case AlertCategory.disease:
        return '🦠';
      case AlertCategory.weather:
        return '🌦️';
      case AlertCategory.activity:
        return '🌾';
      case AlertCategory.seasonal:
        return '📅';
    }
  }
}

/// Membuat peringatan dari prakiraan BMKG dan laporan wabah di sekitar.
class WeatherAlertService {
  const WeatherAlertService();

  /// Outbreaks closer than this are mentioned as a warning.
  static const double nearbyKm = 25;

  /// Alerts for [report], most urgent first. Only real data is used: without a
  /// forecast there are no weather alerts.
  List<WeatherAlert> generateAlerts(
    WeatherReport report, {
    List<String> plants = const [],
    List<OutbreakData> outbreaks = const [],
  }) {
    final time = report.fetchedAt;
    final alerts = <WeatherAlert>[
      ..._outbreakAlerts(report, outbreaks),
      for (final risk in PredictionEngine.predict(
        report.forecast,
        plants: plants,
      ))
        if (risk.riskLevel != RiskLevel.low)
          WeatherAlert(
            id: 'disease_${risk.diseaseId}',
            title: 'Waspada ${risk.diseaseName}',
            message:
                'Cuaca mendukung penyakit ini pada '
                '${risk.favourableDays.length} dari ${risk.forecastDays} hari '
                'ke depan. ${risk.contributingFactors.join('. ')}.',
            level: risk.riskLevel == RiskLevel.moderate
                ? AlertLevel.warning
                : AlertLevel.danger,
            category: AlertCategory.disease,
            timestamp: time,
            actionText: risk.preventiveActions.first,
            diseaseId: risk.diseaseId,
            affectedPlants: [risk.plantType],
          ),
      ..._weatherAlerts(report),
    ];

    final season = NTBSeasonalData.getCurrentSeason();
    alerts.add(
      WeatherAlert(
        id: 'season',
        title: '${season.seasonName} di NTB',
        message: 'Saran umum bulan ini: ${season.plantingRecommendation}.',
        level: AlertLevel.info,
        category: AlertCategory.seasonal,
        timestamp: time,
      ),
    );

    const order = {
      AlertLevel.danger: 0,
      AlertLevel.warning: 1,
      AlertLevel.info: 2,
    };
    // List.sort is not stable, so equal levels keep their order by index.
    final indexed = alerts.indexed.toList()
      ..sort((a, b) {
        final byLevel = order[a.$2.level]!.compareTo(order[b.$2.level]!);
        return byLevel != 0 ? byLevel : a.$1.compareTo(b.$1);
      });
    return [for (final (_, alert) in indexed) alert];
  }

  static Map<AlertLevel, int> countByLevel(List<WeatherAlert> alerts) => {
    for (final level in AlertLevel.values)
      level: alerts.where((alert) => alert.level == level).length,
  };

  List<WeatherAlert> _outbreakAlerts(
    WeatherReport report,
    List<OutbreakData> outbreaks,
  ) {
    const distance = Distance();
    final here = LatLng(report.district.latitude, report.district.longitude);
    return [
      for (final outbreak in outbreaks)
        if (outbreak.isOngoing &&
            distance.as(
                  LengthUnit.Kilometer,
                  here,
                  LatLng(outbreak.latitude, outbreak.longitude),
                ) <=
                nearbyKm)
          WeatherAlert(
            id: 'outbreak_${outbreak.id}',
            title: '${outbreak.diseaseName} dilaporkan di sekitar',
            message:
                '${outbreak.reportCount} laporan pengguna untuk '
                '${outbreak.affectedCrop} di sekitar ${outbreak.locationName}.',
            level:
                outbreak.status == OutbreakStatus.critical ||
                    outbreak.status == OutbreakStatus.spreading
                ? AlertLevel.danger
                : AlertLevel.warning,
            category: AlertCategory.disease,
            timestamp: outbreak.lastReportedAt,
            actionText: 'Periksa lahan Anda',
            diseaseId: outbreak.diseaseId,
            affectedPlants: [outbreak.affectedCrop],
          ),
    ];
  }

  List<WeatherAlert> _weatherAlerts(WeatherReport report) {
    final today = report.forecast.today;
    if (today == null) return const [];

    WeatherAlert alert(
      String id,
      AlertLevel level,
      String title,
      String message,
      String action,
    ) => WeatherAlert(
      id: id,
      title: title,
      message: message,
      level: level,
      category: AlertCategory.weather,
      timestamp: report.fetchedAt,
      actionText: action,
    );

    final hottest = today.maxTemperature ?? today.temperature;
    final temperature = hottest.toStringAsFixed(0);
    final wind = today.windSpeed.toStringAsFixed(0);
    return [
      if (today.rain == RainLevel.heavy)
        alert(
          'rain',
          AlertLevel.danger,
          '${today.conditionText} hari ini',
          'BMKG memprakirakan ${today.conditionText.toLowerCase()} di '
              '${report.district.name}.',
          'Bersihkan saluran air dan tunda penyemprotan',
        )
      else if (today.isRainy)
        alert(
          'rain',
          AlertLevel.warning,
          '${today.conditionText} hari ini',
          'Sekitar ${today.rainyHours} jam hujan diprakirakan di '
              '${report.district.name}.',
          'Tunda penyemprotan sampai daun kering',
        ),
      if (hottest > 35)
        alert(
          'heat',
          AlertLevel.danger,
          'Suhu sangat tinggi',
          'Suhu bisa mencapai $temperature°C.',
          'Tambah penyiraman di pagi dan sore hari',
        )
      else if (hottest > 33)
        alert(
          'heat',
          AlertLevel.warning,
          'Cuaca panas',
          'Suhu bisa mencapai $temperature°C.',
          'Semprot di pagi atau sore hari',
        ),
      if (today.windSpeed > 25)
        alert(
          'wind',
          AlertLevel.danger,
          'Angin kencang',
          'Kecepatan angin bisa mencapai $wind km/jam.',
          'Pasang penyangga dan jangan menyemprot',
        )
      else if (today.windSpeed > 20)
        alert(
          'wind',
          AlertLevel.warning,
          'Angin cukup kencang',
          'Kecepatan angin bisa mencapai $wind km/jam.',
          'Tunda penyemprotan',
        ),
    ];
  }
}
