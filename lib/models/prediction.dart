// AgriVision NTB - Prediction Model
// Risiko penyakit dari prakiraan cuaca BMKG.
//
// Mesin ini memakai aturan, bukan model yang dilatih. Setiap aturan mencocokkan
// suhu, kelembaban, dan hujan harian dengan kondisi yang mendukung penyakit.
// Ambangnya perkiraan umum dan belum diuji di lapangan NTB, jadi hasilnya
// dipakai untuk memutuskan kapan memeriksa lahan, bukan sebagai kepastian wabah.

import 'weather.dart';

enum RiskLevel { low, moderate, high, critical }

class DiseasePrediction {
  final String diseaseId;
  final String diseaseName;
  final String plantType;
  final String location;
  final RiskLevel riskLevel;

  /// Forecast days on which the weather favours the disease.
  final List<DateTime> favourableDays;
  final int forecastDays;
  final List<String> contributingFactors;
  final List<String> preventiveActions;

  const DiseasePrediction({
    required this.diseaseId,
    required this.diseaseName,
    required this.plantType,
    required this.location,
    required this.riskLevel,
    required this.favourableDays,
    required this.forecastDays,
    required this.contributingFactors,
    required this.preventiveActions,
  });

  String get riskText {
    switch (riskLevel) {
      case RiskLevel.low:
        return 'Risiko Rendah';
      case RiskLevel.moderate:
        return 'Risiko Sedang';
      case RiskLevel.high:
        return 'Risiko Tinggi';
      case RiskLevel.critical:
        return 'Risiko Kritis';
    }
  }
}

class _Rule {
  final String diseaseId;
  final String diseaseName;
  final String plantType;

  /// Insects spread this disease, so weather alone never makes it critical.
  final bool spreadByInsects;
  final bool Function(Weather day) favours;
  final List<String> factors;
  final List<String> actions;

  const _Rule({
    required this.diseaseId,
    required this.diseaseName,
    required this.plantType,
    this.spreadByInsects = false,
    required this.favours,
    required this.factors,
    required this.actions,
  });
}

class PredictionEngine {
  const PredictionEngine._();

  static final List<_Rule> _rules = [
    _Rule(
      diseaseId: 'rice_blast',
      diseaseName: 'Blas Padi',
      plantType: 'Padi',
      favours: (day) => _wet(day, humidity: 85, from: 22, to: 29),
      factors: [
        'Kelembaban 85% atau lebih',
        'Suhu rata-rata 22-29°C',
        'Hujan membuat daun lama basah',
      ],
      actions: [
        'Periksa daun dan leher malai setiap 2-3 hari',
        'Kurangi pupuk nitrogen yang berlebihan',
        'Jaga jarak tanam dan drainase',
      ],
    ),
    _Rule(
      diseaseId: 'corn_downy_mildew',
      diseaseName: 'Bulai Jagung',
      plantType: 'Jagung',
      favours: (day) => _wet(day, humidity: 85, from: 22, to: 28),
      factors: [
        'Kelembaban 85% atau lebih',
        'Suhu rata-rata 22-28°C',
        'Hujan dan embun panjang',
      ],
      actions: [
        'Cabut dan musnahkan tanaman bergejala',
        'Pakai varietas tahan dan benih yang sudah dilapisi fungisida',
        'Hindari menanam di sebelah lahan yang sakit',
      ],
    ),
    _Rule(
      diseaseId: 'chili_anthracnose',
      diseaseName: 'Antraknosa Cabai',
      plantType: 'Cabai',
      favours: (day) => _wet(day, humidity: 80, from: 24, to: 31),
      factors: [
        'Percikan hujan menyebarkan spora',
        'Kelembaban 80% atau lebih',
      ],
      actions: [
        'Petik dan musnahkan buah yang sakit',
        'Panen buah matang sebelum hujan',
        'Pakai mulsa untuk mencegah percikan tanah',
      ],
    ),
    _Rule(
      diseaseId: 'onion_purple_blotch',
      diseaseName: 'Bercak Ungu Bawang',
      plantType: 'Bawang Merah',
      favours: (day) => _wet(day, humidity: 80, from: 21, to: 30),
      factors: ['Percikan hujan menyebarkan spora', 'Daun basah terlalu lama'],
      actions: [
        'Perbaiki drainase bedengan',
        'Jangan menanam terlalu rapat',
        'Bilas daun di pagi hari setelah hujan malam',
      ],
    ),
    _Rule(
      diseaseId: 'chili_yellow_leaf_curl',
      diseaseName: 'Keriting Kuning Cabai',
      plantType: 'Cabai',
      spreadByInsects: true,
      favours: (day) => _dryAndWarm(day),
      factors: ['Cuaca kering dan hangat', 'Kutu kebul lebih aktif'],
      actions: [
        'Pasang perangkap kuning',
        'Pakai mulsa perak',
        'Cabut tanaman bergejala sejak dini',
      ],
    ),
    _Rule(
      diseaseId: 'rice_tungro',
      diseaseName: 'Tungro Padi',
      plantType: 'Padi',
      spreadByInsects: true,
      favours: (day) => _dryAndWarm(day),
      factors: ['Cuaca kering dan hangat', 'Wereng hijau lebih aktif'],
      actions: [
        'Pantau wereng hijau di pesemaian',
        'Tanam serempak dengan petani sekitar',
        'Pakai varietas tahan tungro',
      ],
    ),
  ];

  static bool _wet(
    Weather day, {
    required double humidity,
    required double from,
    required double to,
  }) =>
      day.isRainy &&
      day.humidity >= humidity &&
      day.temperature >= from &&
      day.temperature <= to;

  static bool _dryAndWarm(Weather day) =>
      !day.isRainy && day.humidity < 80 && day.temperature >= 28;

  /// Diseases that the forecast favours, highest risk first. [plants] limits the
  /// result to these crops; an empty list means every crop.
  static List<DiseasePrediction> predict(
    WeatherForecast forecast, {
    List<String> plants = const [],
  }) {
    final days = forecast.dailyForecast;
    final wanted = {for (final plant in plants) plant.toLowerCase()};
    final predictions = <DiseasePrediction>[];

    for (final rule in _rules) {
      final plant = rule.plantType.toLowerCase();
      if (wanted.isNotEmpty && !wanted.any((w) => plant.startsWith(w))) {
        continue;
      }
      final matches = days.where(rule.favours).toList();
      if (matches.isEmpty) continue;
      predictions.add(
        DiseasePrediction(
          diseaseId: rule.diseaseId,
          diseaseName: rule.diseaseName,
          plantType: rule.plantType,
          location: forecast.locationName,
          riskLevel: _level(rule, matches, days.length),
          favourableDays: [for (final day in matches) day.date],
          forecastDays: days.length,
          contributingFactors: rule.factors,
          preventiveActions: rule.actions,
        ),
      );
    }
    predictions.sort((a, b) => b.riskLevel.index.compareTo(a.riskLevel.index));
    return predictions;
  }

  static RiskLevel _level(_Rule rule, List<Weather> matches, int days) {
    if (matches.length == 1) return RiskLevel.low;
    if (rule.spreadByInsects || matches.length < days) {
      return RiskLevel.moderate;
    }
    final longRain = matches.where((day) => day.rainyHours >= 9).length;
    return longRain >= 2 ? RiskLevel.critical : RiskLevel.high;
  }
}
