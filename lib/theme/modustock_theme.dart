import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'brand_colors.dart';

/// Светлая и тёмная темы. Шрифт не меньше 14, кнопки не ниже 48.
///
/// Тема собрана из стабильных API: без CardTheme и DialogTheme, которые
/// менялись между версиями Flutter. Скругление карточек задаёт SurfaceCard.
abstract final class ModuStockTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: BrandColors.blue,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? const Color(0xFFA9BEFF) : BrandColors.blue,
      onPrimary: isDark ? const Color(0xFF0B1B5A) : Colors.white,
      secondary: isDark ? const Color(0xFFCDB8FF) : BrandColors.purple,
      onSecondary: isDark ? BrandColors.dark : Colors.white,
      tertiary: BrandColors.teal,
      onTertiary: BrandColors.dark,
      error: isDark ? const Color(0xFFFFA8A0) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF4A1D1A) : Colors.white,
      surface: isDark ? const Color(0xFF211D3A) : Colors.white,
      onSurface: isDark ? const Color(0xFFF2F0FA) : BrandColors.dark,
      onSurfaceVariant:
          isDark ? const Color(0xFFB4B0CC) : const Color(0xFF595672),
      outline: isDark ? const Color(0xFF7A7699) : const Color(0xFF8E8BA8),
      outlineVariant:
          isDark ? const Color(0xFF3A3658) : const Color(0xFFDAD8E8),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme).textTheme;
    return base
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
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final text = _textTheme(scheme);
    final background = brightness == Brightness.dark
        ? BrandColors.dark
        : const Color(0xFFF6F6FB);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: shape,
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
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll<TextStyle?>(text.labelMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle:
            text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      ),
    );
  }
}
