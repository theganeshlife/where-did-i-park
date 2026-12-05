import 'package:flutter/material.dart';

import '../config.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

/// 1.5 second loading screen, then fades into [next].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  final WidgetBuilder next;

  static const duration = Duration(milliseconds: 1500);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: SplashScreen.duration)..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(SplashScreen.duration, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (ctx, _, __) => widget.next(ctx),
        transitionsBuilder: (_, an, __, child) => FadeTransition(opacity: an, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appear = CurvedAnimation(parent: _c, curve: const Interval(0, 0.45, curve: Curves.easeOutBack));
    final text = CurvedAnimation(parent: _c, curve: const Interval(0.2, 0.65, curve: Curves.easeOutCubic));
    return Scaffold(
      backgroundColor: context.paper,
      body: Backdrop(child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(scale: appear, child: const AppMark(size: 84)),
            const SizedBox(height: 22),
            FadeTransition(
              opacity: text,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(text),
                child: Column(
                  children: [
                    const Text(AppConfig.appName,
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                    const SizedBox(height: 6),
                    Text('Finding your spot…', style: TextStyle(color: context.muted)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: 120,
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: Curves.easeInOut.transform(_c.value),
                    minHeight: 3,
                    backgroundColor: context.line,
                    color: context.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      )),
    );
  }
}
