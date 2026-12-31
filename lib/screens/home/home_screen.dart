// AgriVision NTB - Home Screen
// Layar utama aplikasi

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/app_theme.dart';
import '../../data/ntb_regions.dart';
import '../../providers/app_provider.dart';
import '../../providers/field_provider.dart';
import '../../utils/scan_text.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/crop_icon.dart';
import '../../widgets/weather_alert_widgets.dart';
import '../../services/weather_alert_service.dart';
import '../scan/scan_result_screen.dart';
import '../scan/scan_screen.dart';
import '../consultation/consultation_screen.dart';
import '../map/outbreak_map_screen.dart';
import '../calculator/calculator_screen.dart';
import '../calendar/calendar_screen.dart';
import '../search/search_screen.dart';
import '../history/history_screen.dart';
import '../encyclopedia/encyclopedia_screen.dart';
import '../plant_guide/plant_guide_screen.dart';
import '../pesticide/pesticide_finder_screen.dart';
import '../weather/weather_dashboard_screen.dart';
import '../prediction/prediction_alert_screen.dart';
import '../farm/farm_management_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FieldProvider>().initialize(
        context.read<AppProvider>().currentUser,
      );
    });
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 10) return 'home.greeting_morning'.tr();
    if (hour < 15) return 'home.greeting_afternoon'.tr();
    if (hour < 18) return 'home.greeting_evening'.tr();
    return 'home.greeting_night'.tr();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Consumer2<AppProvider, FieldProvider>(
          builder: (context, provider, field, child) {
            final alerts = field.alertsFor(
              provider.currentUser?.farmTypes ?? const [],
            );
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildHeader(provider),
                const TenunBand(),
                _buildStats(provider.statistics),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (alerts.isNotEmpty)
                        ..._buildAlerts(alerts, field.district),
                      ..._buildRecentScans(provider),
                      ..._buildTreatments(provider),
                      SectionTitle('home.main_features'.tr()),
                      _buildLinks(_mainLinks()),
                      SectionTitle('more_features.title'.tr()),
                      _buildLinks(_moreLinks()),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(AppProvider provider) {
    return Container(
      color: AppTheme.primaryGreen,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 16,
        20,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: const TextStyle(
                        color: Color(0xFFCFE3D5),
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      provider.currentUser?.name ?? 'Petani',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.isSyncing)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              IconButton(
                onPressed: () => _open(const SearchScreen()),
                tooltip: 'home.search_placeholder'.tr(),
                color: Colors.white,
                iconSize: 28,
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Material(
            color: AppTheme.riceYellow,
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _open(const ScanScreen()),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      color: AppTheme.onRice,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'scan.title'.tr(),
                            style: const TextStyle(
                              color: AppTheme.onRice,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'home.scan_description'.tr(),
                            style: const TextStyle(
                              color: AppTheme.onRice,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(Map<String, dynamic> stats) {
    final c = context.colors;
    Widget stat(String label, Object? value, Widget screen) => Expanded(
      child: InkWell(
        onTap: () => _open(screen),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              Text(
                '${value ?? 0}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );

    return Material(
      color: c.surface,
      shape: Border(bottom: BorderSide(color: c.line)),
      child: Row(
        children: [
          stat(
            'home.total_scans'.tr(),
            stats['total_scans'],
            const HistoryScreen(),
          ),
          stat(
            'home.diseased'.tr(),
            stats['diseases_detected'],
            const HistoryScreen(),
          ),
          stat(
            'home.schedules'.tr(),
            stats['upcoming_treatments'],
            const CalendarScreen(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAlerts(List<WeatherAlert> alerts, NtbDistrict district) =>
      [
        SectionTitle('${'home.field_alerts'.tr()} · ${district.name}'),
        WeatherAlertSummary(
          alerts: alerts,
          onViewAll: () => WeatherAlertsSheet.show(context, alerts),
        ),
        const SizedBox(height: 8),
      ];

  List<Widget> _buildRecentScans(AppProvider provider) {
    final scans = provider.scanResults.take(3).toList();
    if (scans.isEmpty) return const [];
    final c = context.colors;
    return [
      SectionTitle(
        'home.recent_scans'.tr(),
        action: 'home.view_all'.tr(),
        onAction: () => _open(const HistoryScreen()),
      ),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, scan) in scans.indexed) ...[
              if (i > 0) const Divider(indent: 72),
              InkWell(
                onTap: () {
                  provider.setCurrentScanResult(scan);
                  _open(ScanResultScreen(scanResult: scan));
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CropIcon(scan.plantType),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              scanTitle(scan),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${scan.plantType} · '
                              '${'scan.confidence_short'.tr()} '
                              '${scan.confidenceText.toLowerCase()}',
                              style: TextStyle(color: c.muted, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        text: scanStatusText(scan),
                        color: scan.isDiseased
                            ? c.red
                            : scan.isHealthy
                            ? c.green
                            : c.amber,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  List<Widget> _buildTreatments(AppProvider provider) {
    final upcoming = provider.upcomingSchedules.take(2).toList();
    if (upcoming.isEmpty) return const [];
    final c = context.colors;
    return [
      SectionTitle(
        'home.upcoming_treatments'.tr(),
        action: 'home.view_all'.tr(),
        onAction: () => _open(const CalendarScreen()),
      ),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, schedule) in upcoming.indexed) ...[
              if (i > 0) const Divider(indent: 72),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Icon(schedule.typeIcon, color: c.green, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            schedule.treatmentName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            schedule.dosage,
                            style: TextStyle(color: c.muted, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      schedule.statusText,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: schedule.isOverdue || schedule.daysFromToday == 0
                            ? c.red
                            : c.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  Widget _buildLinks(List<LinkRow> links) => AppCard(
    margin: const EdgeInsets.only(bottom: 8),
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, link) in links.indexed) ...[
          if (i > 0) const Divider(indent: 58),
          link,
        ],
      ],
    ),
  );

  List<LinkRow> _mainLinks() => [
    LinkRow(
      icon: Icons.forum_outlined,
      title: 'consultation.title'.tr(),
      subtitle: 'consultation.ask_ai'.tr(),
      onTap: () => _open(const ConsultationScreen()),
    ),
    LinkRow(
      icon: Icons.wb_cloudy_outlined,
      title: 'more_features.weather'.tr(),
      subtitle: 'more_features.weather_desc'.tr(),
      onTap: () => _open(const WeatherDashboardScreen()),
    ),
    LinkRow(
      icon: Icons.warning_amber_rounded,
      title: 'more_features.prediction'.tr(),
      subtitle: 'more_features.prediction_desc'.tr(),
      onTap: () => _open(const PredictionAlertScreen()),
    ),
    LinkRow(
      icon: Icons.map_outlined,
      title: 'map.title'.tr(),
      subtitle: 'map.subtitle'.tr(),
      onTap: () => _open(const OutbreakMapScreen()),
    ),
  ];

  List<LinkRow> _moreLinks() => [
    LinkRow(
      icon: Icons.menu_book_outlined,
      title: 'more_features.encyclopedia'.tr(),
      subtitle: 'more_features.encyclopedia_desc'.tr(),
      onTap: () => _open(const EncyclopediaScreen()),
    ),
    LinkRow(
      icon: Icons.spa_outlined,
      title: 'more_features.plant_guide'.tr(),
      subtitle: 'more_features.plant_guide_desc'.tr(),
      onTap: () => _open(const PlantGuideScreen()),
    ),
    LinkRow(
      icon: Icons.science_outlined,
      title: 'more_features.pesticide'.tr(),
      subtitle: 'more_features.pesticide_desc'.tr(),
      onTap: () => _open(const PesticideFinderScreen()),
    ),
    LinkRow(
      icon: Icons.landscape_outlined,
      title: 'more_features.farm'.tr(),
      subtitle: 'more_features.farm_desc'.tr(),
      onTap: () => _open(const FarmManagementScreen()),
    ),
    LinkRow(
      icon: Icons.calculate_outlined,
      title: 'more_features.calculator'.tr(),
      subtitle: 'more_features.calculator_desc'.tr(),
      onTap: () => _open(const CalculatorScreen()),
    ),
  ];
}
