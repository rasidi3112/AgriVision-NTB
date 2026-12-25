// AgriVision NTB - Weather Model
// Model untuk data cuaca dan rekomendasi pertanian

/// Rain by category. BMKG publishes the category of a forecast, not an amount
/// in millimetres, so the farming rules use the category too.
enum RainLevel { none, light, moderate, heavy }

class Weather {
  final DateTime date;

  /// Average temperature in degrees Celsius.
  final double temperature;
  final double? minTemperature;
  final double? maxTemperature;

  /// Relative humidity in percent.
  final double humidity;

  /// Wind speed in km/h.
  final double windSpeed;

  /// sunny, partly_cloudy, cloudy, fog, light_rain, rain, heavy_rain or
  /// thunderstorm.
  final String condition;

  /// The original BMKG text.
  final String description;
  final double cloudCover;

  /// Forecast hours with rain on this day.
  final int rainyHours;
  final String? locationName;

  const Weather({
    required this.date,
    required this.temperature,
    this.minTemperature,
    this.maxTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.condition,
    this.description = '',
    this.cloudCover = 0,
    this.rainyHours = 0,
    this.locationName,
  });

  RainLevel get rain {
    switch (condition) {
      case 'light_rain':
        return RainLevel.light;
      case 'rain':
        return RainLevel.moderate;
      case 'heavy_rain':
      case 'thunderstorm':
        return RainLevel.heavy;
      default:
        return RainLevel.none;
    }
  }

  bool get isRainy => rain != RainLevel.none;

  String get rainText {
    switch (rain) {
      case RainLevel.none:
        return 'Tidak hujan';
      case RainLevel.light:
        return 'Ringan';
      case RainLevel.moderate:
        return 'Sedang';
      case RainLevel.heavy:
        return 'Lebat/petir';
    }
  }

  String get conditionText {
    switch (condition) {
      case 'sunny':
        return 'Cerah';
      case 'partly_cloudy':
        return 'Cerah Berawan';
      case 'cloudy':
        return 'Berawan';
      case 'fog':
        return 'Berkabut';
      case 'light_rain':
        return 'Hujan Ringan';
      case 'rain':
        return 'Hujan Sedang';
      case 'heavy_rain':
        return 'Hujan Lebat';
      case 'thunderstorm':
        return 'Hujan Petir';
      default:
        return description.isEmpty ? condition : description;
    }
  }

  /// What can be done in the field in this weather.
  FarmingRecommendation get farmingRecommendation {
    final hottest = maxTemperature ?? temperature;
    if (rain == RainLevel.moderate || rain == RainLevel.heavy) {
      return const FarmingRecommendation(
        canSpray: false,
        canHarvest: false,
        canPlant: false,
        canFertilize: false,
        message:
            'Tunda pekerjaan lapangan. Hujan mencuci pestisida dan pupuk '
            'serta merusak hasil panen.',
        warnings: ['Risiko penyakit jamur meningkat', 'Periksa drainase lahan'],
        recommendations: [
          'Bersihkan saluran air',
          'Pantau genangan',
          'Berteduh di bangunan saat ada petir',
        ],
      );
    }
    if (rain == RainLevel.light) {
      return const FarmingRecommendation(
        canSpray: false,
        canHarvest: false,
        canPlant: true,
        canFertilize: false,
        message: 'Hujan ringan. Baik untuk tanam, tunda penyemprotan.',
        warnings: ['Semprot hanya saat daun kering dan tidak ada hujan'],
        recommendations: [
          'Waktu baik untuk pindah tanam',
          'Periksa kesehatan tanaman',
        ],
      );
    }
    if (hottest > 35) {
      return const FarmingRecommendation(
        canSpray: false,
        canHarvest: true,
        canPlant: false,
        canFertilize: false,
        message: 'Cuaca sangat panas. Hindari menyemprot di siang hari.',
        warnings: ['Tanaman bisa stres panas'],
        recommendations: [
          'Semprot sebelum jam 8 pagi atau setelah jam 4 sore',
          'Tambah penyiraman',
        ],
      );
    }
    if (windSpeed > 20) {
      return const FarmingRecommendation(
        canSpray: false,
        canHarvest: true,
        canPlant: true,
        canFertilize: true,
        message: 'Angin kencang. Jangan menyemprot pestisida.',
        warnings: ['Semprotan mudah terbawa angin'],
        recommendations: ['Tunda penyemprotan', 'Pasang ajir atau penyangga'],
      );
    }
    if (humidity > 90) {
      return const FarmingRecommendation(
        canSpray: false,
        canHarvest: false,
        canPlant: true,
        canFertilize: true,
        message: 'Kelembaban sangat tinggi. Waspadai penyakit jamur.',
        warnings: ['Periksa gejala blas dan bercak daun'],
        recommendations: ['Kurangi penyiraman', 'Perbaiki sirkulasi udara'],
      );
    }
    return const FarmingRecommendation(
      canSpray: true,
      canHarvest: true,
      canPlant: true,
      canFertilize: true,
      message: 'Cuaca baik untuk kegiatan pertanian.',
      warnings: [],
      recommendations: ['Waktu terbaik menyemprot: pagi jam 6-9'],
    );
  }
}

class WeatherForecast {
  final List<Weather> dailyForecast;
  final String locationName;
  final DateTime lastUpdated;

  const WeatherForecast({
    required this.dailyForecast,
    required this.locationName,
    required this.lastUpdated,
  });

  Weather? get today => dailyForecast.isEmpty ? null : dailyForecast.first;

  /// The first day that is dry, calm and not too hot, or null.
  Weather? get bestDayForSpraying {
    for (final day in dailyForecast) {
      if (day.farmingRecommendation.canSpray) return day;
    }
    return null;
  }
}

class FarmingRecommendation {
  final bool canSpray;
  final bool canHarvest;
  final bool canPlant;
  final bool canFertilize;
  final String message;
  final List<String> warnings;
  final List<String> recommendations;

  const FarmingRecommendation({
    required this.canSpray,
    required this.canHarvest,
    required this.canPlant,
    required this.canFertilize,
    required this.message,
    required this.warnings,
    required this.recommendations,
  });

  String get statusEmoji {
    final possible = [
      canSpray,
      canHarvest,
      canPlant,
      canFertilize,
    ].where((can) => can).length;
    if (possible == 4) return '✅';
    return possible >= 2 ? '⚠️' : '❌';
  }
}

// Data cuaca musim di NTB
class NTBSeasonalData {
  static const Map<int, SeasonInfo> monthlySeasons = {
    1: SeasonInfo(
      season: 'hujan',
      avgRain: 250,
      avgTemp: 27,
      plantingRecommendation: 'Tanam padi, jagung',
    ),
    2: SeasonInfo(
      season: 'hujan',
      avgRain: 280,
      avgTemp: 27,
      plantingRecommendation: 'Perawatan tanaman',
    ),
    3: SeasonInfo(
      season: 'hujan',
      avgRain: 220,
      avgTemp: 27,
      plantingRecommendation: 'Tanam padi II',
    ),
    4: SeasonInfo(
      season: 'peralihan',
      avgRain: 120,
      avgTemp: 28,
      plantingRecommendation: 'Tanam cabai, tomat',
    ),
    5: SeasonInfo(
      season: 'kemarau',
      avgRain: 50,
      avgTemp: 28,
      plantingRecommendation: 'Tanam bawang merah',
    ),
    6: SeasonInfo(
      season: 'kemarau',
      avgRain: 30,
      avgTemp: 27,
      plantingRecommendation: 'Tanam bawang, semangka',
    ),
    7: SeasonInfo(
      season: 'kemarau',
      avgRain: 20,
      avgTemp: 26,
      plantingRecommendation: 'Panen padi, tanam palawija',
    ),
    8: SeasonInfo(
      season: 'kemarau',
      avgRain: 15,
      avgTemp: 26,
      plantingRecommendation: 'Tanam kedelai, kacang',
    ),
    9: SeasonInfo(
      season: 'peralihan',
      avgRain: 40,
      avgTemp: 27,
      plantingRecommendation: 'Persiapan tanam padi',
    ),
    10: SeasonInfo(
      season: 'hujan',
      avgRain: 100,
      avgTemp: 28,
      plantingRecommendation: 'Tanam padi I',
    ),
    11: SeasonInfo(
      season: 'hujan',
      avgRain: 180,
      avgTemp: 28,
      plantingRecommendation: 'Tanam jagung',
    ),
    12: SeasonInfo(
      season: 'hujan',
      avgRain: 230,
      avgTemp: 27,
      plantingRecommendation: 'Perawatan tanaman',
    ),
  };

  static SeasonInfo getCurrentSeason() {
    return monthlySeasons[DateTime.now().month] ?? monthlySeasons[1]!;
  }

  static String getPlantingCalendarAdvice() {
    final month = DateTime.now().month;
    return monthlySeasons[month]?.plantingRecommendation ??
        'Periksa kondisi lahan';
  }
}

class SeasonInfo {
  final String season;
  final double avgRain;
  final double avgTemp;
  final String plantingRecommendation;

  const SeasonInfo({
    required this.season,
    required this.avgRain,
    required this.avgTemp,
    required this.plantingRecommendation,
  });

  String get seasonEmoji {
    switch (season) {
      case 'hujan':
        return '🌧️';
      case 'kemarau':
        return '☀️';
      case 'peralihan':
        return '⛅';
      default:
        return '🌤️';
    }
  }

  String get seasonName {
    switch (season) {
      case 'hujan':
        return 'Musim Hujan';
      case 'kemarau':
        return 'Musim Kemarau';
      case 'peralihan':
        return 'Musim Peralihan';
      default:
        return season;
    }
  }
}
