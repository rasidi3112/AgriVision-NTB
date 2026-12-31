// AgriVision NTB - Pesticide Detail Screen
// Detail pestisida/obat pertanian

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/pesticide.dart';
import '../../models/disease.dart';
import '../../models/agro_shop.dart';
import '../../services/content_service.dart';
import '../../config/app_theme.dart';

class PesticideDetailScreen extends StatefulWidget {
  final Pesticide pesticide;

  const PesticideDetailScreen({super.key, required this.pesticide});

  @override
  State<PesticideDetailScreen> createState() => _PesticideDetailScreenState();
}

class _PesticideDetailScreenState extends State<PesticideDetailScreen> {
  final ContentService _contentService = ContentService();
  String? _localizedDescription;
  String? _localizedApplicationMethod;
  String? _localizedDosage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Don't call _loadLocalizedContent here - context is not ready yet
  }

  Future<void> _loadLocalizedContent() async {
    final langCode = context.locale.languageCode;

    // Untuk bahasa Indonesia, gunakan data default
    if (langCode == 'id') {
      setState(() {
        _localizedDescription = widget.pesticide.description;
        _localizedApplicationMethod = widget.pesticide.applicationMethod;
        _localizedDosage = widget.pesticide.dosage;
        _isLoading = false;
      });
      return;
    }

    // Untuk bahasa lain, ambil dari content service
    final content = await _contentService.getPesticideContent(
      widget.pesticide.id,
      langCode,
    );

    if (mounted) {
      setState(() {
        _localizedDescription =
            content?['description'] ?? widget.pesticide.description;
        _localizedApplicationMethod =
            content?['application_method'] ??
            widget.pesticide.applicationMethod;
        _localizedDosage = content?['dosage'] ?? widget.pesticide.dosage;
        _isLoading = false;
      });
    }
  }

  bool _didLoadContent = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoadContent) {
      _didLoadContent = true;
      _loadLocalizedContent();
    }
  }

  Pesticide get pesticide => widget.pesticide;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: CustomScrollView(
        slivers: [
          // Header - Simplified to prevent overflow
          SliverAppBar(
            pinned: true,
            title: Text('more_features.pesticide'.tr()),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Row(
                children: [
                  Icon(
                    pesticide.typeIcon,
                    size: 40,
                    color: context.colors.green,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pesticide.brandName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${toBeginningOfSentenceCase(pesticide.type)}, '
                          '${pesticide.category}',
                          style: TextStyle(
                            fontSize: 15,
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

          // Price Card
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.colors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Perkiraan Harga',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pesticide.priceRange,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _getTypeColor(),
                          ),
                        ),
                        Text(
                          'per ${pesticide.packaging}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showNearbyShops(context),
                    icon: const Icon(Icons.store, size: 18),
                    label: Text('common.find_store'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // Description
                  _buildCard(
                    title: 'pesticide_section.description'.tr(),
                    icon: Icons.info_outline,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Text(
                            _localizedDescription ?? pesticide.description,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.muted,
                              height: 1.6,
                            ),
                          ),
                  ),

                  const SizedBox(height: 16),

                  // Usage Info
                  _buildCard(
                    title: 'pesticide_section.usage_instructions'.tr(),
                    icon: Icons.science,
                    child: Column(
                      children: [
                        _buildUsageRow(
                          'Dosis',
                          _localizedDosage ?? pesticide.dosage,
                        ),
                        _buildUsageRow(
                          'Cara Aplikasi',
                          _localizedApplicationMethod ??
                              pesticide.applicationMethod,
                        ),
                        _buildUsageRow('Frekuensi', pesticide.frequency),
                        _buildUsageRow(
                          'Sebelum Panen',
                          '${pesticide.harvestInterval} hari',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Target Diseases
                  if (pesticide.targetDiseases.isNotEmpty)
                    _buildCard(
                      title: 'pesticide_section.for_diseases'.tr(),
                      icon: Icons.bug_report,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: pesticide.targetDiseases.take(6).map((
                          diseaseId,
                        ) {
                          final disease = Disease.getById(diseaseId);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.redTint,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.colors.line),
                            ),
                            child: Text(
                              disease?.nameIndonesia ??
                                  diseaseId.replaceAll('_', ' '),
                              style: TextStyle(
                                fontSize: 12,
                                color: context.colors.red,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  if (pesticide.targetDiseases.isNotEmpty)
                    const SizedBox(height: 16),

                  // Target Pests
                  if (pesticide.targetPests.isNotEmpty)
                    _buildCard(
                      title: 'pesticide_section.for_pests'.tr(),
                      icon: Icons.pest_control,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: pesticide.targetPests.map((pest) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.amberTint,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.colors.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.coronavirus_outlined,
                                  size: 14,
                                  color: context.colors.green,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  pest,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.amber,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  if (pesticide.targetPests.isNotEmpty)
                    const SizedBox(height: 16),

                  // Warnings
                  if (pesticide.warnings.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.colors.redTint,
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
                                color: context.colors.red,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'pesticide_section.warnings'.tr(),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: context.colors.red,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...pesticide.warnings.map(
                            (w) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: AppTheme.dangerRed,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      w,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.red,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Organic Alternative
                  if (pesticide.organicAlternative != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.colors.greenTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.colors.line),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.eco_outlined,
                            size: 28,
                            color: context.colors.green,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Alternatif Organik',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: context.colors.green,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pertimbangkan ${pesticide.organicAlternative} sebagai pilihan ramah lingkungan',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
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
              Icon(icon, color: _getTypeColor(), size: 20),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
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

  Widget _buildUsageRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: context.colors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  void _showNearbyShops(BuildContext context) {
    final shops = AgroShop.ntbShops;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 26,
                    color: context.colors.green,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Toko Pertanian',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'shop.sample_notice'.tr(),
                style: TextStyle(color: context.colors.amber, fontSize: 13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => launchUrl(
                    Uri.https('www.google.com', '/maps/search/', {
                      'api': '1',
                      'query': 'toko pertanian',
                    }),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.map),
                  label: Text('shop.find_on_maps'.tr()),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: shops.length,
                itemBuilder: (context, index) {
                  final shop = shops[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.colors.sunk,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                shop.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (shop.isVerified)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.greenTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified,
                                      size: 12,
                                      color: context.colors.green,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Terverifikasi',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: context.colors.green,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          shop.fullAddress,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              shop.ratingText,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const Spacer(),
                            Text(
                              shop.openHours,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor() {
    switch (pesticide.type) {
      case 'fungisida':
        return context.colors.green;
      case 'insektisida':
        return context.colors.red;
      case 'bakterisida':
        return context.colors.green;
      case 'herbisida':
        return context.colors.green;
      case 'akarisida':
        return context.colors.amber;
      default:
        return context.colors.green;
    }
  }
}
