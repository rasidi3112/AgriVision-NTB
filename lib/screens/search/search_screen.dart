// AgriVision NTB - Search Screen
// Mencari penyakit, tanaman, dan pestisida sekaligus. Bekerja tanpa internet.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../models/disease.dart';
import '../../models/pesticide.dart';
import '../../models/plant.dart';
import '../encyclopedia/disease_detail_screen.dart';
import '../pesticide/pesticide_detail_screen.dart';
import '../plant_guide/plant_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        title: TextField(
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'search.hint'.tr(),
            hintStyle: const TextStyle(color: Colors.white70),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
      ),
      body: _query.length < 2 ? _message('search.start'.tr()) : _results(),
    );
  }

  Widget _message(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );

  Widget _results() {
    final query = _query.toLowerCase();
    final plants = Plant.search(query);
    // A search for "mankozeb" should show the products before the diseases whose
    // long description mentions them.
    final diseases = Disease.search(query);
    final named = [
      for (final disease in diseases)
        if (_isNamed(disease, query)) disease,
    ];
    final mentioned = [
      for (final disease in diseases)
        if (!_isNamed(disease, query)) disease,
    ];
    final pesticides = [
      for (final item in Pesticide.pesticidesNTB)
        if (item.brandName.toLowerCase().contains(query) ||
            item.activeIngredient.toLowerCase().contains(query))
          item,
    ];
    if (plants.isEmpty && diseases.isEmpty && pesticides.isEmpty) {
      return _message('search.empty'.tr(namedArgs: {'query': _query}));
    }

    return ListView(
      children: [
        if (plants.isNotEmpty) _header('search.plants'.tr()),
        for (final plant in plants)
          ListTile(
            leading: Text(
              plant.iconEmoji,
              style: const TextStyle(fontSize: 24),
            ),
            title: Text(plant.name),
            subtitle: Text(plant.localName),
            onTap: () => _open(PlantDetailScreen(plant: plant)),
          ),
        if (named.isNotEmpty) _header('search.diseases'.tr()),
        for (final disease in named) _diseaseTile(disease),
        if (pesticides.isNotEmpty) _header('search.pesticides'.tr()),
        for (final pesticide in pesticides)
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: Text(pesticide.brandName),
            subtitle: Text(pesticide.activeIngredient),
            onTap: () => _open(PesticideDetailScreen(pesticide: pesticide)),
          ),
        if (mentioned.isNotEmpty) _header('search.mentioned'.tr()),
        for (final disease in mentioned) _diseaseTile(disease),
      ],
    );
  }

  static bool _isNamed(Disease disease, String query) => [
    disease.nameIndonesia,
    disease.name,
    ...disease.affectedPlants,
  ].any((text) => text.toLowerCase().contains(query));

  Widget _diseaseTile(Disease disease) => ListTile(
    leading: const Icon(Icons.coronavirus_outlined),
    title: Text(disease.nameIndonesia),
    subtitle: Text(disease.affectedPlants.join(', ')),
    onTap: () => _open(DiseaseDetailScreen(disease: disease)),
  );

  Widget _header(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppTheme.primaryGreen,
      ),
    ),
  );

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}
