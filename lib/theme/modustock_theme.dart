import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'brand_colors.dart';

/// Светлая и тёмная темы. Шрифт не меньше 14, кнопки не ниже 48.
abstract final class ModuStockTheme {
  static final ThemeData light = _build(_lightScheme, const Color(0xFFF6F6FB));
  static final ThemeData dark = _build(_darkScheme, BrandColors.dark);

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: BrandColors.blue,
    onPrimary: Colors.white,
    secondary: BrandColors.purple,
    onSecondary: Colors.white,
    tertiary: BrandColors.teal,
    onTertiary: BrandColors.dark,
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: Colors.white,
    onSurface: BrandColors.dark,
    onSurfaceVariant: Color(0xFF595672),
    outline: Color(0xFF8E8BA8),
    outlineVariant: Color(0xFFDAD8E8),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFA9BEFF),
    onPrimary: Color(0xFF0B1B5A),
    secondary: Color(0xFFCDB8FF),
    onSecondary: BrandColors.dark,
    tertiary: BrandColors.teal,
    onTertiary: BrandColors.dark,
    error: Color(0xFFFFA8A0),
    onError: Color(0xFF4A1D1A),
    surface: Color(0xFF211D3A),
    onSurface: Color(0xFFF2F0FA),
    onSurfaceVariant: Color(0xFFB4B0CC),
    outline: Color(0xFF7A7699),
    outlineVariant: Color(0xFF3A3658),
  );

  static ThemeData _build(ColorScheme scheme, Color background) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
    );
    final text = base.textTheme
        .copyWith(
          headlineMedium: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
          headlineSmall: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          titleSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          bodyLarge: const TextStyle(fontSize: 16),
          bodyMedium: const TextStyle(fontSize: 14),
          bodySmall: const TextStyle(fontSize: 14),
          labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          labelMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          labelSmall: const TextStyle(fontSize: 14),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 1,
        shadowColor: const Color(0x33161329),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        height: 72,
        indicatorColor: scheme.primary.withAlpha(40),
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle:
            text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      ),
    );
  }
}
