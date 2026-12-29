// AgriVision NTB - Farm Calculator
// Hitungan pupuk dan larutan semprot.

import '../models/plant.dart';

/// How much of one fertilizer a field needs.
class FertilizerNeed {
  final String product;

  /// In kilograms. [minimum] equals [maximum] when the guide gives one number.
  final double minimum;
  final double maximum;

  const FertilizerNeed({
    required this.product,
    required this.minimum,
    required this.maximum,
  });

  /// Whole sacks of [sackKg] kilograms that cover the maximum.
  int sacks([double sackKg = 50]) {
    if (!sackKg.isFinite || sackKg <= 0) {
      throw ArgumentError.value(sackKg, 'sackKg');
    }
    return (maximum / sackKg).ceil();
  }
}

class FertilizerPlan {
  final List<FertilizerNeed> needs;

  /// Advice in the plant guide that has no amount, such as "Rendah".
  final List<String> notes;

  const FertilizerPlan({required this.needs, required this.notes});
}

class SprayPlan {
  /// Total solution in litres.
  final double solution;

  /// Total product, in the unit of the dose (g or ml).
  final double product;

  /// Product for one full tank.
  final double productPerTank;
  final int tanks;

  const SprayPlan({
    required this.solution,
    required this.product,
    required this.productPerTank,
    required this.tanks,
  });
}

class FarmCalculator {
  const FarmCalculator._();

  static final RegExp _perHectare = RegExp(
    r'^(.+?)\s+(\d+(?:\.\d+)?)(?:\s*-\s*(\d+(?:\.\d+)?))?\s*kg/ha$',
  );
  static final RegExp _perTree = RegExp(
    r'^(.+?)\s+(\d+(?:\.\d+)?)\s*g/pohon/tahun$',
  );

  /// True when the guide gives the fertilizer of [plant] per tree.
  static bool isPerTree(Plant plant) =>
      _perTree.hasMatch(plant.nutrientRequirement.nitrogen);

  /// Fertilizer for [amount] hectares, or for [amount] trees when the guide
  /// counts per tree (one year).
  static FertilizerPlan fertilizer(Plant plant, double amount) {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    final guide = plant.nutrientRequirement;
    final needs = <FertilizerNeed>[];
    final notes = <String>[];

    for (final (nutrient, text) in [
      ('N', guide.nitrogen),
      ('P', guide.phosphorus),
      ('K', guide.potassium),
    ]) {
      final perHectare = _perHectare.firstMatch(text);
      final perTree = _perTree.firstMatch(text);
      if (perHectare != null) {
        final low = double.parse(perHectare.group(2)!);
        final high = double.parse(perHectare.group(3) ?? perHectare.group(2)!);
        needs.add(
          FertilizerNeed(
            product: perHectare.group(1)!,
            minimum: low * amount,
            maximum: high * amount,
          ),
        );
      } else if (perTree != null) {
        final kilograms = double.parse(perTree.group(2)!) * amount / 1000;
        needs.add(
          FertilizerNeed(
            product: perTree.group(1)!,
            minimum: kilograms,
            maximum: kilograms,
          ),
        );
      } else if (text.isNotEmpty) {
        notes.add('$nutrient: $text');
      }
    }
    return FertilizerPlan(needs: needs, notes: notes);
  }

  /// Spray solution for a field. [dosePerLitre] is the label dose in g or ml per
  /// litre of water.
  static SprayPlan spray({
    required double hectares,
    required double dosePerLitre,
    required double litresPerHectare,
    required double tankLitres,
  }) {
    for (final value in [
      hectares,
      dosePerLitre,
      litresPerHectare,
      tankLitres,
    ]) {
      if (!value.isFinite || value <= 0) {
        throw ArgumentError('All values must be finite and above zero');
      }
    }
    final solution = hectares * litresPerHectare;
    // Guards against 16.000000000000004 becoming one tank too many.
    final tanks = (solution / tankLitres - 1e-9).ceil();
    return SprayPlan(
      solution: solution,
      product: solution * dosePerLitre,
      productPerTank: tankLitres * dosePerLitre,
      tanks: tanks,
    );
  }
}
