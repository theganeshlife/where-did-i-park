import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// Flat side-profile silhouettes, drawn in a 100 x 50 box, facing right.
/// Body takes the vehicle's colour; glass, tyres and rims stay neutral.
class VehiclePainter extends CustomPainter {
  VehiclePainter(this.type, this.color, {this.shadow = true});

  final VehicleType type;
  final Color color;
  final bool shadow;

  late Canvas _c;
  late Paint _body, _bodyRound, _outline, _glass, _tyre, _rim, _dark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 100, size.height / 50);
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, (size.height - 50 * s) / 2);
    canvas.scale(s);
    _c = canvas;

    final lum = color.computeLuminance();
    _body = Paint()..color = color;
    _bodyRound = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    _outline = Paint()
      ..color = Palette.ink.withValues(alpha: lum > 0.55 ? 0.28 : 0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;
    _glass = Paint()..color = lum < 0.06 ? const Color(0xFF5A626B) : const Color(0xFF2B3138).withValues(alpha: 0.88);
    _tyre = Paint()..color = const Color(0xFF1E1F21);
    _rim = Paint()..color = const Color(0xFFC9CCD0);
    _dark = Paint()
      ..color = const Color(0xFF2B2E32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    if (shadow) {
      canvas.drawOval(
        const Rect.fromLTWH(6, 41, 88, 6),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }

    switch (type) {
      case VehicleType.sedan:
        _shape([4, 35, 4, 28, 9, 24.5, 27, 22, 38, 13, 63, 12, 77, 21.5, 92, 23.5, 96, 27, 96, 35]);
        _window([32, 22, 40, 15, 50, 14.5, 50, 22]);
        _window([53, 14.5, 62, 14.5, 72, 22, 53, 22]);
        _wheel(25, 36, 7.5);
        _wheel(76, 36, 7.5);
      case VehicleType.hatchback:
        _shape([6, 35, 6, 28, 10, 24.5, 26, 22, 37, 13, 66, 12, 84, 15, 91, 24, 92, 35]);
        _window([31, 22, 39, 15, 50, 14.5, 50, 22]);
        _window([53, 14.5, 65, 14.5, 80, 16.5, 84, 22, 53, 22]);
        _wheel(24, 36, 7.5);
        _wheel(76, 36, 7.5);
      case VehicleType.suv:
        _shape([4, 35, 4, 25, 8, 21, 24, 19.5, 34, 8.5, 84, 8.5, 93, 18, 96, 23, 96, 35]);
        _window([33, 19, 41, 11, 57, 11, 57, 19]);
        _window([60, 11, 81, 11, 88, 19, 60, 19]);
        _wheel(24, 36, 8.5);
        _wheel(78, 36, 8.5);
      case VehicleType.pickup:
        _shape([4, 35, 4, 25, 8, 21.5, 22, 20, 32, 9, 52, 9, 54, 20, 96, 20, 96, 35]);
        _window([32, 19, 39, 11.5, 50, 11.5, 51, 19]);
        _c.drawLine(const Offset(57, 21.5), const Offset(94, 21.5),
            Paint()..color = Colors.black.withValues(alpha: 0.15)..strokeWidth = 1);
        _wheel(22, 36, 8);
        _wheel(78, 36, 8);
      case VehicleType.van:
        _shape([4, 35, 4, 24, 9, 12, 16, 7, 92, 7, 96, 10, 96, 35]);
        _window([9, 21, 14, 11, 24, 10, 24, 21]);
        _window([28, 10, 48, 10, 48, 19, 28, 19]);
        _window([52, 10, 72, 10, 72, 19, 52, 19]);
        _wheel(20, 36, 7.5);
        _wheel(80, 36, 7.5);
      case VehicleType.truck:
        _c.drawRRect(RRect.fromLTRBR(4, 31, 96, 35, const Radius.circular(1.5)), Paint()..color = const Color(0xFF2B2E32));
        _shape([4, 4, 64, 4, 64, 32, 4, 32]);
        _shape([67, 33, 67, 12, 84, 12, 93, 21, 96, 24, 96, 33]);
        _window([71, 15, 83, 15, 90, 22, 71, 22]);
        _wheel(18, 36, 7);
        _wheel(34, 36, 7);
        _wheel(82, 36, 7);
      case VehicleType.motorbike:
        _ring(20, 35, 10);
        _ring(80, 35, 10);
        _c.drawLine(const Offset(20, 35), const Offset(44, 30), _dark);
        _c.drawLine(const Offset(80, 35), const Offset(71, 15), _dark);
        _c.drawLine(const Offset(68, 14), const Offset(76, 11), _dark);
        _c.drawRRect(RRect.fromLTRBR(43, 25, 59, 33, const Radius.circular(2)), Paint()..color = const Color(0xFF2B2E32));
        _shape([30, 24, 42, 18, 60, 16, 70, 19, 66, 26, 50, 28, 40, 27]);
        _poly([26, 21, 44, 18.5, 46, 21.5, 30, 24], Paint()..color = const Color(0xFF2B2E32));
      case VehicleType.scooter:
        _ring(20, 37, 8.5);
        _ring(80, 37, 8.5);
        _c.drawLine(const Offset(77, 18), const Offset(80, 37), _dark);
        _c.drawLine(const Offset(71, 11), const Offset(82, 9), _dark);
        _shape([8, 32, 10, 22, 24, 18, 40, 20, 46, 30, 68, 30, 72, 14, 76, 11, 80, 13, 78, 32, 70, 34, 12, 34]);
        _poly([14, 18, 34, 16, 38, 19.5, 16, 21], Paint()..color = const Color(0xFF2B2E32));
    }
    canvas.restore();
  }

  Path _path(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    return path..close();
  }

  void _shape(List<double> p) {
    final path = _path(p);
    _c.drawPath(path, _body);
    _c.drawPath(path, _bodyRound); // softens the corners
    _c.drawPath(path, _outline); // keeps white cars visible on white
  }

  void _window(List<double> p) => _c.drawPath(_path(p), _glass);
  void _poly(List<double> p, Paint paint) => _c.drawPath(_path(p), paint);

  void _wheel(double x, double y, double r) {
    _c.drawCircle(Offset(x, y), r, _tyre);
    _c.drawCircle(Offset(x, y), r * 0.45, _rim);
  }

  void _ring(double x, double y, double r) {
    _c.drawCircle(
      Offset(x, y),
      r - 2,
      Paint()
        ..color = const Color(0xFF1E1F21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    _c.drawCircle(Offset(x, y), 2.5, _rim);
  }

  @override
  bool shouldRepaint(VehiclePainter old) => old.type != type || old.color != color;
}

/// Rounded tile with the vehicle drawn inside — used in lists and cards.
class VehicleBadge extends StatelessWidget {
  const VehicleBadge({super.key, required this.vehicle, this.size = 52});

  final Vehicle vehicle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.75),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.32),
          side: BorderSide(color: Colors.white.withValues(alpha: context.isDark ? 0.1 : 0.9), width: 0.8),
        ),
      ),
      padding: EdgeInsets.all(size * 0.1),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: vehicle.paint),
        duration: const Duration(milliseconds: 300),
        builder: (_, c, __) => CustomPaint(painter: VehiclePainter(vehicle.type, c ?? vehicle.paint, shadow: false)),
      ),
    );
  }
}
