// AgriVision NTB - Prediction Alert Screen
// Screen untuk prediksi wabah dan peringatan dini

import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../models/prediction.dart';
import '../../models/disease.dart';
import '../../providers/field_provider.dart';
import '../../services/weather_alert_service.dart';
import '../../services/weather_service.dart';
import '../../widgets/district_picker.dart';
import '../encyclopedia/disease_detail_screen.dart';
import '../../config/app_theme.dart';

class PredictionAlertScreen extends StatefulWidget {
  const PredictionAlertScreen({super.key});

  @override
  State<PredictionAlertScreen> createState() => _PredictionAlertScreenState();
}

class _PredictionAlertScreenState extends State<PredictionAlertScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FieldProvider>().loadWeather();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            title: Text('prediction.title'.tr()),
            bottom: TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: 'prediction.tab_predictions'.tr()),
                Tab(text: 'prediction.tab_alerts'.tr()),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [_buildPredictionsTab(), _buildAlertsTab()],
        ),
      ),
    );
  }

  Widget _buildPredictionsTab() {
    return Column(
      children: [
        const DistrictBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(
            'prediction.basis'.tr(),
            style: TextStyle(fontSize: 12, color: context.colors.muted),
          ),
        ),

        // Predictions List
        Expanded(
          child: _withWeather((report) {
            final predictions = PredictionEngine.predict(report.forecast);
            if (predictions.isEmpty) return _buildEmptyState(report);
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: predictions.length,
              itemBuilder: (context, index) =>
                  _PredictionCard(prediction: predictions[index], index: index),
            );
          }),
        ),
      ],
    );
  }

  /// Builds [child] with the forecast, or says that there is none.
  Widget _withWeather(Widget Function(WeatherReport report) child) {
    final field = context.watch<FieldProvider>();
    final report = field.weather;
    if (report != null) return child(report);
    if (field.isLoadingWeather) {
      return const Center(child: CircularProgressIndicator());
    }
    return WeatherUnavailableView(onRetry: () => field.loadWeather());
  }

  Widget _buildAlertsTab() {
    return _withWeather((report) {
      final alerts = context.read<FieldProvider>().alertsFor(const []);
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: alerts.length,
        itemBuilder: (context, index) => _AlertCard(
          alert: alerts[index],
          location: report.district.name,
          index: index,
        ),
      );
    });
  }

  Widget _buildEmptyState(WeatherReport report) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 80,
            color: context.colors.green,
          ),
          const SizedBox(height: 16),
          Text(
            'prediction.no_predictions'.tr(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: context.colors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'prediction.no_match'.tr(
              namedArgs: {'place': report.district.name},
            ),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.muted),
          ),
        ],
      ),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  final DiseasePrediction prediction;
  final int index;

  const _PredictionCard({required this.prediction, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _getRiskColor(context).withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getRiskColor(context).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Icon(
                      PredictionUIHelper.getRiskIcon(prediction.riskLevel),
                      size: 28,
                      color: _getRiskColor(context),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prediction.diseaseName,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: _getRiskColor(context),
                        ),
                      ),
                      Text(
                        prediction.plantType,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getRiskColor(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    prediction.riskText,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline
                Row(
                  children: [
                    Icon(Icons.schedule, size: 18, color: context.colors.muted),
                    const SizedBox(width: 8),
                    Text(
                      'prediction.favourable_days'.tr(
                        namedArgs: {
                          'count': '${prediction.favourableDays.length}',
                          'total': '${prediction.forecastDays}',
                        },
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.text,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Contributing Factors
                Text(
                  '${'prediction.contributing_factors'.tr()}:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...prediction.contributingFactors.take(3).map((factor) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: _getRiskColor(context),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            factor,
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

                const SizedBox(height: 16),

                // Preventive Actions
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.colors.greenTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.verified_user,
                            color: context.colors.green,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'prediction.preventive_actions'.tr(),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: context.colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...prediction.preventiveActions
                          .take(3)
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: context.colors.greenTint,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${entry.key + 1}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: context.colors.green,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      entry.value,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.green,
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

                const SizedBox(height: 14),

                // Action Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final disease = Disease.getById(prediction.diseaseId);
                      if (disease != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DiseaseDetailScreen(disease: disease),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: Text('prediction.view_disease_detail'.tr()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _getRiskColor(context),
                      side: BorderSide(color: _getRiskColor(context)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getRiskColor(BuildContext context) {
    switch (prediction.riskLevel) {
      case RiskLevel.low:
        return context.colors.green;
      case RiskLevel.moderate:
        return context.colors.amber;
      case RiskLevel.high:
        return context.colors.amber;
      case RiskLevel.critical:
        return context.colors.red;
    }
  }
}

class _AlertCard extends StatelessWidget {
  final WeatherAlert alert;
  final String location;
  final int index;

  const _AlertCard({
    required this.alert,
    required this.location,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _getSeverityColor().withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _getSeverityColor().withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(15),
              ),
            ),
            child: Row(
              children: [
                Icon(alert.category.icon, size: 24, color: _getSeverityColor()),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    alert.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _getSeverityColor(),
                    ),
                  ),
                ),
                Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: _getSeverityColor(),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.message,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),

                // Action Items
                if (alert.actionText != null) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [alert.actionText!].map((item) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.sunk,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 14,
                              color: context.colors.muted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                item,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // Timestamp
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14,
                      color: context.colors.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatTime(alert.timestamp),
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.muted,
                      ),
                    ),
                    ...[
                      const SizedBox(width: 16),
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: context.colors.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        location,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getSeverityColor() => alert.level.color;

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} ${'prediction.minutes_ago'.tr()}';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} ${'prediction.hours_ago'.tr()}';
    }
    return '${diff.inDays} ${'prediction.days_ago'.tr()}';
  }
}

class PredictionUIHelper {
  static IconData getRiskIcon(RiskLevel level) {
    switch (level) {
      case RiskLevel.critical:
        return Icons.dangerous;
      case RiskLevel.high:
        return Icons.warning;
      case RiskLevel.moderate:
        return Icons.info_outline;
      case RiskLevel.low:
        return Icons.check_circle_outline;
    }
  }
}
