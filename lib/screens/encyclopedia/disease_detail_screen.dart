// AgriVision NTB - Disease Detail Screen
// Detail penyakit tanaman

import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/app_theme.dart';
import '../../models/disease.dart';
import '../../models/pesticide.dart';
import '../../services/content_service.dart';
import '../../services/gamification_service.dart';
import '../pesticide/pesticide_detail_screen.dart';

class DiseaseDetailScreen extends StatefulWidget {
  final Disease disease;

  const DiseaseDetailScreen({super.key, required this.disease});

  @override
  State<DiseaseDetailScreen> createState() => _DiseaseDetailScreenState();
}

class _DiseaseDetailScreenState extends State<DiseaseDetailScreen> {
  final ContentService _contentService = ContentService();
  String? _localizedDescription;
  String? _localizedSymptoms;
  String? _localizedCauses;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // The localized content needs the context, so didChangeDependencies loads it.
    GamificationService().recordLearning();
  }

  Future<void> _loadLocalizedContent() async {
    final langCode = context.locale.languageCode;

    // Untuk bahasa Indonesia, gunakan data default
    if (langCode == 'id') {
      setState(() {
        _localizedDescription = widget.disease.description;
        _localizedSymptoms = widget.disease.symptoms;
        _localizedCauses = widget.disease.causes;
        _isLoading = false;
      });
      return;
    }

    // Untuk bahasa lain, ambil dari content service
    final content = await _contentService.getDiseaseContent(
      widget.disease.id,
      langCode,
    );

    if (mounted) {
      setState(() {
        _localizedDescription =
            content?['description'] ?? widget.disease.description;
        _localizedSymptoms = content?['symptoms'] ?? widget.disease.symptoms;
        _localizedCauses = content?['causes'] ?? widget.disease.causes;
        _isLoading = false;
      });
    }
  }

  bool _didLoadContent = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load content when dependencies are ready (and on language change)
    if (!_didLoadContent) {
      _didLoadContent = true;
      _loadLocalizedContent();
    }
  }

  Disease get disease => widget.disease;

  @override
  Widget build(BuildContext context) {
    final treatments = Pesticide.getByDisease(disease.id);

    return Scaffold(
      backgroundColor: context.colors.background,
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(pinned: true, title: Text('encyclopedia.title'.tr())),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disease.nameIndonesia,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    disease.name,
                    style: TextStyle(
                      fontSize: 16,
                      color: context.colors.muted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Deskripsi
                  _buildSection(
                    title: 'disease_section.about_disease'.tr(),
                    icon: Icons.info_outline,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Text(
                            _localizedDescription ?? disease.description,
                            style: TextStyle(
                              fontSize: 15,
                              color: context.colors.muted,
                              height: 1.6,
                            ),
                          ),
                  ),

                  const SizedBox(height: 20),

                  // Gejala
                  _buildSection(
                    title: 'disease_section.symptoms'.tr(),
                    icon: Icons.visibility_outlined,
                    child: _buildBulletPoints(
                      (_localizedSymptoms ?? disease.symptoms).split(', '),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Penyebab
                  _buildSection(
                    title: 'disease_section.causes'.tr(),
                    icon: Icons.science_outlined,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.colors.amberTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.colors.line),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.biotech,
                            size: 24,
                            color: context.colors.amber,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _localizedCauses ?? disease.causes,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: context.colors.amber,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tanaman yang terinfeksi
                  _buildSection(
                    title: 'disease_section.infected_plants'.tr(),
                    icon: Icons.eco_outlined,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: disease.affectedPlants.map((plant) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.greenTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.colors.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.grass,
                                size: 18,
                                color: context.colors.green,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                plant,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: context.colors.green,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  if (treatments.isNotEmpty) ...[
                    const SizedBox(height: 24),

                    // Rekomendasi Pengobatan
                    Row(
                      children: [
                        Icon(
                          Icons.medical_services_outlined,
                          color: context.colors.green,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'disease_detail.recommended_treatment'.tr(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.colors.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    ...treatments
                        .take(4)
                        .map(
                          (pesticide) => _PesticideCard(
                            pesticide: pesticide,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PesticideDetailScreen(pesticide: pesticide),
                              ),
                            ),
                          ),
                        ),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),

      // Bottom Action
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: context.colors.surface),
        child: SafeArea(
          child: ElevatedButton.icon(
            onPressed: () {
              // Navigate to consultation with this disease context
              Navigator.pop(context);
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text('common.consult_ai'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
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
              Icon(icon, color: context.colors.muted, size: 20),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.colors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildBulletPoints(List<String> points) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: points.map((point) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 7),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _getSeverityColor(),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  point.trim(),
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.muted,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Color _getSeverityColor() {
    final name = disease.name.toLowerCase();
    if (name.contains('wilt') ||
        name.contains('virus') ||
        name.contains('tungro')) {
      return context.colors.red;
    } else if (name.contains('blight') || name.contains('rot')) {
      return context.colors.amber;
    } else if (name.contains('spot') || name.contains('rust')) {
      return context.colors.amber;
    }
    return context.colors.green;
  }
}

class _PesticideCard extends StatelessWidget {
  final Pesticide pesticide;
  final VoidCallback onTap;

  const _PesticideCard({required this.pesticide, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.line),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _getTypeColor(context).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Icon(
                      pesticide.typeIcon,
                      size: 22,
                      color: context.colors.green,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pesticide.brandName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pesticide.activeIngredient,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getTypeColor(context).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        pesticide.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: _getTypeColor(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pesticide.priceRange,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getTypeColor(BuildContext context) {
    switch (pesticide.category) {
      case 'kimia':
        return context.colors.green;
      case 'hayati':
        return context.colors.green;
      case 'organik':
        return context.colors.amber;
      default:
        return Colors.grey[600]!;
    }
  }
}
