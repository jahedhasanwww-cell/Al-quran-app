import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static const _kThemeModeKey = 'app_theme_mode';
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.dark);

  static String _modeKey = 'dark';

  static String get modeKey => _modeKey;

  static bool get isCurrentlyLight {
    final mode = themeModeNotifier.value;
    if (mode == ThemeMode.light) return true;
    if (mode == ThemeMode.dark) return false;
    return PlatformDispatcher.instance.platformBrightness == Brightness.light;
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _modeKey = prefs.getString(_kThemeModeKey) ?? 'dark';
    themeModeNotifier.value = _parseMode(_modeKey);
  }

  static Future<void> setThemeMode(String key) async {
    _modeKey = key;
    themeModeNotifier.value = _parseMode(key);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, key);
  }

  static ThemeMode _parseMode(String key) {
    switch (key) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }
}
