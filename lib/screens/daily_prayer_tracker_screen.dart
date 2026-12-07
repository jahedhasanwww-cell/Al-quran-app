import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/daily_prayer_tracker_service.dart';
import '../services/hijri_date_service.dart';
import '../services/locale_service.dart';
import '../services/qaza_tracker_service.dart';
import '../theme/app_theme.dart';
import 'qaza_tracker_screen.dart';

class DailyPrayerTrackerScreen extends StatefulWidget {
  const DailyPrayerTrackerScreen({super.key});

  @override
  State<DailyPrayerTrackerScreen> createState() => _DailyPrayerTrackerScreenState();
}

class _DailyPrayerTrackerScreenState extends State<DailyPrayerTrackerScreen> {
  DateTime _selectedDate = DateTime.now();
  Map<String, bool> _status = {
    'fajr': false,
    'dhuhr': false,
    'asr': false,
    'maghrib': false,
    'isha': false,
  };
  MonthlyPrayerReport _report = const MonthlyPrayerReport(
    totalPossible: 150,
    totalCompleted: 0,
    completionPercent: 0.0,
    perPrayerCount: {'fajr': 0, 'dhuhr': 0, 'asr': 0, 'maghrib': 0, 'isha': 0},
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final map = await DailyPrayerTrackerService.loadForDate(_selectedDate);
    final rep = await DailyPrayerTrackerService.getLast30DaysReport();
    if (!mounted) return;
    setState(() {
      _status = map;
      _report = rep;
    });
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  void _shiftDay(int delta) {
    final next = _selectedDate.add(Duration(days: delta));
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    if (next.isAfter(todayEnd)) return;
    setState(() => _selectedDate = next);
    _load();
  }

  Future<void> _toggle(String key, bool val) async {
    HapticFeedback.lightImpact();
    await DailyPrayerTrackerService.togglePrayer(_selectedDate, key, val);
    await _load();
  }

  Future<void> _sendMissedToQaza() async {
    final missed = _status.entries.where((e) => !e.value).map((e) => e.key).toList();
    if (missed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          backgroundColor: AppTheme.surface,
          content: Text(
            LocaleService.t("মাশাআল্লাহ! এই দিনের ৫ ওয়াক্ত নামাজই আদায় হয়েছে।", "MashaAllah! All 5 prayers are checked off."),
            style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
          ),
        ),
      );
      return;
    }

    for (final k in missed) {
      await QazaTrackerService.increment(k);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: AppTheme.surface,
        content: Text(
          LocaleService.t(
            "${missed.length} ওয়াক্ত মিস হওয়া নামাজ কাজা ট্র্যাকারে যোগ করা হয়েছে।",
            "Added ${missed.length} missed prayer(s) to Qaza Tracker.",
          ),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
        ),
        action: SnackBarAction(
          label: LocaleService.t("দেখুন", "View"),
          textColor: AppTheme.accentGold,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QazaTrackerScreen()),
            );
          },
        ),
      ),
    );
  }

  String _num(int n) =>
      LocaleService.isEnglish ? n.toString() : HijriDateService.toBanglaDigits(n.toString());

  @override
  Widget build(BuildContext context) {
    final rows = [
      {'key': 'fajr', 'bn': 'ফজর', 'en': 'Fajr', 'icon': Icons.wb_twilight},
      {'key': 'dhuhr', 'bn': 'যোহর', 'en': 'Dhuhr', 'icon': Icons.wb_sunny},
      {'key': 'asr', 'bn': 'আসর', 'en': 'Asr', 'icon': Icons.sunny_snowing},
      {'key': 'maghrib', 'bn': 'মাগরিব', 'en': 'Maghrib', 'icon': Icons.nights_stay_outlined},
      {'key': 'isha', 'bn': 'এশা', 'en': 'Isha', 'icon': Icons.bedtime},
    ];

    final doneCount = _status.values.where((v) => v).length;
    final pctInt = (_report.completionPercent * 100).round();
    final dateLabel = _isToday
        ? LocaleService.t("আজ • ${DateFormat('dd MMM').format(_selectedDate)}", "Today • ${DateFormat('dd MMM').format(_selectedDate)}")
        : DateFormat('EEE, dd MMM yyyy').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("দৈনিক নামাজ ট্র্যাকার", "Daily Prayer Tracker"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        actions: [
          IconButton(
            tooltip: LocaleService.t("কাজা ট্র্যাকার", "Qaza Tracker"),
            icon: const Icon(Icons.fact_check_rounded, color: AppTheme.accentGold),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QazaTrackerScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // তারিখ পরিবর্তন বার
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, color: AppTheme.primary),
                  onPressed: () => _shiftDay(-1),
                ),
                Column(
                  children: [
                    Text(
                      dateLabel,
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      LocaleService.t(
                        "আদায় হয়েছে: ${_num(doneCount)} / ৫ ওয়াক্ত",
                        "Completed: $doneCount / 5 Prayers",
                      ),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    color: _isToday ? AppTheme.textSecondary.withOpacity(0.35) : AppTheme.primary,
                  ),
                  onPressed: _isToday ? null : () => _shiftDay(1),
                ),
              ],
            ),
          ),

          // ৫ ওয়াক্তের চেক-ইন কার্ড
          ...rows.map((r) {
            final key = r['key'] as String;
            final checked = _status[key] == true;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: checked ? AppTheme.primary.withOpacity(0.16) : AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: checked ? AppTheme.primary : AppTheme.dividerColor,
                ),
              ),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (checked ? AppTheme.primary : AppTheme.accentGold).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    r['icon'] as IconData,
                    color: checked ? AppTheme.primary : AppTheme.accentGold,
                  ),
                ),
                title: Text(
                  LocaleService.isEnglish ? (r['en'] as String) : (r['bn'] as String),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  checked
                      ? LocaleService.t("আদায় সম্পন্ন — আলহামদুলিল্লাহ", "Completed — Alhamdulillah")
                      : LocaleService.t("আদায় হলে টিক দিন", "Tap to mark completed"),
                  style: GoogleFonts.hindSiliguri(
                    color: checked ? AppTheme.primary : AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                trailing: Checkbox(
                  value: checked,
                  activeColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  onChanged: (v) => _toggle(key, v ?? false),
                ),
                onTap: () => _toggle(key, !checked),
              ),
            );
          }),

          const SizedBox(height: 6),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppTheme.accentGold.withOpacity(0.55)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.playlist_add_check_rounded, color: AppTheme.accentGold),
            label: Text(
              LocaleService.t("মিস হওয়া নামাজ কাজা ট্র্যাকারে যোগ করুন", "Add Missed Prayers to Qaza Tracker"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            onPressed: _sendMissedToQaza,
          ),

          const SizedBox(height: 18),

          // ৩০ দিনের মাসিক রিপোর্ট কার্ড
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      LocaleService.t("গত ৩০ দিনের নামাজ রিপোর্ট", "Last 30 Days Prayer Report"),
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "${_num(pctInt)}%",
                      style: GoogleFonts.poppins(
                        color: AppTheme.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _report.completionPercent,
                    minHeight: 8,
                    backgroundColor: AppTheme.dividerColor,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  LocaleService.t(
                    "মোট আদায়কৃত ওয়াক্ত: ${_num(_report.totalCompleted)} / ${_num(_report.totalPossible)}",
                    "Total Completed: ${_report.totalCompleted} / ${_report.totalPossible} prayers",
                  ),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12.5),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: rows.map((r) {
                    final key = r['key'] as String;
                    final cnt = _report.perPrayerCount[key] ?? 0;
                    return Column(
                      children: [
                        Text(
                          LocaleService.isEnglish ? (r['en'] as String) : (r['bn'] as String),
                          style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          LocaleService.isEnglish ? "$cnt/30" : "${_num(cnt)}/৩০",
                          style: GoogleFonts.hindSiliguri(
                            color: cnt >= 20 ? AppTheme.primary : AppTheme.accentGold,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
