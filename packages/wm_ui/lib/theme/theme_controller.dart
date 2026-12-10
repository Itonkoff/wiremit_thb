import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  static const _storageKey = 'app_theme_mode';
  final SharedPreferences _prefs;

  ThemeController._(this._prefs, super.initialMode);

  /// Loads the saved theme mode from disk before the app starts.
  static Future<ThemeController> create() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(_storageKey);

    final initialMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedName,
      orElse: () => ThemeMode.system,
    );

    return ThemeController._(prefs, initialMode);
  }

  /// Updates the active theme mode and persists it across launches.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (value == mode) return;
    value = mode;
    await _prefs.setString(_storageKey, mode.name);
  }
}
