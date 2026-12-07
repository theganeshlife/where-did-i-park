import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'glass.dart';

/// Press feedback: the control squishes slightly and brightens, then springs back.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.95});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onLongPress: widget.onLongPress,
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Duration(milliseconds: _down ? 90 : 380),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: AnimatedOpacity(
          opacity: widget.onTap == null ? 0.45 : (_down ? 0.85 : 1),
          duration: const Duration(milliseconds: 150),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Capsule button. Prominent = ink glass; tonal = clear glass.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.busy = false,
    this.tonal = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final fg = tonal ? context.ink : context.onInk;
    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: morphTransition,
      child: busy
          ? SizedBox(
              key: const ValueKey('busy'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
          : Row(
              key: ValueKey(label),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 9)],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.3),
                  ),
                ),
              ],
            ),
    );
    return Pressable(
      onTap: busy ? null : onTap,
      child: tonal
          ? Glass(capsule: true, height: 54, shadow: false, child: Center(child: content))
          : InkGlass(height: 54, child: Center(child: content)),
    );
  }
}

/// Round glass button that sits next to a capsule.
class SquareButton extends StatelessWidget {
  const SquareButton({super.key, required this.icon, this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Glass(
        capsule: true,
        width: 54,
        height: 54,
        shadow: false,
        child: Center(child: Icon(icon, color: context.ink, size: 21)),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Floating round glass button over the map.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap, this.tooltip, this.child, this.size = 50});

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      onTap: onTap,
      scale: 0.86,
      child: Glass(
        capsule: true,
        width: size,
        height: size,
        child: Center(child: child ?? Icon(icon, color: context.ink, size: 22)),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// A row of icon buttons sharing one glass capsule, like an iOS toolbar.
class GlassToolbar extends StatelessWidget {
  const GlassToolbar({super.key, required this.items});

  final List<({IconData icon, String tooltip, VoidCallback onTap})> items;

  @override
  Widget build(BuildContext context) {
    return Glass(
      capsule: true,
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final it in items)
            Tooltip(
              message: it.tooltip,
              child: Pressable(
                onTap: it.onTap,
                scale: 0.8,
                child: SizedBox(width: 44, height: 50, child: Icon(it.icon, color: context.ink, size: 21)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Selectable glass capsule used for filters and options. The fill morphs in.
class GlassChip extends StatelessWidget {
  const GlassChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onInk : context.ink;
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? Colors.transparent : Colors.white.withValues(alpha: context.isDark ? 0.14 : 0.8),
              width: 0.9,
            ),
          ),
          color: selected ? context.ink : (context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.62)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)],
            Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w500, fontSize: 14, letterSpacing: -0.2)),
          ],
        ),
      ),
    );
  }
}

/// iOS-style group header.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(color: context.muted, fontSize: 12.5, fontWeight: FontWeight.w500, letterSpacing: 0.4),
      );
}

/// Inset grouped list (like iOS Settings), on glass.
class GlassGroup extends StatelessWidget {
  const GlassGroup({super.key, required this.children, this.header});

  final List<Widget> children;
  final String? header;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 8), child: SectionLabel(header!)),
        Glass(
          radius: Radii.card,
          shadow: false,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Divider(height: 0.6, thickness: 0.6, indent: 54, color: context.line),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Fade + scale + slight blur in/out, used so controls look like they morph.
Widget morphTransition(Widget child, Animation<double> anim) {
  return FadeTransition(
    opacity: anim,
    child: ScaleTransition(
      scale: Tween(begin: 0.92, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
      child: child,
    ),
  );
}

/// Page with a soft backdrop, a floating glass back button and a large title.
class GlassPage extends StatelessWidget {
  const GlassPage({super.key, required this.title, required this.slivers, this.bottom, this.trailing});

  final String title;
  final List<Widget> slivers;
  final Widget? bottom;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Backdrop(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, pad.top + 68, 20, 14),
                    child: Text(title,
                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1.0, height: 1.1)),
                  ),
                ),
                ...slivers,
                SliverToBoxAdapter(child: SizedBox(height: pad.bottom + (bottom == null ? 24 : 96))),
              ],
            ),
            Positioned(
              top: pad.top + 8,
              left: 14,
              right: 14,
              child: Row(
                children: [
                  RoundIconButton(
                    icon: CupertinoIcons.chevron_back,
                    tooltip: 'Back',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
            if (bottom != null)
              Positioned(left: 16, right: 16, bottom: pad.bottom + 14, child: bottom!),
          ],
        ),
      ),
    );
  }
}

/// Floating glass bottom sheet, detached from the screen edges.
Future<T?> showGlassSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    showDragHandle: false,
    barrierColor: Colors.black.withValues(alpha: 0.18),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        Glass.inset,
        0,
        Glass.inset,
        MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom + Glass.inset,
      ),
      child: Glass(
        radius: Radii.panel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Container(
                width: 38,
                height: 5,
                decoration: ShapeDecoration(shape: const StadiumBorder(), color: ctx.muted.withValues(alpha: 0.35)),
              ),
            ),
            Flexible(child: builder(ctx)),
          ],
        ),
      ),
    ),
  );
}

void showToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _Toast(message: message, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.onDone});
  final String message;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void initState() {
    super.initState();
    _c.forward();
    Future.delayed(const Duration(milliseconds: 2200), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: ScaleTransition(
              scale: Tween(begin: 0.6, end: 1.0).animate(curve),
              child: Material(
                type: MaterialType.transparency,
                child: Glass(
                  capsule: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                  child: Text(widget.message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String body, {String yes = 'Continue', bool destructive = true}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        CupertinoDialogAction(
          isDestructiveAction: destructive,
          isDefaultAction: !destructive,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// The app's mark: an ink superellipse with a white "P" and a small blue location pin.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(size * 0.3)),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A3D42), Palette.ink],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                'P',
                style: TextStyle(color: Colors.white, fontSize: size * 0.58, fontWeight: FontWeight.w700, height: 1),
              ),
            ),
            // Location pin sitting after the P like an apostrophe: P’
            Positioned(
              right: size * 0.1,
              top: size * 0.1,
              child: CustomPaint(size: Size(size * 0.26, size * 0.34), painter: const PinPainter(Palette.accentDark)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Classic map-pin teardrop with a hole, filling its box.
class PinPainter extends CustomPainter {
  const PinPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final tip = Offset(r, size.height);
    // Tangent points from the tip to the circle, so the sides run straight into it.
    final d = (tip - c).distance;
    final a = math.acos(r / d);
    final base = math.atan2(tip.dy - c.dy, tip.dx - c.dx);
    final p1 = c + Offset(math.cos(base + a), math.sin(base + a)) * r;
    final p2 = c + Offset(math.cos(base - a), math.sin(base - a)) * r;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..arcToPoint(p2, radius: Radius.circular(r), largeArc: true)
      ..close();
    path.fillType = PathFillType.evenOdd;
    path.addOval(Rect.fromCircle(center: c, radius: r * 0.42));
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(PinPainter old) => old.color != color;
}
