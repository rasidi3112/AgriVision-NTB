import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Line drawing of one of the ten crops in the app, found by plant id or by the
/// Indonesian name. Unknown crops get a leaf.
class CropIcon extends StatelessWidget {
  final String plant;
  final double size;
  final Color? color;

  const CropIcon(this.plant, {super.key, this.size = 40, this.color});

  static const _names = {
    'padi': 'rice',
    'jagung': 'corn',
    'cabai': 'chili',
    'bawang merah': 'onion',
    'tomat': 'tomato',
    'semangka': 'watermelon',
    'kedelai': 'soybean',
    'kacang tanah': 'peanut',
    'kacang hijau': 'mungbean',
    'pisang': 'banana',
  };

  // Grain is yellow by default
  static const _fills = {
    'chili': Color(0xFFD9523F),
    'tomato': Color(0xFFD9523F),
    'watermelon': Color(0xFFE0685A),
    'onion': Color(0xFFC0708E),
    'soybean': Color(0xFFA9C46C),
    'mungbean': Color(0xFFA9C46C),
    'peanut': Color(0xFFD9AE74),
  };

  @override
  Widget build(BuildContext context) {
    final key = plant.toLowerCase();
    return CustomPaint(
      size: Size.square(size),
      painter: _CropPainter(
        _names[key] ?? key,
        color ?? context.colors.green,
        _fills[_names[key] ?? key] ?? AppTheme.riceYellow,
      ),
    );
  }
}

/// Draws on a 48 x 48 grid: outline in [color], the edible part in [fill].
class _CropPainter extends CustomPainter {
  final String crop;
  final Color color;
  final Color fill;

  const _CropPainter(this.crop, this.color, this.fill);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 48);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final body = Paint()..color = fill;

    void shape(Path path) => canvas
      ..drawPath(path, body)
      ..drawPath(path, line);
    void stroke(Path path) => canvas.drawPath(path, line);
    void oval(double x, double y, double w, double h, [double angle = 0]) {
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(angle);
      final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
      canvas
        ..drawOval(rect, body)
        ..drawOval(rect, line)
        ..restore();
    }

    // A leaf from (x, y) to (x2, y2) that bulges by [bend] on both sides.
    Path leaf(double x, double y, double x2, double y2, double bend) {
      final mx = (x + x2) / 2;
      final my = (y + y2) / 2;
      final dx = (y2 - y) * bend;
      final dy = (x - x2) * bend;
      return Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(mx + dx, my + dy, x2, y2)
        ..quadraticBezierTo(mx - dx, my - dy, x, y);
    }

    switch (crop) {
      case 'rice':
        stroke(
          Path()
            ..moveTo(15, 45)
            ..cubicTo(16, 28, 20, 12, 36, 9),
        );
        for (final (x, y, a) in [
          (37.0, 13.0, 0.5),
          (31.0, 15.5, 0.35),
          (30.0, 7.0, 1.1),
          (25.5, 20.0, 0.2),
          (23.0, 11.0, 0.8),
          (21.5, 26.0, 0.1),
        ]) {
          oval(x, y, 4.6, 8.4, a);
        }
        stroke(leaf(15.5, 40, 4, 22, 0.14));
      case 'corn':
        shape(
          Path()
            ..moveTo(24, 4)
            ..cubicTo(33, 9, 33, 30, 24, 38)
            ..cubicTo(15, 30, 15, 9, 24, 4),
        );
        for (final y in [13.0, 20.0, 27.0]) {
          stroke(
            Path()
              ..moveTo(18.5, y)
              ..lineTo(29.5, y),
          );
        }
        stroke(
          Path()
            ..moveTo(24, 5)
            ..lineTo(24, 36),
        );
        stroke(
          Path()
            ..moveTo(24, 45)
            ..cubicTo(10, 42, 8, 30, 10, 19)
            ..cubicTo(16, 26, 20, 32, 24, 45)
            ..cubicTo(28, 32, 32, 26, 38, 19)
            ..cubicTo(40, 30, 38, 42, 24, 45),
        );
      case 'chili':
        shape(
          Path()
            ..moveTo(28, 14)
            ..cubicTo(38, 14, 39, 24, 33, 32)
            ..cubicTo(27, 40, 16, 43, 7, 42)
            ..cubicTo(17, 38, 21, 32, 22, 24)
            ..cubicTo(22.5, 18, 24, 14, 28, 14),
        );
        stroke(
          Path()
            ..moveTo(22, 17)
            ..quadraticBezierTo(29, 9, 37, 17)
            ..moveTo(30, 12)
            ..quadraticBezierTo(30, 7, 36, 4),
        );
      case 'onion':
        shape(
          Path()
            ..moveTo(24, 14)
            ..cubicTo(25, 20, 39, 20, 39, 31)
            ..cubicTo(39, 38, 32, 42, 24, 42)
            ..cubicTo(16, 42, 9, 38, 9, 31)
            ..cubicTo(9, 20, 23, 20, 24, 14),
        );
        stroke(
          Path()
            ..moveTo(24, 20)
            ..cubicTo(17, 26, 17, 35, 22, 42)
            ..moveTo(24, 20)
            ..cubicTo(31, 26, 31, 35, 26, 42)
            ..moveTo(24, 14)
            ..quadraticBezierTo(23, 8, 18, 4)
            ..moveTo(24, 14)
            ..quadraticBezierTo(25, 8, 30, 4),
        );
      case 'tomato':
        oval(24, 28, 34, 29);
        stroke(
          Path()
            ..moveTo(24, 16)
            ..lineTo(24, 7)
            ..moveTo(24, 15)
            ..lineTo(14, 13)
            ..moveTo(24, 15)
            ..lineTo(34, 13)
            ..moveTo(24, 15)
            ..lineTo(18, 22)
            ..moveTo(24, 15)
            ..lineTo(30, 22),
        );
      case 'watermelon':
        shape(
          Path()
            ..moveTo(5, 17)
            ..lineTo(43, 17)
            ..cubicTo(43, 32, 34, 40, 24, 40)
            ..cubicTo(14, 40, 5, 32, 5, 17),
        );
        stroke(
          Path()
            ..moveTo(10.5, 17)
            ..cubicTo(11, 28, 17, 34, 24, 34)
            ..cubicTo(31, 34, 37, 28, 37.5, 17),
        );
        for (final (x, y) in [(18.0, 22.0), (24.0, 27.0), (30.0, 22.0)]) {
          stroke(
            Path()
              ..moveTo(x, y)
              ..lineTo(x, y + 2.5),
          );
        }
      case 'soybean':
      case 'mungbean':
        final slim = crop == 'mungbean';
        shape(leaf(7, 40, 41, 9, slim ? 0.2 : 0.36));
        final r = slim ? 5.0 : 7.6;
        for (final (x, y) in [(15.5, 32.5), (24.0, 24.5), (32.5, 16.5)]) {
          canvas.drawCircle(Offset(x, y), r, line);
        }
        stroke(
          Path()
            ..moveTo(41, 9)
            ..quadraticBezierTo(44, 7, 44, 3),
        );
      case 'peanut':
        shape(
          Path()
            ..moveTo(17, 23)
            ..cubicTo(9, 19, 13, 5, 23, 6)
            ..cubicTo(32, 7, 33, 17, 30, 22)
            ..cubicTo(39, 26, 38, 42, 26, 42)
            ..cubicTo(14, 42, 11, 30, 17, 23),
        );
        for (final (x, y) in [
          (20.0, 13.0),
          (26.0, 15.0),
          (21.0, 31.0),
          (28.0, 29.0),
          (25.0, 36.0),
        ]) {
          stroke(
            Path()
              ..moveTo(x, y)
              ..lineTo(x + 1, y + 2.4),
          );
        }
      case 'banana':
        shape(
          Path()
            ..moveTo(33, 7)
            ..cubicTo(36, 24, 26, 37, 8, 38)
            ..cubicTo(6, 41, 8, 43, 11, 43)
            ..cubicTo(33, 44, 46, 27, 38, 7)
            ..close(),
        );
        stroke(
          Path()
            ..moveTo(36, 12)
            ..cubicTo(39, 27, 28, 39, 12, 41)
            ..moveTo(35.5, 7)
            ..lineTo(35, 3),
        );
      default:
        shape(leaf(9, 40, 40, 8, 0.42));
        stroke(
          Path()
            ..moveTo(6, 43)
            ..lineTo(30, 18),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.crop != crop || old.color != color || old.fill != fill;
}
