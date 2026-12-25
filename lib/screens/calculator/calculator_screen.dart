// AgriVision NTB - Calculator Screen
// Kalkulator pupuk dan larutan semprot.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_theme.dart';
import '../../models/plant.dart';
import '../../services/farm_calculator.dart';

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('calculator.title'.tr()),
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'calculator.fertilizer'.tr()),
              Tab(text: 'calculator.spray'.tr()),
            ],
          ),
        ),
        body: const TabBarView(children: [_FertilizerTab(), _SprayTab()]),
      ),
    );
  }
}

/// Accepts "0,5" as well as "0.5". Returns null for anything that is not a
/// number above zero.
double? _parse(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value > 0 && value.isFinite ? value : null;
}

String _format(double value) {
  final digits = value >= 100 || value == value.roundToDouble() ? 0 : 1;
  return value.toStringAsFixed(digits).replaceAll('.', ',');
}

class _FertilizerTab extends StatefulWidget {
  const _FertilizerTab();

  @override
  State<_FertilizerTab> createState() => _FertilizerTabState();
}

class _FertilizerTabState extends State<_FertilizerTab> {
  final _amount = TextEditingController(text: '1');
  Plant _plant = Plant.ntbPlants.first;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final perTree = FarmCalculator.isPerTree(_plant);
    final amount = _parse(_amount.text);
    final plan = amount == null
        ? null
        : FarmCalculator.fertilizer(_plant, amount);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DropdownButtonFormField<Plant>(
          value: _plant,
          decoration: InputDecoration(labelText: 'calculator.plant'.tr()),
          items: [
            for (final plant in Plant.ntbPlants)
              DropdownMenuItem(
                value: plant,
                child: Text('${plant.iconEmoji} ${plant.name}'),
              ),
          ],
          onChanged: (plant) => setState(() => _plant = plant!),
        ),
        const SizedBox(height: 16),
        _NumberField(
          controller: _amount,
          label: perTree
              ? 'calculator.trees'.tr()
              : 'calculator.area_hectares'.tr(),
          helper: perTree ? null : 'calculator.area_hint'.tr(),
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 24),
        if (plan == null)
          Text('calculator.enter_number'.tr())
        else ...[
          for (final need in plan.needs)
            _ResultRow(
              label: need.product,
              value: need.minimum == need.maximum
                  ? '${_format(need.maximum)} kg'
                  : '${_format(need.minimum)}-${_format(need.maximum)} kg',
              detail: 'calculator.sacks'.tr(
                namedArgs: {'count': '${need.sacks()}'},
              ),
            ),
          for (final note in plan.notes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(note),
            ),
          const SizedBox(height: 16),
          Text(
            perTree
                ? 'calculator.fertilizer_note_tree'.tr()
                : 'calculator.fertilizer_note'.tr(),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _SprayTab extends StatefulWidget {
  const _SprayTab();

  @override
  State<_SprayTab> createState() => _SprayTabState();
}

class _SprayTabState extends State<_SprayTab> {
  final _area = TextEditingController(text: '0,5');
  final _dose = TextEditingController(text: '2');
  final _volume = TextEditingController(text: '400');
  final _tank = TextEditingController(text: '16');
  String _unit = 'g';

  @override
  void dispose() {
    for (final controller in [_area, _dose, _volume, _tank]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final values = [
      for (final controller in [_area, _dose, _volume, _tank])
        _parse(controller.text),
    ];
    final plan = values.contains(null)
        ? null
        : FarmCalculator.spray(
            hectares: values[0]!,
            dosePerLitre: values[1]!,
            litresPerHectare: values[2]!,
            tankLitres: values[3]!,
          );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _NumberField(
          controller: _area,
          label: 'calculator.area_hectares'.tr(),
          helper: 'calculator.area_hint'.tr(),
          onChanged: _refresh,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _NumberField(
                controller: _dose,
                label: 'calculator.dose'.tr(namedArgs: {'unit': _unit}),
                helper: 'calculator.dose_hint'.tr(),
                onChanged: _refresh,
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'g', label: Text('g')),
                ButtonSegment(value: 'ml', label: Text('ml')),
              ],
              selected: {_unit},
              onSelectionChanged: (unit) => setState(() => _unit = unit.first),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _NumberField(
          controller: _volume,
          label: 'calculator.volume'.tr(),
          onChanged: _refresh,
        ),
        const SizedBox(height: 16),
        _NumberField(
          controller: _tank,
          label: 'calculator.tank'.tr(),
          onChanged: _refresh,
        ),
        const SizedBox(height: 24),
        if (plan == null)
          Text('calculator.enter_number'.tr())
        else ...[
          _ResultRow(
            label: 'calculator.product_per_tank'.tr(),
            value: '${_format(plan.productPerTank)} $_unit',
          ),
          _ResultRow(
            label: 'calculator.tanks'.tr(),
            value: '${plan.tanks}',
            detail: '${_format(plan.solution)} liter',
          ),
          _ResultRow(
            label: 'calculator.product_total'.tr(),
            value: '${_format(plan.product)} $_unit',
          ),
          const SizedBox(height: 16),
          Text(
            'calculator.spray_note'.tr(),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value, this.detail});

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(label),
        subtitle: detail == null ? null : Text(detail!),
        trailing: Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
          ),
        ),
      ),
    );
  }
}
