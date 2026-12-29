import 'package:agrivision_ntb/models/plant.dart';
import 'package:agrivision_ntb/services/farm_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rice on half a hectare', () {
    final plan = FarmCalculator.fertilizer(Plant.getById('rice')!, 0.5);
    expect(
      [for (final n in plan.needs) (n.product, n.minimum, n.maximum)],
      [('Urea', 100, 125), ('SP-36', 50, 50), ('KCl', 50, 50)],
    );
    expect(plan.needs.first.sacks(), 3);
  });

  test('soybean keeps its nitrogen advice as text', () {
    final plan = FarmCalculator.fertilizer(Plant.getById('soybean')!, 1);
    expect(plan.needs.map((n) => n.product), ['SP-36', 'KCl']);
    expect(plan.notes, ['N: Rendah (Rhizobium)']);
  });

  test('banana is counted per tree', () {
    final banana = Plant.getById('banana')!;
    expect(FarmCalculator.isPerTree(banana), isTrue);
    expect(FarmCalculator.fertilizer(banana, 50).needs.first.maximum, 20);
  });

  test('every plant gives an amount or a note for N, P and K', () {
    for (final plant in Plant.ntbPlants) {
      final plan = FarmCalculator.fertilizer(plant, 1);
      expect(plan.needs.length + plan.notes.length, 3, reason: plant.name);
    }
  });

  test('spray solution', () {
    final plan = FarmCalculator.spray(
      hectares: 0.4,
      dosePerLitre: 2,
      litresPerHectare: 400,
      tankLitres: 16,
    );
    expect(plan.solution, 160);
    expect(plan.product, 320);
    expect(plan.productPerTank, 32);
    expect(plan.tanks, 10);
  });

  test('rejects empty fields', () {
    expect(
      () => FarmCalculator.fertilizer(Plant.getById('rice')!, 0),
      throwsArgumentError,
    );
  });

  test('rejects non-finite quantities', () {
    final rice = Plant.getById('rice')!;
    for (final amount in [double.nan, double.infinity]) {
      expect(
        () => FarmCalculator.fertilizer(rice, amount),
        throwsArgumentError,
      );
      expect(
        () => FarmCalculator.spray(
          hectares: amount,
          dosePerLitre: 1,
          litresPerHectare: 1,
          tankLitres: 1,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => FertilizerNeed(product: 'Urea', minimum: 1, maximum: 1).sacks(0),
      throwsArgumentError,
    );
  });
}
