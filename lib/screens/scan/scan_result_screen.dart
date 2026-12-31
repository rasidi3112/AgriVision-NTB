// AgriVision NTB - Scan Result Screen
// Layar hasil scan daun

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/scan_result.dart';
import '../../providers/app_provider.dart';
import '../../utils/scan_text.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/gamification_widgets.dart';
import '../../services/voice_output_service.dart';
import '../../services/pdf_export_service.dart';
import '../../services/gamification_service.dart';
import '../consultation/consultation_screen.dart';

class ScanResultScreen extends StatelessWidget {
  final ScanResult scanResult;

  const ScanResultScreen({super.key, required this.scanResult});

  Color _getSeverityColor(BuildContext context) {
    if (scanResult.isPending || scanResult.isUncertain) {
      return context.colors.amber;
    }
    switch (scanResult.severityLevel) {
      case SeverityLevel.healthy:
        return context.colors.green;
      case SeverityLevel.low:
        return AppTheme.severityLow;
      case SeverityLevel.medium:
        return AppTheme.severityMedium;
      case SeverityLevel.high:
        return AppTheme.severityHigh;
      case SeverityLevel.critical:
        return AppTheme.severityCritical;
    }
  }

  IconData _getSeverityIcon() {
    if (scanResult.isPending) return Icons.hourglass_top;
    if (scanResult.isUncertain) return Icons.help_outline;
    switch (scanResult.severityLevel) {
      case SeverityLevel.healthy:
        return Icons.check_circle;
      case SeverityLevel.low:
        return Icons.info;
      case SeverityLevel.medium:
        return Icons.warning;
      case SeverityLevel.high:
        return Icons.error;
      case SeverityLevel.critical:
        return Icons.dangerous;
    }
  }

  Widget _buildNotice(BuildContext context, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.amberTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.line),
      ),
      child: Text(message, style: const TextStyle(height: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isHealthy = scanResult.isHealthy;
    final disease = scanResult.detectedDisease;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Image Header
          SliverAppBar(pinned: true, title: Text('scan.result'.tr())),
          if (File(scanResult.imagePath).existsSync())
            SliverToBoxAdapter(
              child: Image.file(
                File(scanResult.imagePath),
                height: 260,
                fit: BoxFit.cover,
              ),
            ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(
                    text: scanStatusText(scanResult),
                    color: _getSeverityColor(context),
                    icon: _getSeverityIcon(),
                  ),
                  const SizedBox(height: 8),
                  // Disease Name or Healthy status
                  Text(
                    scanTitle(scanResult),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  if (disease != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      disease.name,
                      style: TextStyle(
                        fontSize: 16,
                        color: context.colors.muted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (scanResult.isPending || scanResult.isUncertain) ...[
                    const SizedBox(height: 16),
                    _buildNotice(
                      context,
                      scanResult.isPending
                          ? 'scan.pending_message'.tr()
                          : 'scan.uncertain_message'.tr(),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Confidence & Severity
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          context,
                          title: 'scan.confidence'.tr(),
                          value: scanResult.confidenceText,
                          icon: Icons.analytics,
                          color: context.colors.info,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildInfoCard(
                          context,
                          title: 'scan.severity'.tr(),
                          value: scanResult.severityPercentText,
                          icon: Icons.speed,
                          color: _getSeverityColor(context),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Plant Type & Location
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          context,
                          title: 'history.sort_plant'.tr(),
                          value: scanResult.plantType,
                          icon: Icons.eco,
                          color: context.colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildInfoCard(
                          context,
                          title: 'common.location'.tr(),
                          value: scanResult.locationName ?? 'NTB',
                          icon: Icons.location_on,
                          color: context.colors.amber,
                          isSmallText: true,
                        ),
                      ),
                    ],
                  ),

                  if (disease != null) ...[
                    const SizedBox(height: 32),

                    // Disease Description
                    _buildSection(
                      context,
                      title: 'disease_section.about_disease'.tr(),
                      content: disease.description,
                    ),

                    const SizedBox(height: 24),

                    // Symptoms
                    _buildSection(
                      context,
                      title: 'disease.symptoms'.tr(),
                      content: disease.symptoms,
                    ),

                    const SizedBox(height: 24),

                    // Causes
                    _buildSection(
                      context,
                      title: 'disease.causes'.tr(),
                      content: disease.causes,
                    ),

                    const SizedBox(height: 24),

                    // Affected Plants
                    if (disease.affectedPlants.isNotEmpty)
                      _buildAffectedPlants(disease.affectedPlants),
                  ] else if (isHealthy) ...[
                    const SizedBox(height: 32),
                    // Healthy plant message
                    AppCard(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Icon(
                            Icons.task_alt,
                            size: 48,
                            color: context.colors.green,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'scan.congratulations'.tr(),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: context.colors.green,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'scan.healthy_message'.tr().replaceAll(
                              '{plant}',
                              scanResult.plantType,
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.colors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Voice Output Button for elderly farmers
                  Builder(
                    builder: (context) {
                      final voiceService = VoiceOutputService();

                      // Hide button if voice feature is disabled
                      if (!voiceService.isEnabled ||
                          !(isHealthy || scanResult.isDiseased)) {
                        return const SizedBox.shrink();
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final diseaseName =
                                scanResult.detectedDisease?.nameIndonesia ??
                                'common.healthy'.tr();

                            // Initialize language first to be sure
                            voiceService.initialize().then((_) {
                              final message = isHealthy
                                  ? 'voice.scan_result_healthy'.tr(
                                      namedArgs: {
                                        'plant': scanResult.plantType,
                                      },
                                    )
                                  : (scanResult.hasSeverity
                                            ? 'voice.scan_result_disease'
                                            : 'voice.scan_result_disease_short')
                                        .tr(
                                          namedArgs: {
                                            'plant': scanResult.plantType,
                                            'disease': diseaseName,
                                            'severity': scanResult
                                                .severityPercentage
                                                .toStringAsFixed(0),
                                          },
                                        );
                              voiceService.speak(
                                message,
                                ignoreEnabledState: true,
                              );
                            });
                          },
                          icon: const Icon(Icons.volume_up_outlined, size: 24),
                          label: Text(
                            'voice.speak_button'.tr(),
                            style: const TextStyle(fontSize: 16),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                        ),
                      );
                    },
                  ),

                  // Action Buttons
                  if (!isHealthy)
                    PrimaryButton(
                      text: 'consultation.title'.tr(),
                      icon: Icons.chat,
                      onPressed: () {
                        Provider.of<AppProvider>(
                          context,
                          listen: false,
                        ).setCurrentScanResult(scanResult);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ConsultationScreen(),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 16),

                  // Secondary actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            // Share result with image
                            final diseaseText = scanTitle(scanResult);
                            final severityText = scanResult.severityPercentText;
                            final shareText =
                                '''
Hasil Scan AgriVision NTB

Penyakit: $diseaseText
Tingkat Keparahan: $severityText
Tanggal: ${scanResult.scanDate.day}/${scanResult.scanDate.month}/${scanResult.scanDate.year}

${scanResult.detectedDisease?.description ?? ''}

Hasil ini perkiraan awal. Pastikan dengan penyuluh pertanian setempat.
''';

                            // Copy to clipboard
                            await Clipboard.setData(
                              ClipboardData(text: shareText),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    'Hasil scan disalin ke clipboard!',
                                  ),
                                  backgroundColor: AppTheme.primaryGreen,
                                  behavior: SnackBarBehavior.floating,
                                  action: SnackBarAction(
                                    label: 'OK',
                                    textColor: Colors.white,
                                    onPressed: () {},
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.share),
                          label: Text('common.share'.tr()),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: context.colors.green,
                            side: BorderSide(color: context.colors.green),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Export PDF Button
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            // Show loading
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (ctx) => Center(
                                child: CircularProgressIndicator(
                                  color: context.colors.green,
                                ),
                              ),
                            );

                            // Generate PDF
                            final pdfService = PdfExportService();
                            final langCode = context.locale.languageCode;
                            final pdfFile = await pdfService.generateScanReport(
                              scanResult,
                              languageCode: langCode,
                            );

                            // Close loading
                            if (context.mounted) Navigator.pop(context);

                            if (pdfFile != null && context.mounted) {
                              // Show options dialog
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(16),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: context.colors.line,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Icon(
                                        Icons.picture_as_pdf,
                                        size: 48,
                                        color: context.colors.red,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'pdf.pdf_success'.tr(),
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: context.colors.text,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'pdf.pdf_action'.tr(),
                                        style: TextStyle(
                                          color: context.colors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () {
                                                Navigator.pop(ctx);
                                                pdfService.openPdf(pdfFile);
                                              },
                                              icon: const Icon(
                                                Icons.open_in_new,
                                              ),
                                              label: Text('pdf.open'.tr()),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.primaryGreen,
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 14,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () async {
                                                Navigator.pop(ctx);
                                                pdfService.sharePdf(
                                                  pdfFile,
                                                  languageCode: langCode,
                                                );
                                                // Track share for gamification
                                                final gamificationService =
                                                    GamificationService();
                                                final newBadges =
                                                    await gamificationService
                                                        .recordShare();
                                                if (newBadges.isNotEmpty &&
                                                    context.mounted) {
                                                  for (final badge
                                                      in newBadges) {
                                                    BadgeUnlockedPopup.show(
                                                      context,
                                                      badge,
                                                    );
                                                  }
                                                }
                                              },
                                              icon: const Icon(Icons.share),
                                              label: Text('common.share'.tr()),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppTheme.primaryGreen,
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 14,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                ),
                              );
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('pdf.pdf_failed'.tr()),
                                  backgroundColor: AppTheme.dangerRed,
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            Icons.picture_as_pdf,
                            color: context.colors.red,
                          ),
                          label: const Text('PDF'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: context.colors.red,
                            side: BorderSide(color: context.colors.red),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Scan Again Button
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.camera_alt),
                          label: Text('common.scan_again'.tr()),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: context.colors.green,
                            side: BorderSide(color: context.colors.green),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isSmallText = false,
  }) {
    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(color: context.colors.muted, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: isSmallText ? 14 : 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        AppCard(
          margin: EdgeInsets.zero,
          child: Text(
            content,
            style: TextStyle(color: context.colors.muted, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _buildAffectedPlants(List<String> plants) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'disease_section.infected_plants'.tr(),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: plants
              .map(
                (plant) => StatusBadge(
                  text: plant,
                  color: AppTheme.primaryGreen,
                  icon: Icons.eco,
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
