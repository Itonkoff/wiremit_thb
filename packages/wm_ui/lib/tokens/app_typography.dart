import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const fontFamily = 'packages/wm_ui/Poppins';
  static const _base = TextStyle(fontFamily: fontFamily);

  // Headings (SemiBold - w600)
  static final headingLarge = _base.copyWith(
    fontSize: 28,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
  );

  static final headingMedium = _base.copyWith(
    fontSize: 22,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
  );

  // UI & Labels (Medium - w500)
  static final titleMedium = _base.copyWith(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );

  static final labelMedium = _base.copyWith(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  static final labelSmall = _base.copyWith(
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  static final labelXSmall = _base.copyWith(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.3,
  );

  // Body Copy (Regular - w400)
  static final bodyLarge = _base.copyWith(
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  static final bodyMedium = _base.copyWith(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  static final caption = _base.copyWith(
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
}
