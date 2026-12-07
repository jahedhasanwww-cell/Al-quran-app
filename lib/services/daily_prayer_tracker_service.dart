import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MonthlyPrayerReport {
  final int totalPossible;
  final int totalCompleted;
  final double completionPercent;
  final Map<String, int> perPrayerCount;

  const MonthlyPrayerReport({
    required this.totalPossible,
    required this.totalCompleted,
    required this.completionPercent,
    required this.perPrayerCount,
  });
}

class DailyPrayerTrackerService {
  static const List<String> prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static final ValueNotifier<int> trackerChanged = ValueNotifier<int>(0);

  static String _dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);
  static String _prefKey(DateTime dt, String prayerKey) =>
      'daily_prayer_${_dateKey(dt)}_$prayerKey';

  static Future<Map<String, bool>> loadForDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, bool> map = {};
    for (final k in prayerKeys) {
      map[k] = prefs.getBool(_prefKey(date, k)) ?? false;
    }
    return map;
  }

  static Future<void> togglePrayer(DateTime date, String prayerKey, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey(date, prayerKey), value);
    trackerChanged.value++;
  }

  static Future<MonthlyPrayerReport> getLast30DaysReport() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int completed = 0;
    const int days = 30;
    final Map<String, int> perPrayer = {
      'fajr': 0,
      'dhuhr': 0,
      'asr': 0,
      'maghrib': 0,
      'isha': 0,
    };

    for (int i = 0; i < days; i++) {
      final dt = today.subtract(Duration(days: i));
      for (final k in prayerKeys) {
        if (prefs.getBool(_prefKey(dt, k)) == true) {
          completed++;
          perPrayer[k] = (perPrayer[k] ?? 0) + 1;
        }
      }
    }

    const int possible = days * 5;
    return MonthlyPrayerReport(
      totalPossible: possible,
      totalCompleted: completed,
      completionPercent: possible > 0 ? (completed / possible).clamp(0.0, 1.0) : 0.0,
      perPrayerCount: perPrayer,
    );
  }
}
