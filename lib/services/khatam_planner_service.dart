import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';

class KhatamPlanState {
  static const int totalPages = 604;
  static const int totalAyahs = 6236;

  final int targetDays;
  final String startDate;
  final int completedPages;
  final int todayReadPages;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  const KhatamPlanState({
    required this.targetDays,
    required this.startDate,
    required this.completedPages,
    required this.todayReadPages,
    required this.reminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
  });

  double get dailyTargetExact => totalPages / targetDays;
  int get dailyTargetPages => dailyTargetExact.ceil();
  int get dailyTargetAyahs => (totalAyahs / targetDays).ceil();
  int get remainingPages => (totalPages - completedPages).clamp(0, totalPages);
  int get todayRemainingPages => (dailyTargetPages - todayReadPages).clamp(0, dailyTargetPages);
  double get progressPercent => (completedPages / totalPages).clamp(0.0, 1.0);
}

class KhatamPlannerService {
  static const MethodChannel _notifChannel = MethodChannel('com.alquran.app/notifications');
  static const int _reminderNotifId = 301;

  static const _kTargetDays = 'khatam_target_days';
  static const _kStartDate = 'khatam_start_date';
  static const _kCompletedPages = 'khatam_completed_pages';
  static const _kTodayDate = 'khatam_today_date';
  static const _kTodayPages = 'khatam_today_pages';
  static const _kRemEnabled = 'khatam_reminder_enabled';
  static const _kRemHour = 'khatam_reminder_hour';
  static const _kRemMin = 'khatam_reminder_minute';

  static String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());
  static String _displayToday() => DateFormat('dd/MM/yyyy').format(DateTime.now());

  static Future<KhatamPlanState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final days = (prefs.getInt(_kTargetDays) ?? 30).clamp(1, 365);
    final start = prefs.getString(_kStartDate) ?? _displayToday();
    final completed = (prefs.getInt(_kCompletedPages) ?? 0).clamp(0, KhatamPlanState.totalPages);
    final savedToday = prefs.getString(_kTodayDate);
    final todayRead = (savedToday == _todayKey()) ? (prefs.getInt(_kTodayPages) ?? 0) : 0;
    final remOn = prefs.getBool(_kRemEnabled) ?? false;
    final remH = prefs.getInt(_kRemHour) ?? 21;
    final remM = prefs.getInt(_kRemMin) ?? 0;

    return KhatamPlanState(
      targetDays: days,
      startDate: start,
      completedPages: completed,
      todayReadPages: todayRead,
      reminderEnabled: remOn,
      reminderHour: remH,
      reminderMinute: remM,
    );
  }

  static Future<KhatamPlanState> setTargetDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTargetDays, days.clamp(1, 365));
    if (!prefs.containsKey(_kStartDate)) {
      await prefs.setString(_kStartDate, _displayToday());
    }
    final state = await load();
    await _syncReminder(state);
    return state;
  }

  static Future<KhatamPlanState> addPages(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final cur = await load();
    final nextTotal = (cur.completedPages + delta).clamp(0, KhatamPlanState.totalPages);
    final nextToday = (cur.todayReadPages + delta).clamp(0, KhatamPlanState.totalPages);

    await prefs.setInt(_kCompletedPages, nextTotal);
    await prefs.setString(_kTodayDate, _todayKey());
    await prefs.setInt(_kTodayPages, nextToday);
    if (!prefs.containsKey(_kStartDate)) {
      await prefs.setString(_kStartDate, _displayToday());
    }
    final state = await load();
    await _syncReminder(state);
    return state;
  }

  static Future<KhatamPlanState> resetPlan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCompletedPages, 0);
    await prefs.setInt(_kTodayPages, 0);
    await prefs.setString(_kTodayDate, _todayKey());
    await prefs.setString(_kStartDate, _displayToday());
    final state = await load();
    await _syncReminder(state);
    return state;
  }

  static Future<KhatamPlanState> setReminder({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRemEnabled, enabled);
    if (hour != null) await prefs.setInt(_kRemHour, hour);
    if (minute != null) await prefs.setInt(_kRemMin, minute);
    final state = await load();
    await _syncReminder(state);
    return state;
  }

  static Future<void> _syncReminder(KhatamPlanState state) async {
    if (!state.reminderEnabled || state.remainingPages <= 0) {
      try {
        await _notifChannel.invokeMethod('cancelPrayer', {'id': _reminderNotifId});
      } catch (_) {}
      return;
    }

    try {
      await _notifChannel.invokeMethod('requestPermission');
      final now = DateTime.now();
      DateTime target = DateTime(now.year, now.month, now.day, state.reminderHour, state.reminderMinute);
      if (target.isBefore(now)) {
        target = target.add(const Duration(days: 1));
      }

      final remToday = state.todayRemainingPages > 0 ? state.todayRemainingPages : state.dailyTargetPages;
      await _notifChannel.invokeMethod('schedulePrayer', {
        'id': _reminderNotifId,
        'title': LocaleService.t("কুরআন খতম রিমাইন্ডার", "Quran Khatam Reminder"),
        'body': LocaleService.t(
          "আজকের $remToday পেজ পড়া বাকি আছে। এখনই তিলাওয়াত শুরু করুন।",
          "You have $remToday pages left to read today. Continue your Khatam plan!",
        ),
        'triggerAtMillis': target.millisecondsSinceEpoch,
        'azanKey': 'default',
        'customPath': null,
        'stopLabel': LocaleService.t('বন্ধ করুন', 'Dismiss'),
      });
    } catch (_) {}
  }
}
