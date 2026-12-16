import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors colors, Brightness brightness) {
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: colors.surfaceBackground,
      fontFamily: AppTypography.fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.brandSeed,
        brightness: brightness,
        primary: colors.brandPrimary,
        onPrimary: colors.onBrand,
        surface: colors.surfaceBackground,
        error: colors.statusError,
      ),
      textTheme: TextTheme(
        headlineLarge: AppTypography.headingLarge.copyWith(
          color: colors.textPrimary,
        ),
        headlineMedium: AppTypography.headingMedium.copyWith(
          color: colors.textPrimary,
        ),
        titleMedium: AppTypography.titleMedium.copyWith(
          color: colors.textPrimary,
        ),
        labelLarge: AppTypography.labelMedium.copyWith(
          color: colors.textPrimary,
        ),
        bodyLarge: AppTypography.bodyLarge.copyWith(color: colors.textPrimary),
        bodyMedium: AppTypography.bodyMedium.copyWith(
          color: colors.textSecondary,
        ),
        bodySmall: AppTypography.caption.copyWith(color: colors.textSecondary),
      ),
      extensions: [colors],
    );
  }
}
