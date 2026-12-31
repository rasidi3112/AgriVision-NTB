// AgriVision NTB - Pesticide Finder Screen
// Pencari obat pertanian

import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/pesticide.dart';
import 'pesticide_detail_screen.dart';
import '../../config/app_theme.dart';

class PesticideFinderScreen extends StatefulWidget {
  const PesticideFinderScreen({super.key});

  @override
  State<PesticideFinderScreen> createState() => _PesticideFinderScreenState();
}

class _PesticideFinderScreenState extends State<PesticideFinderScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedType = 'semua';
  String _selectedCategory = 'semua';
  String _searchQuery = '';

  final List<Map<String, dynamic>> _typeFilters = [
    {'id': 'semua', 'label': 'Semua'},
    {'id': 'fungisida', 'label': 'Fungisida'},
    {'id': 'insektisida', 'label': 'Insektisida'},
    {'id': 'bakterisida', 'label': 'Bakterisida'},
    {'id': 'herbisida', 'label': 'Herbisida'},
  ];

  final List<Map<String, dynamic>> _categoryFilters = [
    {'id': 'semua', 'label': 'Semua'},
    {'id': 'kimia', 'label': 'Kimia'},
    {'id': 'hayati', 'label': 'Hayati'},
    {'id': 'organik', 'label': 'Organik'},
  ];

  List<Pesticide> get _filteredPesticides {
    var pesticides = Pesticide.pesticidesNTB;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      pesticides = pesticides
          .where(
            (p) =>
                p.brandName.toLowerCase().contains(query) ||
                p.activeIngredient.toLowerCase().contains(query) ||
                p.targetDiseases.any((d) => d.toLowerCase().contains(query)),
          )
          .toList();
    }

    if (_selectedType != 'semua') {
      pesticides = pesticides.where((p) => p.type == _selectedType).toList();
    }

    if (_selectedCategory != 'semua') {
      pesticides = pesticides
          .where((p) => p.category == _selectedCategory)
          .toList();
    }

    return pesticides;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            pinned: true,
            title: Text('more_features.pesticide'.tr()),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'pesticide.search_placeholder'.tr(),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),

          // Type Filters
          SliverToBoxAdapter(
            child: Container(
              height: 48,
              margin: const EdgeInsets.only(top: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _typeFilters.length,
                itemBuilder: (context, index) {
                  final filter = _typeFilters[index];
                  final isSelected = _selectedType == filter['id'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter['label']),
                      selected: isSelected,
                      onSelected: (s) =>
                          setState(() => _selectedType = filter['id']),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? context.colors.green
                            : context.colors.muted,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? context.colors.green
                            : context.colors.line,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Category Chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: _categoryFilters.map((filter) {
                  final isSelected = _selectedCategory == filter['id'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _selectedCategory = filter['id']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryGreen
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryGreen
                                : context.colors.line,
                          ),
                        ),
                        child: Text(
                          filter['label'],
                          style: TextStyle(
                            fontSize: 13,
                            color: isSelected
                                ? Colors.white
                                : context.colors.muted,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Results
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_filteredPesticides.length} produk',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showOrganicInfo(context),
                    child: Row(
                      children: [
                        Icon(Icons.eco, size: 16, color: context.colors.green),
                        const SizedBox(width: 4),
                        Text(
                          'Pilihan organik',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pesticide List
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final pesticide = _filteredPesticides[index];
                return _PesticideCard(
                  pesticide: pesticide,
                  index: index,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PesticideDetailScreen(pesticide: pesticide),
                    ),
                  ),
                );
              }, childCount: _filteredPesticides.length),
            ),
          ),
        ],
      ),
    );
  }

  void _showOrganicInfo(BuildContext context) {
    final organics = Pesticide.getOrganicOptions();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.eco_rounded,
                        color: context.colors.green,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Pilihan Organik & Hayati',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Alternatif ramah lingkungan untuk pertanian berkelanjutan',
                    style: TextStyle(fontSize: 13, color: context.colors.muted),
                  ),
                  const SizedBox(height: 16),
                  ...organics
                      .take(4)
                      .map(
                        (p) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: context.colors.greenTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Icon(
                                p.typeIcon,
                                size: 20,
                                color: context.colors.green,
                              ),
                            ),
                          ),
                          title: Text(
                            p.brandName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            p.activeIngredient,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.muted,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: context.colors.muted,
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PesticideDetailScreen(pesticide: p),
                              ),
                            );
                          },
                        ),
                      ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PesticideCard extends StatelessWidget {
  final Pesticide pesticide;
  final int index;
  final VoidCallback onTap;

  const _PesticideCard({
    required this.pesticide,
    required this.index,
    required this.onTap,
  });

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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Icon
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _getTypeColor(context).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          pesticide.typeIcon,
                          size: 26,
                          color: context.colors.green,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pesticide.brandName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getCategoryColor(
                                    context,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  pesticide.category.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: _getCategoryColor(context),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            pesticide.activeIngredient,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Info Row
                Row(
                  children: [
                    _buildInfoChip(context, Icons.water_drop, pesticide.dosage),
                    const Spacer(),
                    Text(
                      pesticide.priceRange,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.text,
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

  Widget _buildInfoChip(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.colors.sunk,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.colors.muted),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(fontSize: 12, color: context.colors.muted),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(BuildContext context) {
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
        return Colors.grey[400]!;
    }
  }

  Color _getCategoryColor(BuildContext context) {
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
