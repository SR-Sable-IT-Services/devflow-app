import 'package:material_ui/material_ui.dart';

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
  final scheme = ColorScheme.fromSeed(
    seedColor: dark ? DfColors.primaryDark : DfColors.primaryLight,
    brightness: b,
  ).copyWith(
    primary: dark ? DfColors.primaryDark : DfColors.primaryLight,
    secondary: dark ? DfColors.accentDark : DfColors.accentLight,
    surface: dark ? DfColors.surfaceDark : DfColors.surfaceLight,
    onSurface: dark ? DfColors.inkDark : DfColors.inkLight,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme;
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: dark ? const Color(0xFF0B1020) : const Color(0xFFF7F8FC),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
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
