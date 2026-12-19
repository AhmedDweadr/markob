import 'package:flutter/material.dart';

/// Colours from the road: asphalt, lane yellow and sign blue.
abstract final class AppColors {
  static const lane = Color(0xFFFFC21A);
  static const asphalt = Color(0xFF18202E);
  static const sign = Color(0xFF0B57B7);
  static const signLight = Color(0xFF8AB8FF);
  static const danger = Color(0xFFB92D24);
  static const dangerLight = Color(0xFFFF9A90);
}

abstract final class AppTheme {
  static ThemeData light() => _build(
    const ColorScheme.light(
      primary: AppColors.lane,
      onPrimary: AppColors.asphalt,
      secondary: AppColors.sign,
      onSecondary: Colors.white,
      error: AppColors.danger,
      surface: Colors.white,
      onSurface: AppColors.asphalt,
      onSurfaceVariant: Color(0xFF566172),
      outline: Color(0xFF7C8899),
      surfaceContainerLowest: Color(0xFFF1F4F7),
    ),
  );

  static ThemeData dark() => _build(
    const ColorScheme.dark(
      primary: AppColors.lane,
      onPrimary: AppColors.asphalt,
      secondary: AppColors.signLight,
      onSecondary: AppColors.asphalt,
      error: AppColors.dangerLight,
      onError: AppColors.asphalt,
      surface: Color(0xFF1A2230),
      onSurface: Color(0xFFEEF2F7),
      onSurfaceVariant: Color(0xFFA9B4C4),
      outline: Color(0xFF7C8899),
      surfaceContainerLowest: Color(0xFF0F141D),
    ),
  );

  static ThemeData _build(ColorScheme colors) {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    );
    final base = ThemeData(
      colorScheme: colors,
      fontFamily: 'IBMPlexSansArabic',
      scaffoldBackgroundColor: colors.surfaceContainerLowest,
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontFamily: 'Alexandria',
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: colors.onSurface,
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
    );
  }
}
