import 'package:flutter/material.dart';

class _Palette {
  static const neutral0 = Color(0xFFFFFFFF);
  static const neutral50 = Color(0xFFF2F9F9);
  static const neutral400 = Color(0xFFA4B8BA);
  static const neutral600 = Color(0xFF42575A);
  static const neutral900 = Color(0xFF101C1E);
  static const neutral950 = Color(0xFF0B1416);

  static const aqua800 = Color(0xFF085358);

  static const red400 = Color(0xFFF87171);
  static const red700 = Color(0xFFB91C1C);

  static const green400 = Color(0xFF4ADE80);
  static const green700 = Color(0xFF15803D);
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  // sRGB approximation of PANTONE 14-4812 Aqua Splash (2027).
  static const brandSeed = Color(0xFF85CED1);

  final Color surfaceBackground;
  final Color surfaceCard;
  final Color textPrimary;
  final Color textSecondary;
  final Color brandPrimary;
  final Color onBrand;
  final Color statusError;
  final Color statusSuccess;

  const AppColors({
    required this.surfaceBackground,
    required this.surfaceCard,
    required this.textPrimary,
    required this.textSecondary,
    required this.brandPrimary,
    required this.onBrand,
    required this.statusError,
    required this.statusSuccess,
  });

  static const light = AppColors(
    surfaceBackground: _Palette.neutral50,
    surfaceCard: _Palette.neutral0,
    textPrimary: _Palette.neutral900,
    textSecondary: _Palette.neutral600,
    brandPrimary: _Palette.aqua800,
    onBrand: _Palette.neutral0,
    statusError: _Palette.red700,
    statusSuccess: _Palette.green700,
  );

  static const dark = AppColors(
    surfaceBackground: _Palette.neutral950,
    surfaceCard: _Palette.neutral900,
    textPrimary: _Palette.neutral50,
    textSecondary: _Palette.neutral400,
    brandPrimary: brandSeed,
    onBrand: _Palette.neutral950,
    statusError: _Palette.red400,
    statusSuccess: _Palette.green400,
  );

  @override
  AppColors copyWith({
    Color? surfaceBackground,
    Color? surfaceCard,
    Color? textPrimary,
    Color? textSecondary,
    Color? brandPrimary,
    Color? onBrand,
    Color? statusError,
    Color? statusSuccess,
  }) {
    return AppColors(
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      onBrand: onBrand ?? this.onBrand,
      statusError: statusError ?? this.statusError,
      statusSuccess: statusSuccess ?? this.statusSuccess,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      surfaceBackground: Color.lerp(
        surfaceBackground,
        other.surfaceBackground,
        t,
      )!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      statusError: Color.lerp(statusError, other.statusError, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
