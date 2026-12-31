// AgriVision NTB - Plant Guide Screen
// Panduan tanaman NTB

import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/app_theme.dart';
import '../../widgets/crop_icon.dart';
import '../../models/plant.dart';
import 'plant_detail_screen.dart';

class PlantGuideScreen extends StatefulWidget {
  const PlantGuideScreen({super.key});

  @override
  State<PlantGuideScreen> createState() => _PlantGuideScreenState();
}

class _PlantGuideScreenState extends State<PlantGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> get _categories => [
    'plant_guide.filter_all'.tr(),
    'plant_guide.tab_food'.tr(),
    'plant_guide.tab_horticulture'.tr(),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // FIXED: Logic now relies on index, not translated string comparison
  List<Plant> _getPlantsByIndex(int index) {
    switch (index) {
      case 0:
        return Plant.ntbPlants;
      case 1:
        return Plant.getByCategory('pangan');
      case 2:
        return Plant.getByCategory('hortikultura');
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            title: Text('plant_guide.title'.tr()),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: _categories.map((c) => Tab(text: c)).toList(),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: List.generate(_categories.length, (index) {
            final plants = _getPlantsByIndex(index);
            return _PlantGrid(plants: plants);
          }),
        ),
      ),
    );
  }
}

class _PlantGrid extends StatelessWidget {
  final List<Plant> plants;

  const _PlantGrid({required this.plants});

  @override
  Widget build(BuildContext context) {
    if (plants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: context.colors.muted),
            const SizedBox(height: 16),
            Text(
              "empty_states.no_data".tr(),
              style: TextStyle(color: context.colors.muted),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8, // Sedikit lebih tinggi untuk estetika
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: plants.length,
      itemBuilder: (context, index) {
        return _PlantCard(
          plant: plants[index],
          index: index,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PlantDetailScreen(plant: plants[index]),
            ),
          ),
        );
      },
    );
  }
}

class _PlantCard extends StatelessWidget {
  final Plant plant;
  final int index;
  final VoidCallback onTap;

  const _PlantCard({
    required this.plant,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
                // Icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _getCategoryColor(context).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: CropIcon(plant.id, size: 36)),
                ),
                const SizedBox(height: 14),

                // Name
                Text(
                  plant.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: context.colors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  plant.localName,
                  style: TextStyle(fontSize: 13, color: context.colors.muted),
                ),
                const Spacer(),

                // Duration badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(context).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: _getCategoryColor(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${plant.growthDurationDays} ${'plant_section.days'.tr()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _getCategoryColor(context),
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
    );
  }

  Color _getCategoryColor(BuildContext context) {
    switch (plant.category) {
      case 'pangan':
        return context.colors.amber;
      case 'hortikultura':
        return context.colors.green;
      default:
        return context.colors.green;
    }
  }
}
