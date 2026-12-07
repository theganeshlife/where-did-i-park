import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Liquid Glass building blocks: translucent, blurred and colour-boosted
/// layers with a bright rim and a soft specular highlight, drawn with
/// continuous (superellipse) corners like iPhone hardware.

/// Corner radii that follow the phone's rounded display: a panel inset by
/// [Glass.inset] from the screen edge uses [Glass.panel] so the two curves
/// stay concentric.
class Radii {
  static const panel = 34.0;
  static const card = 26.0;
  static const tile = 20.0;
  static const small = 14.0;
}

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = Radii.panel,
    this.capsule = false,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.blur = 26,
    this.shadow = true,
    this.width,
    this.height,
  });

  final Widget child;
  final double radius;
  final bool capsule;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final double blur;
  final bool shadow;
  final double? width;
  final double? height;

  static const inset = 10.0;

  /// Boosts saturation of what's behind the glass, like iOS vibrancy.
  static const _vibrancy = ColorFilter.matrix(<double>[
    1.45, -0.38, -0.07, 0, 0,
    -0.12, 1.19, -0.07, 0, 0,
    -0.12, -0.38, 1.50, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  ShapeBorder _shape(BorderSide side) => capsule
      ? StadiumBorder(side: side)
      : RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius), side: side);

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final base = tint ?? (dark ? const Color(0xFF26282C) : Colors.white);
    final fill = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        base.withValues(alpha: dark ? 0.62 : 0.74),
        base.withValues(alpha: dark ? 0.48 : 0.56),
      ],
    );
    final rim = BorderSide(color: Colors.white.withValues(alpha: dark ? 0.16 : 0.75), width: 0.9);

    Widget glass = ClipPath(
      clipper: ShapeBorderClipper(shape: _shape(BorderSide.none)),
      child: BackdropFilter.grouped(
        filter: ui.ImageFilter.compose(outer: _vibrancy, inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur)),
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: _shape(rim), gradient: fill),
          child: Stack(
            // Content sits vertically centred, e.g. inside fixed-height capsules.
            alignment: AlignmentDirectional.centerStart,
            children: [
              // Specular highlight: light caught along the top edge.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.center,
                        colors: [
                          Colors.white.withValues(alpha: dark ? 0.10 : 0.45),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );

    if (shadow) {
      glass = DecoratedBox(
        decoration: ShapeDecoration(
          shape: _shape(BorderSide.none),
          shadows: [
            BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.45 : 0.10), blurRadius: 30, offset: const Offset(0, 12)),
            BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.25 : 0.05), blurRadius: 4, offset: const Offset(0, 1)),
          ],
        ),
        child: glass,
      );
    }
    return SizedBox(width: width, height: height, child: glass);
  }
}

/// Solid "prominent" glass: ink-tinted, still with rim and highlight.
class InkGlass extends StatelessWidget {
  const InkGlass({super.key, required this.child, this.capsule = true, this.radius = Radii.card, this.height});

  final Widget child;
  final bool capsule;
  final double radius;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final ink = context.ink;
    final shape = capsule
        ? const StadiumBorder()
        : RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius));
    return Container(
      height: height,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(ink, Colors.white, context.isDark ? 0.0 : 0.16)!, ink],
        ),
        shadows: [
          BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.4 : 0.18), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      foregroundDecoration: ShapeDecoration(
        shape: capsule
            ? StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.18), width: 0.8))
            : RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(radius),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.18), width: 0.8),
              ),
      ),
      child: child,
    );
  }
}

/// Soft background used behind non-map screens, so glass has something to show.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF15171A), Color(0xFF0F1012), Color(0xFF171A1E)]
              : const [Color(0xFFF2F1EE), Color(0xFFEDEFF2), Color(0xFFF4F2EE)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: _Glow(color: context.accent.withValues(alpha: dark ? 0.18 : 0.16), size: 320),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: _Glow(color: const Color(0xFFC8B89A).withValues(alpha: dark ? 0.10 : 0.22), size: 360),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      );
}
