// AgriVision NTB - District Picker
// Pemilih kecamatan untuk cuaca dan prediksi.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../data/ntb_regions.dart';
import '../providers/field_provider.dart';

/// Shows the chosen district. Tap to change it.
class DistrictBar extends StatelessWidget {
  const DistrictBar({super.key});

  @override
  Widget build(BuildContext context) {
    final district = context.watch<FieldProvider>().district;
    return Material(
      color: Theme.of(context).cardColor,
      child: ListTile(
        leading: const Icon(Icons.location_on, color: AppTheme.primaryGreen),
        title: Text('Kec. ${district.name}'),
        subtitle: Text(district.regency),
        trailing: const Icon(Icons.keyboard_arrow_down),
        onTap: () => showDistrictPicker(context),
      ),
    );
  }
}

Future<void> showDistrictPicker(BuildContext context) async {
  final field = context.read<FieldProvider>();
  final chosen = await showModalBottomSheet<NtbDistrict>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.75,
      child: _DistrictList(selected: field.district),
    ),
  );
  if (chosen != null) await field.selectDistrict(chosen);
}

class _DistrictList extends StatefulWidget {
  const _DistrictList({required this.selected});

  final NtbDistrict selected;

  @override
  State<_DistrictList> createState() => _DistrictListState();
}

class _DistrictListState extends State<_DistrictList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase();
    final matches = [
      for (final district in NTBRegions.all)
        if (query.isEmpty ||
            district.name.toLowerCase().contains(query) ||
            district.regency.toLowerCase().contains(query))
          district,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'weather_dash.search_district'.tr(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final district = matches[index];
              final isSelected = district.adm4 == widget.selected.adm4;
              return ListTile(
                title: Text(district.name),
                subtitle: Text(district.regency),
                selected: isSelected,
                selectedColor: AppTheme.primaryGreen,
                trailing: isSelected ? const Icon(Icons.check_circle) : null,
                onTap: () => Navigator.pop(context, district),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Shown when BMKG cannot be reached and no recent forecast is stored.
class WeatherUnavailableView extends StatelessWidget {
  const WeatherUnavailableView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'weather_dash.unavailable'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.5),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text('common.retry'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
