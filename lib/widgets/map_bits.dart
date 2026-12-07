import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import 'vehicle_icon.dart';

/// Free OpenStreetMap tiles, toned down to a quiet grey so the vehicle and
/// the blue dot are the only things that stand out. Dark mode inverts them.
TileLayer quietTiles(BuildContext context) => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
      userAgentPackageName: AppConfig.androidPackage,
      tileBuilder: context.isDark ? darkModeTileBuilder : _soberTile,
    );

const _s = 0.12; // keep 12% of the original colour
const _c = 0.86; // soften contrast
const _soberMatrix = <double>[
  _c * (0.2126 * (1 - _s) + _s), _c * 0.7152 * (1 - _s), _c * 0.0722 * (1 - _s), 0, 38,
  _c * 0.2126 * (1 - _s), _c * (0.7152 * (1 - _s) + _s), _c * 0.0722 * (1 - _s), 0, 37,
  _c * 0.2126 * (1 - _s), _c * 0.7152 * (1 - _s), _c * (0.0722 * (1 - _s) + _s), 0, 33,
  0, 0, 0, 1, 0,
];

Widget _soberTile(BuildContext context, Widget tile, TileImage image) =>
    ColorFiltered(colorFilter: const ColorFilter.matrix(_soberMatrix), child: tile);

Widget mapAttribution() => RichAttributionWidget(
      alignment: AttributionAlignment.bottomLeft,
      showFlutterMapAttribution: false,
      attributions: [
        TextSourceAttribution('OpenStreetMap contributors',
            onTap: () => openLink('https://www.openstreetmap.org/copyright')),
      ],
    );

/// "You are here": a dot with a soft ring that keeps breathing, plus a
/// stronger blink for a moment after Locate me.
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, this.burstKey = 0});

  /// Change this number to replay the strong blink.
  final int burstKey;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with TickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  late final _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didUpdateWidget(PulseDot old) {
    super.didUpdateWidget(old);
    if (old.burstKey != widget.burstKey) _burst.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _burst.forward();
  }

  @override
  void dispose() {
    _loop.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _burst]),
      builder: (_, __) {
        final t = Curves.easeOut.transform(_loop.value);
        final burst = _burst.isAnimating ? 1 - _burst.value : 0.0;
        // Blink: the dot itself flashes 3 times during the burst.
        final blink = burst > 0 ? (0.5 + 0.5 * (1 - ((_burst.value * 6) % 1))) : 1.0;
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 24 + 56 * t * (1 + burst),
              height: 24 + 56 * t * (1 + burst),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: (1 - t) * (0.25 + 0.3 * burst)),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 1))],
              ),
              alignment: Alignment.center,
              child: Opacity(
                opacity: blink,
                child: Container(width: 14, height: 14, decoration: BoxDecoration(shape: BoxShape.circle, color: accent)),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Map pin showing the parked vehicle. Drops in with a small bounce.
class VehiclePin extends StatelessWidget {
  const VehiclePin({super.key, required this.vehicle});

  final Vehicle vehicle;

  static const size = Size(76, 88);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0, 1).toDouble(),
        child: Transform.translate(offset: Offset(0, -28 * (1 - v)), child: child),
      ),
      child: SizedBox.fromSize(
        size: size,
        child: CustomPaint(painter: _PinPainter(), child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 25, 16, 41),
          child: CustomPaint(painter: VehiclePainter(vehicle.type, vehicle.paint, shadow: false)),
        )),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 36);
    canvas.drawCircle(
      c.translate(0, 3),
      31,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final ink = Paint()..color = Palette.ink;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 9, 62)
        ..lineTo(c.dx, 78)
        ..lineTo(c.dx + 9, 62)
        ..close(),
      ink,
    );
    canvas.drawCircle(c, 31, ink);
    canvas.drawCircle(c, 27.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The pin's tip sits 78 px down an 88 px box; this alignment puts the tip on the point.
const vehiclePinAlignment = Alignment(0, -(78 / 88 * 2 - 1));

LatLng toLatLng(double lat, double lng) => LatLng(lat, lng);
