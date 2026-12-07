import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/khatam_planner_service.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class KhatamPlannerScreen extends StatefulWidget {
  const KhatamPlannerScreen({super.key});

  @override
  State<KhatamPlannerScreen> createState() => _KhatamPlannerScreenState();
}

class _KhatamPlannerScreenState extends State<KhatamPlannerScreen> {
  KhatamPlanState? _state;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await KhatamPlannerService.load();
    if (!mounted) return;
    setState(() => _state = s);
  }

  void _showCustomDaysDialog() {
    final ctrl = TextEditingController(text: "${_state?.targetDays ?? 30}");
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LocaleService.t("কত দিনে খতম করতে চান?", "Target Days to Complete"),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            labelText: LocaleService.t("দিন সংখ্যা (যেমন: ৩০, ৬০)", "Days (e.g. 30, 60)"),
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
              final d = int.tryParse(ctrl.text.trim()) ?? 30;
              Navigator.pop(ctx);
              final s = await KhatamPlannerService.setTargetDays(d);
              if (mounted) setState(() => _state = s);
            },
            child: Text(LocaleService.t("সেট করুন", "Set"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickReminderTime() async {
    final cur = _state;
    if (cur == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur.reminderHour, minute: cur.reminderMinute),
    );
    if (picked != null) {
      final s = await KhatamPlannerService.setReminder(
        enabled: true,
        hour: picked.hour,
        minute: picked.minute,
      );
      if (mounted) setState(() => _state = s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: Text(LocaleService.t("কুরআন খতম প্ল্যানার", "Quran Khatam Planner"))),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    final pctStr = (s.progressPercent * 100).toStringAsFixed(1);
    final remTime = TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute).format(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("কুরআন খতম প্ল্যানার", "Quran Khatam Planner"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: LocaleService.t("রিসেট", "Reset"),
            onPressed: () async {
              final next = await KhatamPlannerService.resetPlan();
              if (mounted) setState(() => _state = next);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // প্রোগ্রেস কার্ড
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary.withOpacity(0.9), const Color(0xFF065F46)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        LocaleService.t("খতম অগ্রগতি", "Khatam Progress"),
                        style: GoogleFonts.hindSiliguri(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "$pctStr%",
                        style: GoogleFonts.poppins(
                          color: AppTheme.accentGold,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: s.progressPercent,
                      minHeight: 10,
                      backgroundColor: Colors.black26,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentGold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        LocaleService.t("পড়া হয়েছে: ${s.completedPages} / ৬০৪ পেজ", "Read: ${s.completedPages} / 604 pages"),
                        style: GoogleFonts.hindSiliguri(color: Colors.white, fontSize: 13),
                      ),
                      Text(
                        LocaleService.t("শুরু: ${s.startDate}", "Start: ${s.startDate}"),
                        style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // দৈনিক লক্ষ্য ও হিসাব
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        LocaleService.t("টার্গেট: ${s.targetDays} দিনে খতম", "Goal: Complete in ${s.targetDays} days"),
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: _showCustomDaysDialog,
                        child: Text(
                          LocaleService.t("পরিবর্তন", "Custom"),
                          style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [15, 30, 45, 60, 90].map((d) {
                      final sel = s.targetDays == d;
                      return ChoiceChip(
                        selected: sel,
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.subtleSurface,
                        label: Text(
                          LocaleService.t("$d দিন", "${d}d"),
                          style: GoogleFonts.hindSiliguri(
                            color: sel ? Colors.white : AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                        onSelected: (_) async {
                          final next = await KhatamPlannerService.setTargetDays(d);
                          if (mounted) setState(() => _state = next);
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(height: 22),
                  Text(
                    LocaleService.t(
                      "দৈনিক লক্ষ্য: ${s.dailyTargetExact.toStringAsFixed(1)} পেজ (~${s.dailyTargetPages} পেজ / ${s.dailyTargetAyahs} আয়াত)",
                      "Daily Target: ${s.dailyTargetExact.toStringAsFixed(1)} pages (~${s.dailyTargetPages} pages / ${s.dailyTargetAyahs} ayahs)",
                    ),
                    style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.todayRemainingPages > 0
                        ? LocaleService.t(
                            "আজকের পড়া বাকি আছে: ${s.todayRemainingPages} পেজ (আজ পড়া হয়েছে: ${s.todayReadPages} পেজ)",
                            "Remaining today: ${s.todayRemainingPages} pages (Read today: ${s.todayReadPages} pages)",
                          )
                        : LocaleService.t(
                            "মাশাআল্লাহ! আজকের লক্ষ্য সম্পন্ন হয়েছে।",
                            "MashaAllah! Today's reading goal is complete!",
                          ),
                    style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // আজকের পড়া পেজ আপডেট বাটন
            Text(
              LocaleService.t("আজকের পড়া পেজ যোগ করুন", "Log Pages Read"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _pageBtn("-1", -1, isSecondary: true),
                const SizedBox(width: 8),
                _pageBtn("+1", 1),
                const SizedBox(width: 8),
                _pageBtn("+5", 5),
                const SizedBox(width: 8),
                _pageBtn("+10", 10),
                const SizedBox(width: 8),
                _pageBtn("+20", 20),
              ],
            ),

            const SizedBox(height: 18),

            // দৈনিক রিমাইন্ডার নোটিফিকেশন কার্ড
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_rounded, color: AppTheme.accentGold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleService.t("দৈনিক খতম রিমাইন্ডার", "Daily Khatam Reminder"),
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                        InkWell(
                          onTap: _pickReminderTime,
                          child: Text(
                            "${LocaleService.t('সময়', 'Time')}: $remTime (${LocaleService.t('বদলান', 'Change')})",
                            style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: s.reminderEnabled,
                    activeColor: AppTheme.primary,
                    onChanged: (val) async {
                      final next = await KhatamPlannerService.setReminder(enabled: val);
                      if (mounted) setState(() => _state = next);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageBtn(String label, int delta, {bool isSecondary = false}) {
    return Expanded(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isSecondary ? AppTheme.subtleSurface : AppTheme.primary,
          foregroundColor: isSecondary ? AppTheme.textPrimary : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: () async {
          final next = await KhatamPlannerService.addPages(delta);
          if (mounted) setState(() => _state = next);
        },
        child: Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
      ),
    );
  }
}
