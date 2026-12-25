import 'dart:typed_data';

import 'package:agrivision_ntb/models/scan_result.dart';
import 'package:agrivision_ntb/services/severity_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// A 100x100 green leaf on white. The first [sickColumns] columns are brown.
Uint8List leaf({int sickColumns = 0, bool soil = false}) {
  final image = img.Image(width: 200, height: 200);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  void block(int x1, int y1, int x2, int y2, img.Color color) =>
      img.fillRect(image, x1: x1, y1: y1, x2: x2, y2: y2, color: color);
  block(50, 50, 149, 149, img.ColorRgb8(60, 160, 60));
  final brown = img.ColorRgb8(150, 90, 30);
  if (sickColumns > 0) block(50, 50, 49 + sickColumns, 149, brown);
  if (soil) block(0, 170, 199, 199, brown);
  return img.encodePng(image);
}

void main() {
  test('a green leaf has no symptoms', () {
    final result = measureSeverity(leaf());
    expect(result.leafDetected, isTrue);
    expect(result.percentage, 0);
    expect(result.level, SeverityLevel.healthy);
  });

  for (final columns in [10, 30, 60]) {
    test('measures $columns% symptomatic tissue', () {
      expect(
        measureSeverity(leaf(sickColumns: columns)).percentage,
        closeTo(columns, 0.5),
      );
    });
  }

  test('soil next to the leaf does not count', () {
    expect(measureSeverity(leaf(soil: true)).percentage, 0);
  });

  test('a photo without a leaf, or a broken file, is not measured', () {
    final white = img.Image(width: 50, height: 50);
    img.fill(white, color: img.ColorRgb8(255, 255, 255));
    expect(measureSeverity(img.encodePng(white)).leafDetected, isFalse);
    expect(
      measureSeverity(Uint8List.fromList([1, 2, 3])).leafDetected,
      isFalse,
    );
  });

  test('levels use the same limits as the backend', () {
    expect(severityLevelFor(0.9), SeverityLevel.healthy);
    expect(severityLevelFor(5), SeverityLevel.low);
    expect(severityLevelFor(20), SeverityLevel.medium);
    expect(severityLevelFor(50), SeverityLevel.high);
    expect(severityLevelFor(50.1), SeverityLevel.critical);
  });
}
