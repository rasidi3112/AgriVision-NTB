// AgriVision NTB - History Screen
// Layar riwayat scan

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:io';
import '../../config/app_theme.dart';
import '../../widgets/crop_icon.dart';
import '../../models/scan_result.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/helpers.dart';
import '../../utils/scan_text.dart';
import '../scan/scan_result_screen.dart';
import '../scan/scan_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedFilter = 'all';
  String _sortBy = 'date';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          var scanResults = provider.scanResults.toList();

          // Apply filter
          if (_selectedFilter == 'disease') {
            scanResults = scanResults.where((r) => r.isDiseased).toList();
          } else if (_selectedFilter == 'healthy') {
            scanResults = scanResults.where((r) => r.isHealthy).toList();
          } else if (_selectedFilter == 'unsynced') {
            scanResults = scanResults
                .where((r) => r.isPending || r.isUncertain)
                .toList();
          }

          // Sort
          if (_sortBy == 'severity') {
            scanResults.sort(
              (a, b) => b.severityPercentage.compareTo(a.severityPercentage),
            );
          } else if (_sortBy == 'plant') {
            scanResults.sort((a, b) => a.plantType.compareTo(b.plantType));
          }

          return CustomScrollView(
            slivers: [
              // App bar
              SliverAppBar(
                pinned: true,
                title: Text('history.title'.tr()),
                actions: [
                  if (provider.scanResults.any((r) => r.isPending))
                    IconButton(
                      onPressed: () async {
                        final result = await provider.syncPendingData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(syncMessage(result)),
                              backgroundColor: result.success
                                  ? AppTheme.successGreen
                                  : AppTheme.warningOrange,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.cloud_sync),
                    ),
                ],
              ),

              // Filter & Sort
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Filter chips
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _buildFilterChip('all', 'history.filter_all'.tr()),
                            _buildFilterChip(
                              'disease',
                              'history.filter_diseased'.tr(),
                            ),
                            _buildFilterChip(
                              'healthy',
                              'history.filter_healthy'.tr(),
                            ),
                            _buildFilterChip(
                              'unsynced',
                              'history.unsynced'.tr(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Sort dropdown
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${scanResults.length} ${'history.results_found'.tr()}',
                            style: TextStyle(
                              color: context.colors.muted,
                              fontSize: 14,
                            ),
                          ),
                          DropdownButton<String>(
                            value: _sortBy,
                            underline: const SizedBox(),
                            icon: const Icon(Icons.sort),
                            items: [
                              DropdownMenuItem(
                                value: 'date',
                                child: Text('history.sort_latest'.tr()),
                              ),
                              DropdownMenuItem(
                                value: 'severity',
                                child: Text('history.sort_severity'.tr()),
                              ),
                              DropdownMenuItem(
                                value: 'plant',
                                child: Text('history.sort_plant'.tr()),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _sortBy = value!;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Results list
              if (scanResults.isEmpty)
                SliverFillRemaining(
                  child: EmptyStateWidget(
                    icon: Icons.history,
                    title: 'history.no_history'.tr(),
                    subtitle: 'history.scan_history_empty'.tr(),
                    buttonText: 'scan.scan_now'.tr(),
                    onButtonPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ScanScreen()),
                      );
                    },
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final result = scanResults[index];
                    return _buildHistoryCard(result, provider, index);
                  }, childCount: scanResults.length),
                ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: ValueKey('chip_$value'),
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
        backgroundColor: context.colors.surface,
        selectedColor: context.colors.greenTint,
        checkmarkColor: context.colors.green,
        labelStyle: TextStyle(
          color: isSelected ? context.colors.green : context.colors.muted,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
        side: BorderSide(
          color: isSelected ? context.colors.green : context.colors.line,
        ),
      ),
    );
  }

  Widget _buildHistoryCard(ScanResult result, AppProvider provider, int index) {
    final hasDisease = result.isDiseased;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: AppCard(
        margin: EdgeInsets.zero,
        onTap: () {
          provider.setCurrentScanResult(result);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ScanResultScreen(scanResult: result),
            ),
          );
        },
        child: Row(
          children: [
            // Image thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 70,
                height: 70,
                child: File(result.imagePath).existsSync()
                    ? Image.file(File(result.imagePath), fit: BoxFit.cover)
                    : ColoredBox(
                        color: context.colors.sunk,
                        child: Center(
                          child: CropIcon(result.plantType, size: 44),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          scanTitle(result),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (result.isPending)
                        Icon(
                          Icons.cloud_off,
                          size: 16,
                          color: context.colors.amber,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        result.plantType,
                        style: TextStyle(
                          color: context.colors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: context.colors.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat(
                          'd MMM',
                          getSafeDateLocale(context),
                        ).format(result.scanDate),
                        style: TextStyle(
                          color: context.colors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  if (result.locationName != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: context.colors.muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            result.locationName!,
                            style: TextStyle(
                              color: context.colors.muted,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Severity indicator
            Column(
              children: [
                Text(
                  result.hasSeverity
                      ? '${result.severityPercentage.toStringAsFixed(0)}%'
                      : '0%',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge(
                  text: scanStatusText(result),
                  color: hasDisease
                      ? _getSeverityColor(result.severityLevel)
                      : result.isHealthy
                      ? AppTheme.successGreen
                      : AppTheme.warningOrange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getSeverityColor(dynamic severityLevel) {
    switch (severityLevel.index) {
      case 0:
        return context.colors.green;
      case 1:
        return AppTheme.severityLow;
      case 2:
        return AppTheme.severityMedium;
      case 3:
        return AppTheme.severityHigh;
      case 4:
        return AppTheme.severityCritical;
      default:
        return context.colors.green;
    }
  }
}
