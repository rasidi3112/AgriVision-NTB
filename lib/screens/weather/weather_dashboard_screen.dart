// AgriVision NTB - Weather Dashboard Screen
// Dashboard cuaca dan rekomendasi pertanian

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/app_theme.dart';
import '../../models/weather.dart';
import '../../models/prediction.dart';
import '../../providers/field_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/district_picker.dart';

class WeatherDashboardScreen extends StatefulWidget {
  const WeatherDashboardScreen({super.key});

  @override
  State<WeatherDashboardScreen> createState() => _WeatherDashboardScreenState();
}

class _WeatherDashboardScreenState extends State<WeatherDashboardScreen> {
  late Weather _currentWeather;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FieldProvider>().loadWeather();
    });
  }

  @override
  Widget build(BuildContext context) {
    final field = context.watch<FieldProvider>();
    final report = field.weather;
    if (report == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            const DistrictBar(),
            Expanded(
              child: field.isLoadingWeather
                  ? const Center(child: CircularProgressIndicator())
                  : WeatherUnavailableView(onRetry: () => field.loadWeather()),
            ),
          ],
        ),
      );
    }

    _currentWeather = report.current;
    // Advice is for the whole day, not only for the current three hours.
    final today = report.forecast.today ?? report.current;
    final bestDay = report.forecast.bestDayForSpraying;
    final recommendation = today.farmingRecommendation;
    final diseaseRisks = PredictionEngine.predict(report.forecast);
    final seasonInfo = NTBSeasonalData.getCurrentSeason();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: CustomScrollView(
        slivers: [
          // Weather Header
          SliverAppBar(
            expandedHeight: 400,
            floating: false,
            pinned: true,
            backgroundColor: _getWeatherColor(),
            elevation: 0,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                color: Colors.white,
                onPressed: () => Navigator.pop(context),
                tooltip: 'Kembali',
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _getWeatherColor(),
                      _getWeatherColor().withValues(alpha: 0.8),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: Colors.white.withValues(alpha: 0.9),
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => showDistrictPicker(context),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        report.district.regency,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Kec. ${report.district.name}',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.8,
                                          ),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _getSeasonIcon(seasonInfo.season),
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    seasonInfo.seasonName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _getWeatherIcon(_currentWeather.condition),
                              size: 80,
                              color: Colors.white,
                            ).animate().scale(delay: 300.ms),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_currentWeather.temperature.toInt()}°',
                                  style: const TextStyle(
                                    fontSize: 64,
                                    fontWeight: FontWeight.w200,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  _currentWeather.conditionText,
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Weather Stats
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildWeatherStat(
                                Icons.water_drop_outlined,
                                '${_currentWeather.humidity.toInt()}%',
                                'weather_dash.humidity'.tr(),
                              ),
                              _buildWeatherStat(
                                Icons.air,
                                '${_currentWeather.windSpeed.toStringAsFixed(0)} km/jam',
                                'weather_dash.wind'.tr(),
                              ),
                              _buildWeatherStat(
                                Icons.umbrella_outlined,
                                today.rainText,
                                'weather_dash.rainfall'.tr(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Farming Recommendation
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        recommendation.statusEmoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'weather_dash.today_recommendation'.tr(),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recommendation.message,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Activity Icons
                  Row(
                    children: [
                      _buildActivityIndicator(
                        '💨',
                        'weather_dash.spray'.tr(),
                        recommendation.canSpray,
                      ),
                      _buildActivityIndicator(
                        '🌾',
                        'weather_dash.harvest'.tr(),
                        recommendation.canHarvest,
                      ),
                      _buildActivityIndicator(
                        '🌱',
                        'weather_dash.plant'.tr(),
                        recommendation.canPlant,
                      ),
                      _buildActivityIndicator(
                        '💚',
                        'weather_dash.fertilize'.tr(),
                        recommendation.canFertilize,
                      ),
                    ],
                  ),
                  if (recommendation.warnings.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.amber[800],
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              recommendation.warnings.first,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.amber[900],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ).animate().fadeIn().slideY(begin: 0.1, end: 0),
          ),

          if (report.isStale)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  'weather_dash.stale'.tr(
                    namedArgs: {
                      'time': DateFormat(
                        'd MMM HH:mm',
                        getSafeDateLocale(context),
                      ).format(report.fetchedAt),
                    },
                  ),
                  style: TextStyle(color: Colors.orange[800], fontSize: 13),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  const Icon(Icons.event_available, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      bestDay == null
                          ? 'weather_dash.no_spray_day'.tr()
                          : 'weather_dash.best_spray_day'.tr(
                              namedArgs: {
                                'day': DateFormat(
                                  'EEEE, d MMMM',
                                  getSafeDateLocale(context),
                                ).format(bestDay.date),
                              },
                            ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Disease Risk Alert
          if (diseaseRisks.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber,
                          color: Colors.red[700],
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'weather_dash.disease_risk_warning'.tr(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red[800],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...diseaseRisks
                        .take(2)
                        .map(
                          (risk) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 14,
                                  color: _getRiskColor(risk.riskLevel),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        risk.diseaseName,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.red[800],
                                        ),
                                      ),
                                      Text(
                                        '${risk.riskText}. '
                                        '${risk.contributingFactors.join(', ')}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.red[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
            ),

          // 7-Day Forecast
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        color: Colors.grey[700],
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'weather_dash.forecast_3_days'.tr(),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 130,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: report.forecast.dailyForecast.length,
                      itemBuilder: (context, index) {
                        return _ForecastCard(
                          weather: report.forecast.dailyForecast[index],
                          isToday: index == 0,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Seasonal Info
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryGreen.withValues(alpha: 0.1),
                    AppTheme.primaryGreen.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getSeasonIcon(seasonInfo.season),
                        size: 28,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              seasonInfo.seasonName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${'weather.avg_rainfall'.tr()}: ${seasonInfo.avgRain}mm',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates,
                          color: Colors.amber[700],
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            seasonInfo.plantingRecommendation,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('💡', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Text(
                        'weather.tips_today'.tr(),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...recommendation.recommendations
                      .take(3)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: (100 * entry.key).ms);
                      }),
                ],
              ),
            ),
          ),

          // BMKG Attribution - Wajib ditampilkan sesuai kebijakan sumber data
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue[100]!),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.verified,
                      color: Colors.blue[700],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sumber Data Cuaca',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'BMKG (Badan Meteorologi, Klimatologi, dan Geofisika)',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getWeatherColor() {
    switch (_currentWeather.condition) {
      case 'sunny':
        return const Color(0xFFFFA726);
      case 'partly_cloudy':
        return const Color(0xFF42A5F5);
      case 'cloudy':
        return const Color(0xFF78909C);
      case 'light_rain':
      case 'rain':
        return const Color(0xFF5C6BC0);
      case 'heavy_rain':
      case 'thunderstorm':
        return const Color(0xFF455A64);
      default:
        return const Color(0xFF42A5F5);
    }
  }

  IconData _getWeatherIcon(String condition) {
    switch (condition.toLowerCase()) {
      case 'sunny':
      case 'cerah':
        return Icons.wb_sunny_rounded;
      case 'partly_cloudy':
      case 'berawan_sebagian':
        return Icons.wb_cloudy_rounded;
      case 'cloudy':
      case 'berawan':
        return Icons.cloud_rounded;
      case 'light_rain':
      case 'hujan_ringan':
      case 'rain':
      case 'hujan':
        return Icons.water_drop_rounded;
      case 'heavy_rain':
      case 'hujan_lebat':
      case 'thunderstorm':
      case 'badai':
        return Icons.thunderstorm_rounded;
      default:
        return Icons.wb_sunny_rounded;
    }
  }

  IconData _getSeasonIcon(String season) {
    if (season == 'hujan') return Icons.water_drop;
    if (season == 'kemarau') return Icons.wb_sunny;
    return Icons.cloud;
  }

  Color _getRiskColor(RiskLevel level) {
    if (level.index >= RiskLevel.high.index) return Colors.red;
    if (level == RiskLevel.moderate) return Colors.orange;
    return Colors.green;
  }

  Widget _buildWeatherStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 18, color: Colors.white),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildActivityIndicator(String emoji, String label, bool canDo) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: canDo ? Colors.green[50] : Colors.red[50],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Icon(
                  canDo ? Icons.check_circle : Icons.cancel,
                  color: canDo ? Colors.green[600] : Colors.red[400],
                  size: 14,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: canDo ? Colors.green[800] : Colors.red[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  final Weather weather;
  final bool isToday;

  const _ForecastCard({required this.weather, this.isToday = false});

  @override
  Widget build(BuildContext context) {
    final dayNames = [
      'days.sunday'.tr(),
      'days.monday'.tr(),
      'days.tuesday'.tr(),
      'days.wednesday'.tr(),
      'days.thursday'.tr(),
      'days.friday'.tr(),
      'days.saturday'.tr(),
    ];
    final dayName = isToday
        ? 'time.today'.tr()
        : dayNames[weather.date.weekday % 7];

    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (context) => Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  '$dayName, ${weather.date.day}/${weather.date.month}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Icon(
                  WeatherUIHelper.getWeatherIcon(weather.condition),
                  size: 64,
                  color: AppTheme.primaryGreen,
                ),
                const SizedBox(height: 16),
                Text(
                  '${weather.minTemperature?.round()}-${weather.maxTemperature?.round()}°C',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w200,
                  ),
                ),
                Text(
                  weather.conditionText.toUpperCase(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildDetailItem(
                      Icons.water_drop_outlined,
                      weather.isRainy
                          ? '${weather.rainText} · ${weather.rainyHours} jam'
                          : weather.rainText,
                      'weather_dash.rainfall'.tr(),
                      Colors.blue,
                    ),
                    _buildDetailItem(
                      Icons.opacity,
                      '${weather.humidity.toStringAsFixed(0)}%',
                      'weather_dash.humidity'.tr(),
                      Colors.teal,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isToday ? AppTheme.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              dayName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isToday ? Colors.white : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 6),
            Icon(
              WeatherUIHelper.getWeatherIcon(weather.condition),
              size: 32,
              color: isToday ? Colors.white : Colors.amber[700],
            ),
            const SizedBox(height: 6),
            Text(
              '${weather.temperature.toInt()}°',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isToday ? Colors.white : Colors.black87,
              ),
            ),
            if (weather.isRainy)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 10,
                    color: isToday ? Colors.white70 : Colors.blue[300],
                  ),
                  Text(
                    '${weather.rainyHours} jam',
                    style: TextStyle(
                      fontSize: 9,
                      color: isToday ? Colors.white70 : Colors.blue[400],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }
}

class WeatherUIHelper {
  static IconData getWeatherIcon(String condition) {
    switch (condition.toLowerCase()) {
      case 'sunny':
      case 'cerah':
        return Icons.wb_sunny_rounded;
      case 'partly_cloudy':
      case 'berawan_sebagian':
        return Icons.wb_cloudy_rounded;
      case 'cloudy':
      case 'berawan':
        return Icons.cloud_rounded;
      case 'light_rain':
      case 'hujan_ringan':
      case 'rain':
      case 'hujan':
        return Icons.water_drop_rounded;
      case 'heavy_rain':
      case 'hujan_lebat':
      case 'thunderstorm':
      case 'badai':
        return Icons.thunderstorm_rounded;
      default:
        return Icons.wb_sunny_rounded;
    }
  }
}
