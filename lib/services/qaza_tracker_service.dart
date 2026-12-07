import 'package:shared_preferences/shared_preferences.dart';

class QazaData {
  final Map<String, int> counts;
  final int totalCompleted;

  const QazaData({
    required this.counts,
    required this.totalCompleted,
  });

  int get totalRemaining =>
      counts.values.fold<int>(0, (sum, v) => sum + v);
}

class QazaTrackerService {
  static const List<String> prayerKeys = [
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  static const _kPrefix = 'qaza_count_';
  static const _kCompleted = 'qaza_completed_total';

  static Future<QazaData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, int> map = {};
    for (final k in prayerKeys) {
      map[k] = prefs.getInt('$_kPrefix$k') ?? 0;
    }
    final completed = prefs.getInt(_kCompleted) ?? 0;
    return QazaData(counts: map, totalCompleted: completed);
  }

  static Future<QazaData> increment(String key, {int amount = 1}) async {
    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getInt('$_kPrefix$key') ?? 0;
    await prefs.setInt('$_kPrefix$key', cur + amount);
    return load();
  }

  static Future<QazaData> markCompleted(String key, {bool countAsCompleted = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getInt('$_kPrefix$key') ?? 0;
    if (cur > 0) {
      await prefs.setInt('$_kPrefix$key', cur - 1);
      if (countAsCompleted) {
        final done = prefs.getInt(_kCompleted) ?? 0;
        await prefs.setInt(_kCompleted, done + 1);
      }
    }
    return load();
  }

  static Future<QazaData> addBulkDays(int days) async {
    if (days <= 0) return load();
    final prefs = await SharedPreferences.getInstance();
    for (final k in prayerKeys) {
      final cur = prefs.getInt('$_kPrefix$k') ?? 0;
      await prefs.setInt('$_kPrefix$k', cur + days);
    }
    return load();
  }

  static Future<QazaData> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prayerKeys) {
      await prefs.setInt('$_kPrefix$k', 0);
    }
    await prefs.setInt(_kCompleted, 0);
    return load();
  }
}
