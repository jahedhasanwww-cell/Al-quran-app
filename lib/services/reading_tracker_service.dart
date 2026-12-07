import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';

class LastReadInfo {
  final int surahId;
  final String surahName;
  final int page;
  final int ayahNumber;
  final double scrollOffset;

  const LastReadInfo({
    required this.surahId,
    required this.surahName,
    required this.page,
    this.ayahNumber = 1,
    this.scrollOffset = 0.0,
  });
}

class DailyReadingPoint {
  final String dateKey;
  final String labelBn;
  final String labelEn;
  final int minutes;
  final bool isToday;
  final bool hasRead;

  const DailyReadingPoint({
    required this.dateKey,
    required this.labelBn,
    required this.labelEn,
    required this.minutes,
    required this.isToday,
    required this.hasRead,
  });
}

class ReadingStats {
  final int todaySeconds;
  final int totalSeconds;
  final String startDate;
  final int currentStreak;
  final int bestStreak;
  final int dailyGoalMinutes;
  final List<DailyReadingPoint> last7Days;

  const ReadingStats({
    required this.todaySeconds,
    required this.totalSeconds,
    required this.startDate,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.dailyGoalMinutes = 15,
    this.last7Days = const [],
  });

  double get dailyGoalProgress {
    final targetSec = dailyGoalMinutes * 60;
    if (targetSec <= 0) return 0.0;
    return (todaySeconds / targetSec).clamp(0.0, 1.0);
  }

  int get maxStreakForBadges => bestStreak > currentStreak ? bestStreak : currentStreak;
}

class ReadingTrackerService {
  static final ValueNotifier<int> statsChanged = ValueNotifier<int>(0);

  static const _kStartDate = 'app_start_date';
  static const _kTodayDate = 'today_reading_date';
  static const _kTodaySeconds = 'today_reading_seconds';
  static const _kTotalSeconds = 'total_reading_seconds';
  static const _kActiveDates = 'reading_active_dates';
  static const _kDailyPrefix = 'reading_sec_';
  static const _kDailyGoalMinutes = 'reading_daily_goal_minutes';
  static const _kBestStreak = 'reading_best_streak';

  static const _kLastQuranId = 'last_quran_surah_id';
  static const _kLastQuranName = 'last_quran_surah_name';
  static const _kLastQuranPage = 'last_quran_page';
  static const _kLastQuranAyah = 'last_quran_ayah';
  static const _kLastQuranScroll = 'last_quran_scroll';

  static const _kLastHifzId = 'last_hifz_surah_id';
  static const _kLastHifzName = 'last_hifz_surah_name';
  static const _kLastHifzPage = 'last_hifz_page';
  static const _kLastHifzScroll = 'last_hifz_scroll';

  static const List<String> _shortDaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const List<String> _shortDaysBn = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];

  static String _dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);
  static String _todayKey() => _dateKey(DateTime.now());
  static String _displayDate(DateTime dt) => DateFormat('dd/MM/yyyy').format(dt);

  static Future<void> ensureInitialized() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_kStartDate)) {
      await prefs.setString(_kStartDate, _displayDate(DateTime.now()));
    }
  }

  static Future<void> addReadingSeconds(int seconds) async {
    if (seconds <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await ensureInitialized();

    final today = _todayKey();
    final savedToday = prefs.getString(_kTodayDate);
    int todaySec = (savedToday == today) ? (prefs.getInt(_kTodaySeconds) ?? 0) : 0;
    int totalSec = prefs.getInt(_kTotalSeconds) ?? 0;

    todaySec += seconds;
    totalSec += seconds;

    await prefs.setString(_kTodayDate, today);
    await prefs.setInt(_kTodaySeconds, todaySec);
    await prefs.setInt(_kTotalSeconds, totalSec);

    // Save per-day reading seconds for 7-day chart
    final dailyKey = '$_kDailyPrefix$today';
    final prevDaily = prefs.getInt(dailyKey) ?? 0;
    await prefs.setInt(dailyKey, prevDaily + seconds);

    // Record active date for streak calculation
    final activeList = prefs.getStringList(_kActiveDates) ?? <String>[];
    if (!activeList.contains(today)) {
      activeList.add(today);
      await prefs.setStringList(_kActiveDates, activeList);
    }

    statsChanged.value++;
  }

  static int _computeStreak(Set<String> activeDates) {
    if (activeDates.isEmpty) return 0;
    final now = DateTime.now();
    DateTime cursor = DateTime(now.year, now.month, now.day);

    // If user hasn't read today yet, allow streak to continue from yesterday
    if (!activeDates.contains(_dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!activeDates.contains(_dateKey(cursor))) {
        return 0;
      }
    }

    int streak = 0;
    while (activeDates.contains(_dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static Future<ReadingStats> getStats() async {
    final prefs = await SharedPreferences.getInstance();
    await ensureInitialized();

    final now = DateTime.now();
    final today = _dateKey(now);
    final savedToday = prefs.getString(_kTodayDate);
    final int todaySec = (savedToday == today) ? (prefs.getInt(_kTodaySeconds) ?? 0) : 0;
    final int totalSec = prefs.getInt(_kTotalSeconds) ?? 0;
    final String startDate = prefs.getString(_kStartDate) ?? _displayDate(now);

    final activeDates = (prefs.getStringList(_kActiveDates) ?? <String>[]).toSet();
    if (todaySec > 0) {
      activeDates.add(today);
    }
    final int streak = _computeStreak(activeDates);
    int bestStreak = prefs.getInt(_kBestStreak) ?? 0;
    if (streak > bestStreak) {
      bestStreak = streak;
      await prefs.setInt(_kBestStreak, bestStreak);
    }
    final int dailyGoalMinutes = (prefs.getInt(_kDailyGoalMinutes) ?? 15).clamp(5, 180);

    // Build last 7 days data (oldest to today)
    final List<DailyReadingPoint> days = [];
    for (int i = 6; i >= 0; i--) {
      final dt = now.subtract(Duration(days: i));
      final key = _dateKey(dt);
      int sec = prefs.getInt('$_kDailyPrefix$key') ?? 0;
      if (i == 0 && sec == 0 && todaySec > 0) {
        sec = todaySec;
      }
      final wIdx = (dt.weekday - 1).clamp(0, 6);
      days.add(
        DailyReadingPoint(
          dateKey: key,
          labelBn: _shortDaysBn[wIdx],
          labelEn: _shortDaysEn[wIdx],
          minutes: (sec / 60).ceil(),
          isToday: i == 0,
          hasRead: sec > 0 || activeDates.contains(key),
        ),
      );
    }

    return ReadingStats(
      todaySeconds: todaySec,
      totalSeconds: totalSec,
      startDate: startDate,
      currentStreak: streak,
      bestStreak: bestStreak,
      dailyGoalMinutes: dailyGoalMinutes,
      last7Days: days,
    );
  }

  static Future<void> setDailyGoalMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDailyGoalMinutes, minutes.clamp(5, 180));
    statsChanged.value++;
  }

  static Future<void> saveLastRead({
    required bool isHifzMode,
    required int surahId,
    required String surahName,
    int page = 1,
    int ayahNumber = 1,
    double scrollOffset = 0.0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (isHifzMode) {
      await prefs.setInt(_kLastHifzId, surahId);
      await prefs.setString(_kLastHifzName, surahName);
      await prefs.setInt(_kLastHifzPage, page);
      await prefs.setDouble(_kLastHifzScroll, scrollOffset);
    } else {
      await prefs.setInt(_kLastQuranId, surahId);
      await prefs.setString(_kLastQuranName, surahName);
      await prefs.setInt(_kLastQuranPage, page);
      await prefs.setInt(_kLastQuranAyah, ayahNumber);
      await prefs.setDouble(_kLastQuranScroll, scrollOffset);
    }
  }

  static Future<LastReadInfo?> getLastRead({required bool isHifzMode}) async {
    final prefs = await SharedPreferences.getInstance();
    final int? id = prefs.getInt(isHifzMode ? _kLastHifzId : _kLastQuranId);
    final String? name = prefs.getString(isHifzMode ? _kLastHifzName : _kLastQuranName);
    final int page = prefs.getInt(isHifzMode ? _kLastHifzPage : _kLastQuranPage) ?? 1;
    final int ayah = isHifzMode ? 1 : (prefs.getInt(_kLastQuranAyah) ?? 1);
    final double scroll = prefs.getDouble(isHifzMode ? _kLastHifzScroll : _kLastQuranScroll) ?? 0.0;

    if (id == null || name == null) return null;
    return LastReadInfo(
      surahId: id,
      surahName: name,
      page: page,
      ayahNumber: ayah,
      scrollOffset: scroll,
    );
  }

  static String formatReadingDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    if (LocaleService.isEnglish) {
      if (minutes < 60) return "$minutes min";
      final int hours = minutes ~/ 60;
      final int remMinutes = minutes % 60;
      if (remMinutes == 0) return "$hours hr";
      return "$hours hr $remMinutes min";
    } else {
      if (minutes < 60) return "$minutes মিনিট";
      final int hours = minutes ~/ 60;
      final int remMinutes = minutes % 60;
      if (remMinutes == 0) return "$hours ঘণ্টা";
      return "$hours ঘণ্টা $remMinutes মিনিট";
    }
  }
}
