import 'package:adhan/adhan.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_sync_service.dart';
import 'hijri_date_service.dart';
import 'prayer_settings_service.dart';

class RamadanDaySchedule {
  final int ramadanDay;
  final DateTime gregorianDate;
  final DateTime sehriEnd;
  final DateTime iftarTime;
  final bool isToday;

  const RamadanDaySchedule({
    required this.ramadanDay,
    required this.gregorianDate,
    required this.sehriEnd,
    required this.iftarTime,
    required this.isToday,
  });
}

class RamadanStartInfo {
  final DateTime startDate;
  final int hijriYear;

  const RamadanStartInfo({
    required this.startDate,
    required this.hijriYear,
  });
}

class RamadanService {
  /// সেহরির শেষ সময় = ফজরের ওয়াক্ত থেকে ৩ মিনিট আগে
  static DateTime getSehriEndTime(PrayerTimes pt) {
    return pt.fajr.subtract(const Duration(minutes: 3));
  }

  /// ইফতারের সময় = মাগরিবের ওয়াক্ত
  static DateTime getIftarTime(PrayerTimes pt) {
    return pt.maghrib;
  }

  /// হিজরি মাস == ৯ অথবা Firebase-এ app_config/ramadan ডকুমেন্টে isRamadan == true হলে রমজান অ্যাক্টিভ হবে
  static Future<bool> checkIsRamadan() async {
    final bool byHijri = HijriDateService.fromGregorian(DateTime.now()).month == 9;

    if (AuthSyncService.isFirebaseReady) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('app_config')
            .doc('ramadan')
            .get()
            .timeout(const Duration(seconds: 4));
        if (doc.exists && doc.data() != null && doc.data()!['isRamadan'] is bool) {
          return doc.data()!['isRamadan'] as bool;
        }
      } catch (_) {}
    }

    return byHijri;
  }

  /// চলতি বা আসন্ন ১ রমজানের গ্রেগরিয়ান তারিখ নির্ণয়
  static RamadanStartInfo findRamadanStart(DateTime refDate) {
    final today = DateTime(refDate.year, refDate.month, refDate.day);
    final h = HijriDateService.fromGregorian(today);
    final int targetYear = h.month <= 9 ? h.year : h.year + 1;

    DateTime cursor = today.subtract(const Duration(days: 35));
    for (int i = 0; i < 420; i++) {
      final ch = HijriDateService.fromGregorian(cursor);
      if (ch.year == targetYear && ch.month == 9 && ch.day == 1) {
        return RamadanStartInfo(startDate: cursor, hijriYear: targetYear);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return RamadanStartInfo(startDate: today, hijriYear: targetYear);
  }

  /// পুরো ৩০ দিনের সেহরি ও ইফতারের সময়সূচি তৈরি
  static List<RamadanDaySchedule> build30DaySchedule({
    required double lat,
    required double lng,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startInfo = findRamadanStart(today);

    final coordinates = Coordinates(lat, lng);
    final params = PrayerSettingsService.getCalculationParameters();

    final List<RamadanDaySchedule> list = [];
    for (int i = 0; i < 30; i++) {
      final date = startInfo.startDate.add(Duration(days: i));
      final pt = PrayerTimes(coordinates, DateComponents.from(date), params);
      final bool isToday =
          date.year == today.year && date.month == today.month && date.day == today.day;

      list.add(
        RamadanDaySchedule(
          ramadanDay: i + 1,
          gregorianDate: date,
          sehriEnd: getSehriEndTime(pt),
          iftarTime: getIftarTime(pt),
          isToday: isToday,
        ),
      );
    }
    return list;
  }
}
