// AgriVision NTB - Severity Analyzer
// Mengukur bagian daun yang bergejala langsung di HP, tanpa internet.
//
// Warna hijau dihitung sebagai jaringan sehat, kuning sampai cokelat sebagai
// jaringan bergejala. Hanya piksel di dalam garis luar daun yang dihitung.
// Rentang warnanya sama dengan backend/app/severity.py. Hasilnya perkiraan dari
// warna, bukan diagnosis.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../models/scan_result.dart';

class SeverityMeasurement {
  /// False when the photo has too little leaf-coloured area to measure.
  final bool leafDetected;

  /// Share of leaf tissue with symptoms, 0-100.
  final double percentage;

  const SeverityMeasurement({
    required this.leafDetected,
    required this.percentage,
  });

  static const none = SeverityMeasurement(leafDetected: false, percentage: 0);

  SeverityLevel get level => severityLevelFor(percentage);
}

SeverityLevel severityLevelFor(double percentage) {
  if (percentage < 1) return SeverityLevel.healthy;
  if (percentage <= 5) return SeverityLevel.low;
  if (percentage <= 20) return SeverityLevel.medium;
  if (percentage <= 50) return SeverityLevel.high;
  return SeverityLevel.critical;
}

class SeverityAnalyzer {
  const SeverityAnalyzer();

  /// Runs in a separate isolate so that the screen stays smooth.
  Future<SeverityMeasurement> analyze(Uint8List imageBytes) =>
      compute(measureSeverity, imageBytes);
}

const int _maxSide = 256;
const double _minLeafFraction = 0.03;

const int _background = 0;
const int _healthy = 1;
const int _symptomatic = 2;

SeverityMeasurement measureSeverity(Uint8List imageBytes) {
  img.Image? image;
  try {
    image = img.decodeImage(imageBytes);
  } on Object {
    image = null;
  }
  if (image == null) return SeverityMeasurement.none;

  if (math.max(image.width, image.height) > _maxSide) {
    image = image.width >= image.height
        ? img.copyResize(
            image,
            width: _maxSide,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            image,
            height: _maxSide,
            interpolation: img.Interpolation.average,
          );
  }

  final width = image.width;
  final height = image.height;
  final tissue = Uint8List(width * height);
  for (final pixel in image) {
    tissue[pixel.y * width + pixel.x] = _classify(
      pixel.rNormalized.toDouble(),
      pixel.gNormalized.toDouble(),
      pixel.bNormalized.toDouble(),
    );
  }

  final (healthy, symptomatic) = _countLargestLeaf(tissue, width, height);
  final leaf = healthy + symptomatic;
  if (leaf < _minLeafFraction * width * height) {
    return SeverityMeasurement.none;
  }
  return SeverityMeasurement(
    leafDetected: true,
    percentage: 100 * symptomatic / leaf,
  );
}

/// Classifies one pixel. Inputs are 0-1.
int _classify(double r, double g, double b) {
  final maxValue = math.max(r, math.max(g, b));
  final delta = maxValue - math.min(r, math.min(g, b));
  if (maxValue < 40 / 255 || delta == 0) return _background;

  final saturation = delta / maxValue;
  double hue;
  if (maxValue == r) {
    hue = 60 * (((g - b) / delta) % 6);
  } else if (maxValue == g) {
    hue = 60 * ((b - r) / delta + 2);
  } else {
    hue = 60 * ((r - g) / delta + 4);
  }

  if (hue >= 65 && hue <= 180 && saturation >= 40 / 255) return _healthy;
  if (hue >= 16 && hue < 65 && saturation >= 50 / 255) return _symptomatic;
  return _background;
}

/// Counts tissue in the connected region that has the most green pixels, or in
/// the largest region when the leaf has no green left.
(int, int) _countLargestLeaf(Uint8List tissue, int width, int height) {
  final visited = Uint8List(tissue.length);
  final stack = <int>[];
  var best = (0, 0);

  for (var start = 0; start < tissue.length; start++) {
    if (visited[start] == 1 || tissue[start] == _background) continue;
    var healthy = 0;
    var symptomatic = 0;
    visited[start] = 1;
    stack.add(start);
    while (stack.isNotEmpty) {
      final index = stack.removeLast();
      tissue[index] == _healthy ? healthy++ : symptomatic++;
      final x = index % width;
      final y = index ~/ width;
      // A step of 2 bridges veins and one-pixel gaps.
      for (var dy = -2; dy <= 2; dy++) {
        final ny = y + dy;
        if (ny < 0 || ny >= height) continue;
        for (var dx = -2; dx <= 2; dx++) {
          final nx = x + dx;
          if (nx < 0 || nx >= width) continue;
          final next = ny * width + nx;
          if (visited[next] == 0 && tissue[next] != _background) {
            visited[next] = 1;
            stack.add(next);
          }
        }
      }
    }
    final better =
        healthy > best.$1 ||
        (healthy == best.$1 && healthy + symptomatic > best.$1 + best.$2);
    if (better) best = (healthy, symptomatic);
  }
  return best;
}
