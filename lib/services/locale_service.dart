import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hijri_date_service.dart';

class LocaleService {
  static const _kLangKey = 'app_language_code';
  static final ValueNotifier<String> langNotifier = ValueNotifier<String>('bn');

  static bool get isEnglish => langNotifier.value == 'en';

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    langNotifier.value = prefs.getString(_kLangKey) ?? 'bn';
  }

  static Future<void> setLanguage(String code) async {
    langNotifier.value = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, code);
  }

  static String t(String bn, String en) => isEnglish ? en : bn;

  static String formatPrayerTime(DateTime dt) {
    if (isEnglish) {
      return DateFormat('h:mm a').format(dt);
    }
    final int minsOfDay = dt.hour * 60 + dt.minute;
    final String period;
    if (minsOfDay >= 240 && minsOfDay < 660) {
      // 4:00 AM - 10:59 AM
      period = "সকাল";
    } else if (minsOfDay >= 660 && minsOfDay < 900) {
      // 11:00 AM - 2:59 PM
      period = "দুপুর";
    } else if (minsOfDay >= 900 && minsOfDay < 1035) {
      // 3:00 PM - 5:14 PM
      period = "বিকাল";
    } else if (minsOfDay >= 1035 && minsOfDay < 1125) {
      // 5:15 PM - 6:44 PM
      period = "সন্ধ্যা";
    } else {
      // 6:45 PM - 3:59 AM
      period = "রাত";
    }
    int h12 = dt.hour % 12;
    if (h12 == 0) h12 = 12;
    final minStr = dt.minute.toString().padLeft(2, '0');
    return "$period ${HijriDateService.toBanglaDigits('$h12:$minStr')}";
  }
}
