import 'package:shared_preferences/shared_preferences.dart';

class FontSizeService {
  static const _kArabicKey = 'quran_arabic_font_size';
  static const _kBanglaKey = 'quran_bangla_font_size';

  static double _arabicSize = 26.0;
  static double _banglaSize = 16.0;

  static double get arabicSize => _arabicSize;
  static double get banglaSize => _banglaSize;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _arabicSize = (prefs.getDouble(_kArabicKey) ?? 26.0).clamp(18.0, 44.0);
    _banglaSize = (prefs.getDouble(_kBanglaKey) ?? 16.0).clamp(12.0, 28.0);
  }

  static Future<void> setSizes({double? arabic, double? bangla}) async {
    final prefs = await SharedPreferences.getInstance();
    if (arabic != null) {
      _arabicSize = arabic.clamp(18.0, 44.0);
      await prefs.setDouble(_kArabicKey, _arabicSize);
    }
    if (bangla != null) {
      _banglaSize = bangla.clamp(12.0, 28.0);
      await prefs.setDouble(_kBanglaKey, _banglaSize);
    }
  }

  static Future<void> increaseBoth() async {
    await setSizes(arabic: _arabicSize + 2.0, bangla: _banglaSize + 1.5);
  }

  static Future<void> decreaseBoth() async {
    await setSizes(arabic: _arabicSize - 2.0, bangla: _banglaSize - 1.5);
  }

  static Future<void> reset() async {
    await setSizes(arabic: 26.0, bangla: 16.0);
  }
}
