import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';

class HijriDateInfo {
  final int year;
  final int month;
  final int day;

  const HijriDateInfo({
    required this.year,
    required this.month,
    required this.day,
  });
}

class HijriDateService {
  static const _kOffsetKey = 'hijri_day_offset';
  static final ValueNotifier<int> offsetNotifier = ValueNotifier<int>(0);

  static int get dayOffset => offsetNotifier.value;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    offsetNotifier.value = (prefs.getInt(_kOffsetKey) ?? 0).clamp(-2, 2);
  }

  static Future<void> setDayOffset(int offset) async {
    final clamped = offset.clamp(-2, 2);
    offsetNotifier.value = clamped;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kOffsetKey, clamped);
  }

  static const List<String> _hijriMonthsEn = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumadal Ula',
    'Jumadal Akhira',
    'Rajab',
    'Shaban',
    'Ramadan',
    'Shawwal',
    'Dhul Qadah',
    'Dhul Hijjah',
  ];

  static const List<String> _hijriMonthsBn = [
    'মুহাররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জমাদিউস সানি',
    'রজব',
    'শাবান',
    'রমজান',
    'শাওয়াল',
    'জিলকদ',
    'জিলহজ',
  ];

  static const List<String> _gregMonthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> _gregMonthsBn = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static const List<String> _weekdaysEn = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  static const List<String> _weekdaysBn = [
    'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার',
  ];

  static HijriDateInfo fromGregorian(DateTime date, {bool applyOffset = true}) {
    final DateTime adjusted = applyOffset
        ? date.add(Duration(days: offsetNotifier.value))
        : date;

    int year = adjusted.year;
    int month = adjusted.month;
    int day = adjusted.day;

    if (month < 3) {
      year -= 1;
      month += 12;
    }
    final int a = year ~/ 100;
    final int b = 2 - a + (a ~/ 4);
    final int jd = (365.25 * (year + 4716)).floor() +
        (30.6001 * (month + 1)).floor() +
        day +
        b -
        1524;

    int l = jd - 1948440 + 10632;
    final int n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final int j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final int hMonth = (24 * l) ~/ 709;
    final int hDay = l - (709 * hMonth) ~/ 24;
    final int hYear = 30 * n + j - 30;

    return HijriDateInfo(year: hYear, month: hMonth, day: hDay);
  }

  static String toBanglaDigits(String input) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    String out = input;
    for (int i = 0; i < 10; i++) {
      out = out.replaceAll(en[i], bn[i]);
    }
    return out;
  }

  static String formatHijriFull(DateTime date) {
    final h = fromGregorian(date);
    final mIdx = (h.month - 1).clamp(0, 11);
    if (LocaleService.isEnglish) {
      return "${h.day} ${_hijriMonthsEn[mIdx]}, ${h.year} AH";
    }
    return "${toBanglaDigits(h.day.toString())} ${_hijriMonthsBn[mIdx]}, ${toBanglaDigits(h.year.toString())} হিজরি";
  }

  static String formatHijriShort(DateTime date) {
    final h = fromGregorian(date);
    final mIdx = (h.month - 1).clamp(0, 11);
    if (LocaleService.isEnglish) {
      return "${h.day} ${_hijriMonthsEn[mIdx]}";
    }
    return "${toBanglaDigits(h.day.toString())} ${_hijriMonthsBn[mIdx]}";
  }

  static String formatGregorianFull(DateTime date) {
    final wIdx = (date.weekday - 1).clamp(0, 6);
    final mIdx = (date.month - 1).clamp(0, 11);
    if (LocaleService.isEnglish) {
      return "${_weekdaysEn[wIdx]}, ${date.day} ${_gregMonthsEn[mIdx]} ${date.year}";
    }
    return "${_weekdaysBn[wIdx]}, ${toBanglaDigits(date.day.toString())} ${_gregMonthsBn[mIdx]} ${toBanglaDigits(date.year.toString())}";
  }
}
