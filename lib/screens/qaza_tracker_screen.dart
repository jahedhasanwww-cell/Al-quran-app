import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/hijri_date_service.dart';
import '../services/locale_service.dart';
import '../services/qaza_tracker_service.dart';
import '../theme/app_theme.dart';

class QazaTrackerScreen extends StatefulWidget {
  const QazaTrackerScreen({super.key});

  @override
  State<QazaTrackerScreen> createState() => _QazaTrackerScreenState();
}

class _QazaTrackerScreenState extends State<QazaTrackerScreen> {
  QazaData _data = const QazaData(
    counts: {'fajr': 0, 'dhuhr': 0, 'asr': 0, 'maghrib': 0, 'isha': 0},
    totalCompleted: 0,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await QazaTrackerService.load();
    if (!mounted) return;
    setState(() => _data = d);
  }

  String _num(int v) {
    return LocaleService.isEnglish
        ? v.toString()
        : HijriDateService.toBanglaDigits(v.toString());
  }

  Future<void> _addOne(String key) async {
    HapticFeedback.lightImpact();
    final d = await QazaTrackerService.increment(key);
    if (mounted) setState(() => _data = d);
  }

  Future<void> _completeOne(String key) async {
    if ((_data.counts[key] ?? 0) <= 0) return;
    HapticFeedback.mediumImpact();
    final d = await QazaTrackerService.markCompleted(key, countAsCompleted: true);
    if (mounted) setState(() => _data = d);
  }

  void _showBulkAddDialog() {
    final daysCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LocaleService.t("একাধিক দিনের কাজা যোগ করুন", "Add Missed Days"),
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: TextField(
          controller: daysCtrl,
          keyboardType: TextInputType.number,
          style: TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            labelText: LocaleService.t("মোট দিনের সংখ্যা (যেমন: ৩০)", "Number of days (e.g. 30)"),
            labelStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(LocaleService.t("বাতিল", "Cancel"), style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
            onPressed: () async {
              final days = int.tryParse(daysCtrl.text.trim()) ?? 0;
              Navigator.pop(ctx);
              if (days > 0) {
                final d = await QazaTrackerService.addBulkDays(days);
                if (mounted) setState(() => _data = d);
              }
            },
            child: Text(LocaleService.t("যোগ করুন", "Add"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmReset() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LocaleService.t("হিসাব রিসেট করুন?", "Reset Qaza Records?"),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
        ),
        content: Text(
          LocaleService.t("সব ওয়াক্তের কাজা হিসাব শূন্য হয়ে যাবে।", "All Qaza prayer counts will be reset to zero."),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(LocaleService.t("না", "No"), style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final d = await QazaTrackerService.resetAll();
              if (mounted) setState(() => _data = d);
            },
            child: Text(LocaleService.t("রিসেট", "Reset"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      {'key': 'fajr', 'bn': 'ফজর', 'en': 'Fajr', 'icon': Icons.wb_twilight},
      {'key': 'dhuhr', 'bn': 'যোহর', 'en': 'Dhuhr', 'icon': Icons.wb_sunny},
      {'key': 'asr', 'bn': 'আসর', 'en': 'Asr', 'icon': Icons.sunny_snowing},
      {'key': 'maghrib', 'bn': 'মাগরিব', 'en': 'Maghrib', 'icon': Icons.nights_stay_outlined},
      {'key': 'isha', 'bn': 'এশা', 'en': 'Isha', 'icon': Icons.bedtime},
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("কাজা নামাজ ট্র্যাকার", "Qaza Namaz Tracker"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded, color: AppTheme.accentGold),
            tooltip: LocaleService.t("একাধিক দিন যোগ করুন", "Add Bulk Days"),
            onPressed: _showBulkAddDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: LocaleService.t("রিসেট", "Reset"),
            onPressed: _confirmReset,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // সামারি কার্ড
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primary.withOpacity(0.88), const Color(0xFF065F46)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleService.t("মোট বাকি কাজা", "Total Qaza Remaining"),
                        style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 12.5),
                      ),
                      Text(
                        _num(_data.totalRemaining),
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 50, color: Colors.white24),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        LocaleService.t("আদায়কৃত কাজা", "Qaza Completed"),
                        style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 12.5),
                      ),
                      Text(
                        _num(_data.totalCompleted),
                        style: GoogleFonts.poppins(
                          color: AppTheme.accentGold,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // কুইক "+১ দিন" বাটন
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.accentGold.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.accentGold, size: 20),
              label: Text(
                LocaleService.t("+১ পূর্ণ দিনের কাজা যোগ করুন (৫ ওয়াক্ত)", "+1 Full Day Missed (All 5 Prayers)"),
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.accentGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              onPressed: () async {
                HapticFeedback.lightImpact();
                final d = await QazaTrackerService.addBulkDays(1);
                if (mounted) setState(() => _data = d);
              },
            ),
          ),

          // ৫ ওয়াক্তের কার্ড
          ...rows.map((r) {
            final key = r['key'] as String;
            final count = _data.counts[key] ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: count > 0
                      ? AppTheme.accentGold.withOpacity(0.3)
                      : Colors.white.withOpacity(0.06),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(r['icon'] as IconData, color: AppTheme.accentGold, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleService.isEnglish ? (r['en'] as String) : (r['bn'] as String),
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "${LocaleService.t('বাকি', 'Remaining')}: ${_num(count)}",
                          style: GoogleFonts.hindSiliguri(
                            color: count > 0 ? AppTheme.accentGold : AppTheme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // "-" শোধ বাটন
                  IconButton(
                    tooltip: LocaleService.t("১ ওয়াক্ত শোধ করুন", "Mark 1 Completed"),
                    style: IconButton.styleFrom(
                      backgroundColor: count > 0 ? AppTheme.primary.withOpacity(0.2) : Colors.white10,
                    ),
                    icon: Icon(
                      Icons.remove_rounded,
                      color: count > 0 ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                    onPressed: count > 0 ? () => _completeOne(key) : null,
                  ),
                  const SizedBox(width: 6),
                  // "+" কাজা যোগ বাটন
                  IconButton(
                    tooltip: LocaleService.t("১ ওয়াক্ত কাজা যোগ করুন", "Add 1 Missed"),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.accentGold.withOpacity(0.18),
                    ),
                    icon: const Icon(Icons.add_rounded, color: AppTheme.accentGold),
                    onPressed: () => _addOne(key),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
