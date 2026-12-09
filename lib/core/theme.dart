import 'package:material_ui/material_ui.dart';

/// Bundled brand fonts: display Bricolage Grotesque, body Inter, code
/// JetBrains Mono. All are variable fonts, so the weight is set on the `wght`
/// axis explicitly as well as through [FontWeight].
class DfFonts {
  static const body = 'Inter';
  static const displayFamily = 'BricolageGrotesque';
  static const mono = 'JetBrainsMono';

  static TextStyle display(
    TextStyle? base, {
    FontWeight weight = FontWeight.w700,
  }) => (base ?? const TextStyle()).copyWith(
    fontFamily: displayFamily,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  );
}

/// "Midnight Developer" tokens from the web app (variables.css).
class DfColors {
  static const primaryLight = Color(0xFF6D28D9);
  static const primaryDark = Color(0xFF7C3AED);
  static const accentLight = Color(0xFF4F46E5);
  static const accentDark = Color(0xFFA5B4FC);
  static const inkLight = Color(0xFF0B1020);
  static const inkDark = Color(0xFFE8EBF7);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF121A2E);
  static const progress = Color(0xFF06B6D4);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: dark ? DfColors.primaryDark : DfColors.primaryLight,
        brightness: b,
      ).copyWith(
        primary: dark ? DfColors.primaryDark : DfColors.primaryLight,
        // White on the purple fills passes WCAG AA in both modes (the
        // generated dark onPrimary did not: 2.3:1).
        onPrimary: Colors.white,
        secondary: dark ? DfColors.accentDark : DfColors.accentLight,
        surface: dark ? DfColors.surfaceDark : DfColors.surfaceLight,
        onSurface: dark ? DfColors.inkDark : DfColors.inkLight,
      );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: DfFonts.body,
  );
  final text = base.textTheme.copyWith(
    headlineLarge: DfFonts.display(base.textTheme.headlineLarge),
    headlineMedium: DfFonts.display(base.textTheme.headlineMedium),
    headlineSmall: DfFonts.display(base.textTheme.headlineSmall),
    titleLarge: DfFonts.display(base.textTheme.titleLarge),
    displaySmall: DfFonts.display(base.textTheme.displaySmall),
  );
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: dark
        ? const Color(0xFF0B1020)
        : const Color(0xFFF7F8FC),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      // Explicit size: the theme's text styles carry no sizes until Material
      // resolves them, and an AppBar title without one falls back to 14px.
      titleTextStyle: DfFonts.display(
        TextStyle(fontSize: 22, color: scheme.onSurface),
        weight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // Purple text on the dark background is only about 3:1; the lighter
    // accent keeps outlined and text buttons readable.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? scheme.secondary : scheme.primary,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? scheme.secondary : scheme.primary,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48), // >= 44pt touch target
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
