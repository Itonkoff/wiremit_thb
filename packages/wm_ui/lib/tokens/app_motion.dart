import 'package:flutter/animation.dart';

abstract final class AppMotion {
  // Durations
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);

  // Curves
  static const easeStandard = Curves.easeInOutCubic;
  static const easeEnter = Curves.easeOutCubic;
  static const easeExit = Curves.easeInCubic;
}
