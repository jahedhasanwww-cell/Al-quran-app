import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/locale_service.dart';
import '../services/reading_tracker_service.dart';
import '../theme/app_theme.dart';
import 'asma_ul_husna_screen.dart';
import 'bookmarks_screen.dart';
import 'daily_prayer_tracker_screen.dart';
import 'dua_hadith_screen.dart';
import 'islamic_quiz_screen.dart';
import 'khatam_planner_screen.dart';
import 'nearest_mosque_screen.dart';
import 'qaza_tracker_screen.dart';
import 'quran_audio_screen.dart';
import 'seerah_timeline_screen.dart';
import 'namaz_shikkha_screen.dart';
import 'zakat_calculator_screen.dart';

class _ExploreItem {
  final String title;
  final IconData icon;
  final Color color;
  final WidgetBuilder builder;

  const _ExploreItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.builder,
  });
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  ReadingStats _stats = const ReadingStats(
    todaySeconds: 0,
    totalSeconds: 0,
    startDate: "--/--/----",
    currentStreak: 0,
    last7Days: [],
  );

  @override
  void initState() {
    super.initState();
    _loadStats();
    ReadingTrackerService.statsChanged.addListener(_loadStats);
  }

  @override
  void dispose() {
    ReadingTrackerService.statsChanged.removeListener(_loadStats);
    super.dispose();
  }

  Future<void> _loadStats() async {
    final s = await ReadingTrackerService.getStats();
    if (!mounted) return;
    setState(() => _stats = s);
  }

  List<_ExploreItem> _buildItems() {
    return [
      _ExploreItem(
        title: LocaleService.t("আমার বুকমার্ক", "My Bookmarks"),
        icon: Icons.bookmarks_rounded,
        color: AppTheme.accentGold,
        builder: (_) => const BookmarksScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("দোয়া ও হাদিস", "Dua & Hadith"),
        icon: Icons.menu_book_outlined,
        color: const Color(0xFFFBBF24),
        builder: (_) => const DuaHadithScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("নামাজ শিক্ষা", "Namaz Shikkha"),
        icon: Icons.school_rounded,
        color: AppTheme.primary,
        builder: (_) => const NamazShikkhaScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("যাকাত", "Zakat"),
        icon: Icons.calculate_rounded,
        color: const Color(0xFF2DD4BF),
        builder: (_) => const ZakatCalculatorScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("আল্লাহর ৯৯ নাম", "99 Names"),
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFFA78BFA),
        builder: (_) => const AsmaUlHusnaScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("কুরআন অডিও", "Quran Audio"),
        icon: Icons.headphones_rounded,
        color: const Color(0xFFFB7185),
        builder: (_) => const QuranAudioScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("নবীজীর জীবনী", "Seerah Timeline"),
        icon: Icons.timeline_rounded,
        color: const Color(0xFFF59E0B),
        builder: (_) => const SeerahTimelineScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("ইসলামিক কুইজ", "Islamic Quiz"),
        icon: Icons.quiz_rounded,
        color: const Color(0xFFEC4899),
        builder: (_) => const IslamicQuizScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("খতম প্ল্যানার", "Khatam Planner"),
        icon: Icons.track_changes_rounded,
        color: const Color(0xFF14B8A6),
        builder: (_) => const KhatamPlannerScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("নামাজ ট্র্যাকার", "Prayer Tracker"),
        icon: Icons.task_alt_rounded,
        color: const Color(0xFF10B981),
        builder: (_) => const DailyPrayerTrackerScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("কাজা ট্র্যাকার", "Qaza Tracker"),
        icon: Icons.fact_check_rounded,
        color: const Color(0xFFF97316),
        builder: (_) => const QazaTrackerScreen(),
      ),
      _ExploreItem(
        title: LocaleService.t("নিকটস্থ মসজিদ", "Nearest Mosque"),
        icon: Icons.mosque_rounded,
        color: const Color(0xFF60A5FA),
        builder: (_) => const NearestMosqueScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _buildItems();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("এক্সপ্লোর", "Explore"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 21),
        ),
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Explore Features Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.98,
                ),
                itemBuilder: (context, idx) {
                  final item = items[idx];
                  return Container(
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: item.color.withOpacity(0.28)),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: item.builder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: item.color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(item.icon, color: item.color, size: 22),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.hindSiliguri(
                                  color: AppTheme.textPrimary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 18),

              // ৪. রিডিং স্ট্রিক কার্ড (Duolingo-style Reading Streak)
              _buildReadingStreakCard(),

              const SizedBox(height: 14),

              // ২০. ডেইলি গোল ও মাইলস্টোন ব্যাজ (৭ দিন, ৩০ দিন, ১০০ দিন)
              _buildDailyGoalAndBadgesCard(),

              const SizedBox(height: 14),

              // ৪. রিডিং স্ট্যাটস বার-চার্ট (7-Day Bar Chart + Total Reading Time)
              _buildReadingChartCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReadingStreakCard() {
    final streak = _stats.currentStreak;
    final String headline = streak > 0
        ? LocaleService.t(
            "আপনি টানা $streak দিন কুরআন পড়েছেন!",
            "You've read Quran $streak days in a row!",
          )
        : LocaleService.t(
            "আজ কুরআন পড়ে স্ট্রিক শুরু করুন!",
            "Read Quran today to start your streak!",
          );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFF59E0B).withOpacity(0.18),
            AppTheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.accentGold.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFF59E0B),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleService.t("রিডিং স্ট্রিক", "Reading Streak"),
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.accentGold,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      headline,
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_stats.last7Days.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _stats.last7Days.map((day) {
                return Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: day.hasRead
                            ? AppTheme.primary
                            : Colors.white.withOpacity(0.08),
                        border: day.isToday
                            ? Border.all(color: AppTheme.accentGold, width: 1.5)
                            : null,
                      ),
                      child: Icon(
                        day.hasRead ? Icons.check_rounded : Icons.circle,
                        size: day.hasRead ? 16 : 6,
                        color: day.hasRead ? Colors.white : Colors.white24,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      LocaleService.isEnglish ? day.labelEn : day.labelBn,
                      style: GoogleFonts.hindSiliguri(
                        color: day.isToday ? AppTheme.accentGold : AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: day.isToday ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _showDailyGoalPicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LocaleService.t("দৈনিক তিলাওয়াত লক্ষ্য", "Daily Reading Goal"),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [5, 10, 15, 20, 30, 45, 60].map((m) {
            final sel = _stats.dailyGoalMinutes == m;
            return ChoiceChip(
              selected: sel,
              selectedColor: AppTheme.primary,
              backgroundColor: AppTheme.subtleSurface,
              label: Text(
                LocaleService.t("$m মিনিট", "$m min"),
                style: GoogleFonts.hindSiliguri(
                  color: sel ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onSelected: (_) async {
                Navigator.pop(ctx);
                await ReadingTrackerService.setDailyGoalMinutes(m);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDailyGoalAndBadgesCard() {
    final int todayMins = _stats.todaySeconds ~/ 60;
    final int goalMins = _stats.dailyGoalMinutes;
    final double goalPct = _stats.dailyGoalProgress;
    final int best = _stats.maxStreakForBadges;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService.t("ডেইলি গোল ও ব্যাজ", "Daily Goal & Badges"),
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: _showDailyGoalPicker,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                ),
                child: Text(
                  LocaleService.t("লক্ষ্য: $goalMins মি.", "Goal: ${goalMins}m"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService.t("আজকের অগ্রগতি: $todayMins / $goalMins মিনিট", "Today: $todayMins / $goalMins min"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12.5),
              ),
              Text(
                "${(goalPct * 100).round()}%",
                style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: goalPct,
              minHeight: 7,
              backgroundColor: AppTheme.dividerColor,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildBadgeItem(
                  days: 7,
                  unlocked: best >= 7,
                  title: LocaleService.t("৭ দিন", "7 Days"),
                  subtitle: LocaleService.t("নিয়মিত পাঠক", "Weekly Star"),
                  icon: Icons.military_tech_rounded,
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildBadgeItem(
                  days: 30,
                  unlocked: best >= 30,
                  title: LocaleService.t("৩০ দিন", "30 Days"),
                  subtitle: LocaleService.t("মাসের সেরা", "Monthly Pro"),
                  icon: Icons.workspace_premium_rounded,
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildBadgeItem(
                  days: 100,
                  unlocked: best >= 100,
                  title: LocaleService.t("১০০ দিন", "100 Days"),
                  subtitle: LocaleService.t("কুরআন প্রেমী", "100d Legend"),
                  icon: Icons.emoji_events_rounded,
                  color: const Color(0xFFA78BFA),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeItem({
    required int days,
    required bool unlocked,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final activeColor = unlocked ? color : AppTheme.textSecondary.withOpacity(0.45);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: unlocked ? color.withOpacity(0.14) : AppTheme.subtleSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: unlocked ? color.withOpacity(0.6) : AppTheme.dividerColor,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: activeColor, size: 30),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.hindSiliguri(
              color: unlocked ? AppTheme.textPrimary : AppTheme.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
          Text(
            unlocked ? subtitle : LocaleService.t("লক করা", "Locked"),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.hindSiliguri(
              color: unlocked ? color : AppTheme.textSecondary,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadingChartCard() {
    final bool hasRealData = _stats.last7Days.any((d) => d.minutes > 0);
    const List<int> sampleMins = [10, 15, 8, 20, 12, 18, 14];
    final days = _stats.last7Days;
    int maxMin = 20;
    if (hasRealData) {
      maxMin = 10;
      for (final d in days) {
        if (d.minutes > maxMin) maxMin = d.minutes;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LocaleService.t("রিডিং স্ট্যাটস চার্ট (৭ দিন)", "Reading Stats Chart (7 Days)"),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "${LocaleService.t('মোট তিলাওয়াত', 'Total Reading Time')}: ${ReadingTrackerService.formatReadingDuration(_stats.totalSeconds)}",
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Icon(Icons.bar_chart_rounded, color: AppTheme.primary, size: 26),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(days.length, (idx) {
                final day = days[idx];
                final int mins = hasRealData ? day.minutes : sampleMins[idx % sampleMins.length];
                final double ratio = maxMin > 0 ? (mins / maxMin).clamp(0.0, 1.0) : 0.0;
                final double barHeight = mins > 0 ? (ratio * 84).clamp(10.0, 84.0) : 6.0;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      mins > 0 ? "${mins}m" : "",
                      style: GoogleFonts.poppins(
                        color: hasRealData ? AppTheme.textSecondary : AppTheme.textSecondary.withOpacity(0.5),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      width: 22,
                      height: barHeight,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: !hasRealData
                              ? [AppTheme.primary.withOpacity(0.35), const Color(0xFF065F46).withOpacity(0.25)]
                              : (day.isToday
                                  ? [AppTheme.accentGold, AppTheme.primary]
                                  : (mins > 0
                                      ? [AppTheme.primary, const Color(0xFF065F46)]
                                      : [Colors.white12, Colors.white12])),
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      LocaleService.isEnglish ? day.labelEn : day.labelBn,
                      style: GoogleFonts.hindSiliguri(
                        color: day.isToday ? AppTheme.accentGold : AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: day.isToday ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
