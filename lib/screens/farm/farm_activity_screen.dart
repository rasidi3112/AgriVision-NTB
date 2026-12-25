// AgriVision NTB - Farm Activity Screen
// Catatan kegiatan dan biaya untuk satu lahan.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../config/app_theme.dart';
import '../../models/farm.dart';
import '../../services/local_storage_service.dart';
import '../../utils/helpers.dart';

class FarmActivityScreen extends StatefulWidget {
  const FarmActivityScreen({super.key, required this.farm});

  final Farm farm;

  @override
  State<FarmActivityScreen> createState() => _FarmActivityScreenState();
}

class _FarmActivityScreenState extends State<FarmActivityScreen> {
  final LocalStorageService _storage = LocalStorageService();
  List<FarmActivity>? _activities;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final activities = await _storage.getFarmActivities(widget.farm.id);
    if (mounted) setState(() => _activities = activities);
  }

  @override
  Widget build(BuildContext context) {
    final activities = _activities;
    final total = (activities ?? const []).fold<double>(
      0,
      (sum, activity) => sum + (activity.cost ?? 0),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.farm.name),
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: activities == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                ListTile(
                  title: Text('activity.total_cost'.tr()),
                  subtitle: widget.farm.area > 0
                      ? Text(
                          'activity.per_hectare'.tr(
                            namedArgs: {
                              'cost': formatRupiah(total / widget.farm.area),
                            },
                          ),
                        )
                      : null,
                  trailing: Text(
                    formatRupiah(total),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: activities.isEmpty
                      ? Center(child: Text('activity.empty'.tr()))
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: activities.length,
                          itemBuilder: (context, index) =>
                              _buildActivity(activities[index]),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text('activity.add'.tr()),
      ),
    );
  }

  Widget _buildActivity(FarmActivity activity) {
    final date = DateFormat(
      'd MMM yyyy',
      getSafeDateLocale(context),
    ).format(activity.date);
    return ListTile(
      leading: Text(activity.typeEmoji, style: const TextStyle(fontSize: 24)),
      title: Text(
        activity.description.isEmpty ? activity.typeText : activity.description,
      ),
      subtitle: Text('${activity.typeText} · $date'),
      trailing: activity.cost == null
          ? null
          : Text(formatRupiah(activity.cost!)),
      onLongPress: () => _confirmDelete(activity),
    );
  }

  Future<void> _confirmDelete(FarmActivity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('activity.delete_question'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _storage.deleteFarmActivity(activity.id);
    await _load();
  }

  Future<void> _add() async {
    final activity = await showModalBottomSheet<FarmActivity>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ActivityForm(farmId: widget.farm.id),
    );
    if (activity == null) return;
    await _storage.saveFarmActivity(activity);
    await _load();
  }
}

class _ActivityForm extends StatefulWidget {
  const _ActivityForm({required this.farmId});

  final String farmId;

  @override
  State<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends State<_ActivityForm> {
  final _description = TextEditingController();
  final _cost = TextEditingController();
  ActivityType _type = ActivityType.fertilizing;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _description.dispose();
    _cost.dispose();
    super.dispose();
  }

  FarmActivity _build() => FarmActivity(
    id: const Uuid().v4(),
    farmId: widget.farmId,
    date: _date,
    type: _type,
    description: _description.text.trim(),
    cost: double.tryParse(_cost.text),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<ActivityType>(
              value: _type,
              decoration: InputDecoration(labelText: 'activity.type'.tr()),
              items: [
                for (final type in ActivityType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text('${type.emoji} ${type.label}'),
                  ),
              ],
              onChanged: (type) => setState(() => _type = type!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              decoration: InputDecoration(labelText: 'activity.note'.tr()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cost,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'activity.cost'.tr(),
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text(
                DateFormat(
                  'd MMMM yyyy',
                  getSafeDateLocale(context),
                ).format(_date),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context, _build()),
              child: Text('common.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
