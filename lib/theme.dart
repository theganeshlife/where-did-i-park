import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Sober, low-saturation palette. One ink colour, warm paper, a quiet steel-blue
/// for "you are here", and a muted sage for success. Nothing loud.
class Palette {
  static const ink = Color(0xFF1B1D1F);
  static const paper = Color(0xFFF4F3EF);
  static const surface = Color(0xFFFFFFFF);
  static const soft = Color(0xFFEDEBE6);
  static const muted = Color(0xFF6E737A);
  static const line = Color(0xFFE4E2DD);
  static const accent = Color(0xFF4A6A8A);
  static const sage = Color(0xFF5E7A6B);
  static const danger = Color(0xFF9C4A45);

  static const inkDark = Color(0xFFECEBE7);
  static const paperDark = Color(0xFF111213);
  static const surfaceDark = Color(0xFF1C1D1F);
  static const softDark = Color(0xFF26282B);
  static const mutedDark = Color(0xFF9A9EA4);
  static const lineDark = Color(0xFF2B2D30);
  static const accentDark = Color(0xFF8FA9C2);
  static const sageDark = Color(0xFF8DAA99);

  /// Car colours people actually drive — kept desaturated on purpose.
  static const vehicleColors = <int, String>{
    0xFFF2F2F0: 'White',
    0xFFBFC3C7: 'Silver',
    0xFF7D8287: 'Grey',
    0xFF44484D: 'Graphite',
    0xFF1E1F21: 'Black',
    0xFF2E3C55: 'Navy',
    0xFF4F6D8C: 'Blue',
    0xFF8E3B3B: 'Red',
    0xFF4E6650: 'Green',
    0xFFC8B89A: 'Beige',
    0xFF6B5444: 'Brown',
  };
}

extension AppColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get ink => isDark ? Palette.inkDark : Palette.ink;
  Color get paper => isDark ? Palette.paperDark : Palette.paper;
  Color get surface => isDark ? Palette.surfaceDark : Palette.surface;
  Color get soft => isDark ? Palette.softDark : Palette.soft;
  Color get muted => isDark ? Palette.mutedDark : Palette.muted;
  Color get line => isDark ? Palette.lineDark : Palette.line;
  Color get accent => isDark ? Palette.accentDark : Palette.accent;
  Color get sage => isDark ? Palette.sageDark : Palette.sage;
  Color get onInk => isDark ? Palette.paperDark : Colors.white;
}

class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final ink = dark ? Palette.inkDark : Palette.ink;
    final paper = dark ? Palette.paperDark : Palette.paper;
    final surface = dark ? Palette.surfaceDark : Palette.surface;
    final soft = dark ? Palette.softDark : Palette.soft;
    final line = dark ? Palette.lineDark : Palette.line;
    final accent = dark ? Palette.accentDark : Palette.accent;
    final onInk = dark ? Palette.paperDark : Colors.white;

    final scheme = ColorScheme(
      brightness: b,
      primary: ink,
      onPrimary: onInk,
      secondary: accent,
      onSecondary: Colors.white,
      error: Palette.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b, fontFamily: 'Inter');
    return base.copyWith(
      scaffoldBackgroundColor: paper,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: b,
        primaryColor: accent,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(fontFamily: 'Inter', color: ink, fontSize: 16, letterSpacing: -0.3),
          actionTextStyle: TextStyle(fontFamily: 'Inter', color: accent, fontSize: 17),
        ),
      ),
      dividerColor: line,
      splashFactory: NoSplash.splashFactory,
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.65),
        hintStyle: TextStyle(color: dark ? Palette.mutedDark : Palette.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: TextStyle(color: onInk, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: line,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: ink),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }
}
