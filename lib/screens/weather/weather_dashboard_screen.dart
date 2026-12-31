// AgriVision NTB - Weather Dashboard Screen
// Dashboard cuaca dan rekomendasi pertanian

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/app_theme.dart';
import '../../widgets/common_widgets.dart';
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
        backgroundColor: context.colors.background,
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
      backgroundColor: context.colors.background,
      body: CustomScrollView(
        slivers: [
          // Weather Header
          SliverAppBar(pinned: true, title: Text('more_features.weather'.tr())),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => showDistrictPicker(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kec. ${report.district.name}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  report.district.regency,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: context.colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.expand_more),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                    child: Row(
                      children: [
                        Text(
                          '${_currentWeather.temperature.toInt()}°',
                          style: const TextStyle(
                            fontSize: 72,
                            height: 1,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            _currentWeather.conditionText,
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                        Icon(
                          _getWeatherIcon(_currentWeather.condition),
                          size: 56,
                          color: context.colors.green,
                        ),
                      ],
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        _buildWeatherStat(
                          '${_currentWeather.humidity.toInt()}%',
                          'weather_dash.humidity'.tr(),
                        ),
                        _buildWeatherStat(
                          '${_currentWeather.windSpeed.toStringAsFixed(0)} km/jam',
                          'weather_dash.wind'.tr(),
                        ),
                        _buildWeatherStat(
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

          // Farming Recommendation
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.colors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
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
                      color: context.colors.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Activity Icons
                  Row(
                    children: [
                      _buildActivityIndicator(
                        Icons.shower_outlined,
                        'weather_dash.spray'.tr(),
                        recommendation.canSpray,
                      ),
                      _buildActivityIndicator(
                        Icons.agriculture_outlined,
                        'weather_dash.harvest'.tr(),
                        recommendation.canHarvest,
                      ),
                      _buildActivityIndicator(
                        Icons.spa_outlined,
                        'weather_dash.plant'.tr(),
                        recommendation.canPlant,
                      ),
                      _buildActivityIndicator(
                        Icons.compost,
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
                        color: context.colors.amberTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: context.colors.amber,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              recommendation.warnings.first,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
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
                  style: TextStyle(color: context.colors.amber, fontSize: 13),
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
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.colors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber,
                          color: context.colors.amber,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'weather_dash.disease_risk_warning'.tr(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '${risk.riskText}. '
                                        '${risk.contributingFactors.join(', ')}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: context.colors.muted,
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
              ),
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
                        color: context.colors.muted,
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
                color: context.colors.greenTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.colors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getSeasonIcon(seasonInfo.season),
                        size: 28,
                        color: context.colors.green,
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
                                color: context.colors.muted,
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
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates,
                          color: context.colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            seasonInfo.plantingRecommendation,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.muted,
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
                      Icon(
                        Icons.tips_and_updates_outlined,
                        size: 22,
                        color: context.colors.green,
                      ),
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
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.colors.line),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: context.colors.greenTint,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: context.colors.green,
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
                                    color: context.colors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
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
                color: context.colors.greenTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.colors.line),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: context.colors.greenTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.verified,
                      color: context.colors.green,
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
                            color: context.colors.green,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'BMKG (Badan Meteorologi, Klimatologi, dan Geofisika)',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.colors.green,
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
    if (level.index >= RiskLevel.high.index) return context.colors.red;
    if (level == RiskLevel.moderate) return context.colors.amber;
    return context.colors.green;
  }

  Widget _buildWeatherStat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: context.colors.muted),
        ),
      ],
    ),
  );

  Widget _buildActivityIndicator(IconData icon, String label, bool canDo) {
    final c = context.colors;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 26, color: canDo ? c.green : c.muted),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          Text(
            canDo ? 'weather_dash.yes'.tr() : 'weather_dash.wait'.tr(),
            style: TextStyle(fontSize: 14, color: canDo ? c.green : c.red),
          ),
        ],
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
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: context.colors.line,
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
                  color: context.colors.green,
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
                    color: context.colors.text,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildDetailItem(
                      context,
                      Icons.water_drop_outlined,
                      weather.isRainy
                          ? '${weather.rainText} · ${weather.rainyHours} jam'
                          : weather.rainText,
                      'weather_dash.rainfall'.tr(),
                      context.colors.green,
                    ),
                    _buildDetailItem(
                      context,
                      Icons.opacity,
                      '${weather.humidity.toStringAsFixed(0)}%',
                      'weather_dash.humidity'.tr(),
                      context.colors.green,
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
          color: isToday ? AppTheme.primaryGreen : context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.colors.line),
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
                color: isToday ? Colors.white : context.colors.muted,
              ),
            ),
            const SizedBox(height: 6),
            Icon(
              WeatherUIHelper.getWeatherIcon(weather.condition),
              size: 32,
              color: isToday ? Colors.white : context.colors.amber,
            ),
            const SizedBox(height: 6),
            Text(
              '${weather.temperature.toInt()}°',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isToday ? Colors.white : context.colors.text,
              ),
            ),
            if (weather.isRainy)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 10,
                    color: isToday ? Colors.white70 : context.colors.green,
                  ),
                  Text(
                    '${weather.rainyHours} jam',
                    style: TextStyle(
                      fontSize: 9,
                      color: isToday ? Colors.white70 : context.colors.green,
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
    BuildContext context,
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
        Text(
          label,
          style: TextStyle(color: context.colors.muted, fontSize: 12),
        ),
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
