import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ArabicFontOption {
  final String key;
  final String nameBn;
  final String nameEn;

  const ArabicFontOption({
    required this.key,
    required this.nameBn,
    required this.nameEn,
  });
}

class ArabicFontService {
  static const _kFontKey = 'quran_arabic_font_family';
  static final ValueNotifier<String> fontNotifier = ValueNotifier<String>('amiri');

  static const List<ArabicFontOption> options = [
    ArabicFontOption(key: 'amiri', nameBn: 'আমিরি (ক্লাসিক উসমানী)', nameEn: 'Amiri (Classic Uthmani)'),
    ArabicFontOption(key: 'scheherazade', nameBn: 'শেহেরাজাদ নিউ (মদিনা স্টাইল)', nameEn: 'Scheherazade New (Madinah)'),
    ArabicFontOption(key: 'lateef', nameBn: 'লতিফ (সহজপাঠ্য ইন্দো-পাক)', nameEn: 'Lateef (Easy Naskh)'),
    ArabicFontOption(key: 'noto_naskh', nameBn: 'নোটো নাসখ আরবি (আধুনিক)', nameEn: 'Noto Naskh Arabic (Modern)'),
  ];

  static String get currentKey => fontNotifier.value;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    fontNotifier.value = prefs.getString(_kFontKey) ?? 'amiri';
  }

  static Future<void> setFont(String key) async {
    fontNotifier.value = key;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFontKey, key);
  }

  static TextStyle textStyle({
    double? fontSize,
    Color? color,
    double? height,
    FontWeight? fontWeight,
    String? overrideKey,
  }) {
    final key = overrideKey ?? fontNotifier.value;
    switch (key) {
      case 'scheherazade':
        return GoogleFonts.scheherazadeNew(
          fontSize: fontSize,
          color: color,
          height: height,
          fontWeight: fontWeight,
        );
      case 'lateef':
        return GoogleFonts.lateef(
          fontSize: fontSize != null ? fontSize + 2 : null,
          color: color,
          height: height,
          fontWeight: fontWeight,
        );
      case 'noto_naskh':
        return GoogleFonts.notoNaskhArabic(
          fontSize: fontSize != null ? fontSize - 2 : null,
          color: color,
          height: height,
          fontWeight: fontWeight,
        );
      default:
        return GoogleFonts.amiri(
          fontSize: fontSize,
          color: color,
          height: height,
          fontWeight: fontWeight,
        );
    }
  }
}
