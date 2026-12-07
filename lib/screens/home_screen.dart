import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import '../services/location_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../services/arabic_font_service.dart';
import '../services/contextual_dua_service.dart';
import '../services/hijri_date_service.dart';
import '../services/locale_service.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_settings_service.dart';
import '../services/prayer_widget_service.dart';
import '../services/reading_tracker_service.dart';
import '../services/ramadan_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import 'surah_list_screen.dart';
import 'qibla_compass_screen.dart';
import 'holidays_screen.dart';
import 'tasbih_screen.dart';
import 'ayah_quote_generator_screen.dart';
import 'global_search_screen.dart';
import 'ramadan_calendar_screen.dart';
import '../widgets/ramadan_special_card.dart';
import '../data/verse_of_day_data.dart';

class _HomeFolderItem {
  final String title;
  final IconData icon;
  final Color accentColor;
  final WidgetBuilder screenBuilder;

  const _HomeFolderItem({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.screenBuilder,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _prayerTimer;
  PrayerTimes? _prayerTimes;
  bool _isRamadan = false;
  double _lat = 16.9667;
  double _lng = 42.8333;
  ContextualDuaInfo? _contextualDua;
  bool _contextualDismissed = false;
  DailyVerse? _shuffledVerse;
  bool _isShufflingVerse = false;
  String _currentPrayerName = "";
  String _remainingText = "";
  String _nextPrayerName = "--";
  String _nextPrayerTimeStr = "--:--";

  ReadingStats _stats = const ReadingStats(
    todaySeconds: 0,
    totalSeconds: 0,
    startDate: "--/--/----",
  );

  @override
  void initState() {
    super.initState();
    // ০ মিলিসেকেন্ডে তাৎক্ষণিক নামাজের সময় লোড (কোনো "লোড হচ্ছে..." দেখাবে না!)
    _initInstantPrayerTimes();
    _loadStats();
    _loadPrayerTimes();
    LocaleService.langNotifier.addListener(_onLangChanged);
    ReadingTrackerService.statsChanged.addListener(_loadStats);
    PrayerSettingsService.settingsChanged.addListener(_loadPrayerTimes);
    HijriDateService.offsetNotifier.addListener(_onHijriOffsetChanged);
    _prayerTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _updatePrayerStatus();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkForUpdate(context);
    });
  }

  void _onHijriOffsetChanged() {
    if (!mounted) return;
    setState(() {
      _isRamadan = HijriDateService.fromGregorian(DateTime.now()).month == 9;
    });
    if (_prayerTimes != null) {
      PrayerWidgetService.updateWidget(_prayerTimes!);
    }
  }

  void _onLangChanged() {
    _updatePrayerStatus();
    if (_prayerTimes != null) {
      PrayerWidgetService.updateWidget(_prayerTimes!);
      PrayerNotificationService.scheduleAllPrayers(_prayerTimes!);
      PrayerNotificationService.scheduleRamadanNotifications(_prayerTimes!, isRamadan: _isRamadan);
    }
  }

  @override
  void dispose() {
    LocaleService.langNotifier.removeListener(_onLangChanged);
    ReadingTrackerService.statsChanged.removeListener(_loadStats);
    PrayerSettingsService.settingsChanged.removeListener(_loadPrayerTimes);
    HijriDateService.offsetNotifier.removeListener(_onHijriOffsetChanged);
    _prayerTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final s = await ReadingTrackerService.getStats();
    if (!mounted) return;
    setState(() {
      _stats = s;
    });
  }

  void _initInstantPrayerTimes() {
    _lat = PrayerSettingsService.cachedLat;
    _lng = PrayerSettingsService.cachedLng;
    final coordinates = Coordinates(_lat, _lng);
    final params = PrayerSettingsService.getCalculationParameters();
    _prayerTimes = PrayerTimes.today(coordinates, params);
    _isRamadan = HijriDateService.fromGregorian(DateTime.now()).month == 9;
    _computePrayerStatusValues(_prayerTimes!);
  }

  Future<void> _loadPrayerTimes() async {
    // ১. প্রথমেই ক্যাশ লোকেশন দিয়ে তাৎক্ষণিক রিক্যালকুলেট (মাযহাব/মেথড বদলালে সাথে সাথে আপডেট)
    _lat = PrayerSettingsService.cachedLat;
    _lng = PrayerSettingsService.cachedLng;
    final cachedTimes = PrayerTimes.today(
      Coordinates(_lat, _lng),
      PrayerSettingsService.getCalculationParameters(),
    );
    if (mounted) {
      setState(() {
        _prayerTimes = cachedTimes;
      });
      _updatePrayerStatus();
    }

    // ২. ব্যাকগ্রাউন্ডে নতুন লোকেশন আপডেট (কার্ড ব্লক না করেই!)
    final loc = await LocationService.resolveLocation();
    final double lat = loc.lat;
    final double lng = loc.lng;

    final coordinates = Coordinates(lat, lng);
    final params = PrayerSettingsService.getCalculationParameters();
    final todayTimes = PrayerTimes.today(coordinates, params);

    if (mounted) {
      setState(() {
        _lat = lat;
        _lng = lng;
        _prayerTimes = todayTimes;
      });
      _updatePrayerStatus();
    }

    // ৩. উইজেট ও এক্স্যাক্ট আজান নোটিফিকেশন সিঙ্ক
    await PrayerWidgetService.updateWidget(todayTimes);
    await PrayerNotificationService.scheduleAllPrayers(todayTimes);

    // ৪. রমজান স্ট্যাটাস ও কন্টেক্সটুয়াল দোয়া ব্যাকগ্রাউন্ডে চেক
    final isRamadan = await RamadanService.checkIsRamadan();
    await PrayerNotificationService.scheduleRamadanNotifications(
      todayTimes,
      isRamadan: isRamadan,
    );
    final ctxDua = await ContextualDuaService.detect(lat: lat, lng: lng);

    if (!mounted) return;
    setState(() {
      _contextualDua = ctxDua;
      _isRamadan = isRamadan;
    });
  }

  void _computePrayerStatusValues(PrayerTimes pt) {
    final now = DateTime.now();
    final current = pt.currentPrayer();
    final next = pt.nextPrayer();

    String curName = _prayerNameLocalized(current);
    String nxtName = _prayerNameLocalized(next);
    DateTime? nextTime = pt.timeForPrayer(next);

    if (next == Prayer.none || nextTime == null) {
      nxtName = LocaleService.t("ফজর", "Fajr");
      nextTime = pt.fajr.add(const Duration(days: 1));
    }

    final diff = nextTime.difference(now);
    final int totalMins = diff.inMinutes.clamp(0, 1440);
    final int hrs = totalMins ~/ 60;
    final int mins = totalMins % 60;

    final String remStr;
    if (LocaleService.isEnglish) {
      remStr = hrs > 0 ? "$hrs hr $mins min left" : "$mins min left";
    } else {
      remStr = hrs > 0 ? "$hrs ঘণ্টা $mins মিনিট বাকি" : "$mins মিনিট বাকি";
    }

    _currentPrayerName = current == Prayer.none
        ? LocaleService.t("নফল / তাহাজ্জুদ", "Nafl / Tahajjud")
        : curName;
    _remainingText = remStr;
    _nextPrayerName = nxtName;
    _nextPrayerTimeStr = LocaleService.formatPrayerTime(nextTime);
  }

  void _updatePrayerStatus() {
    final pt = _prayerTimes;
    if (pt == null || !mounted) return;
    setState(() {
      _computePrayerStatusValues(pt);
    });
  }

  String _prayerNameLocalized(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return LocaleService.t("ফজর", "Fajr");
      case Prayer.sunrise:
        return LocaleService.t("সূর্যোদয়", "Sunrise");
      case Prayer.dhuhr:
        return LocaleService.t("যোহর", "Dhuhr");
      case Prayer.asr:
        return LocaleService.t("আসর", "Asr");
      case Prayer.maghrib:
        return LocaleService.t("মাগরিব", "Maghrib");
      case Prayer.isha:
        return LocaleService.t("এশা", "Isha");
      case Prayer.none:
        return LocaleService.t("এশা", "Isha");
    }
  }

  List<_HomeFolderItem> _buildMainFolders() {
    return [
      _HomeFolderItem(
        title: LocaleService.t("কুরআন মাজীদ", "Quran Majeed"),
        icon: Icons.menu_book_rounded,
        accentColor: AppTheme.primary,
        screenBuilder: (_) => const SurahListScreen(isHifzMode: false),
      ),
      _HomeFolderItem(
        title: LocaleService.t("হিফজ কুরআন", "Hifz Quran"),
        icon: Icons.auto_stories_rounded,
        accentColor: AppTheme.accentGold,
        screenBuilder: (_) => const SurahListScreen(isHifzMode: true),
      ),
      _HomeFolderItem(
        title: LocaleService.t("ছুটি ও দিবস", "Holidays"),
        icon: Icons.calendar_month_rounded,
        accentColor: const Color(0xFFA78BFA),
        screenBuilder: (_) => const HolidaysScreen(),
      ),
      _HomeFolderItem(
        title: LocaleService.t("তাসবীহ", "Tasbih"),
        icon: Icons.workspaces_rounded,
        accentColor: const Color(0xFF34D399),
        screenBuilder: (_) => const TasbihScreen(),
      ),
      _HomeFolderItem(
        title: LocaleService.t("কিবলা কম্পাস", "Qibla Compass"),
        icon: Icons.explore_rounded,
        accentColor: const Color(0xFF38BDF8),
        screenBuilder: (_) => const QiblaCompassScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final folders = _buildMainFolders();
    final now = DateTime.now();
    final hijriStr = HijriDateService.formatHijriFull(now);
    final gregStr = HijriDateService.formatGregorianFull(now);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("আল-কুরআন", "Al-Quran"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 21),
        ),
        actions: [
          // ১৬. গ্লোবাল সার্চ আইকন
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: LocaleService.t("গ্লোবাল সার্চ", "Global Search"),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
              );
            },
          ),
          // দ্রুত ভাষা পরিবর্তনের টগল বাটন (বাংলা / EN)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () {
                LocaleService.setLanguage(LocaleService.isEnglish ? 'bn' : 'en');
              },
              style: TextButton.styleFrom(
                backgroundColor: AppTheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: AppTheme.primary.withOpacity(0.4)),
                ),
              ),
              child: Text(
                LocaleService.isEnglish ? "বাংলা" : "EN",
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),

        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ৬. হিজরি ক্যালেন্ডার ও আজকের ইংরেজি তারিখ কার্ড
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.nights_stay_rounded, color: AppTheme.accentGold, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hijriStr,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          gregStr,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: LocaleService.t("রমজান ৩০ দিনের ক্যালেন্ডার", "Ramadan 30-Day Calendar"),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RamadanCalendarScreen(lat: _lat, lng: _lng),
                        ),
                      );
                    },
                    icon: const Icon(Icons.calendar_month_rounded, color: AppTheme.accentGold, size: 22),
                  ),
                ],
              ),
            ),

            // বর্তমান নামাজ + কত মিনিট বাকি + পরবর্তী নামাজ কার্ড
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withOpacity(0.92),
                    const Color(0xFF065F46),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleService.t("বর্তমান ওয়াক্ত", "Current Prayer"),
                          style: GoogleFonts.hindSiliguri(color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _currentPrayerName.isEmpty
                              ? LocaleService.t("লোড হচ্ছে...", "Loading...")
                              : _currentPrayerName,
                          style: GoogleFonts.hindSiliguri(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.42),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withOpacity(0.32)),
                          ),
                          child: Text(
                            _remainingText.isEmpty
                                ? LocaleService.t("-- মিনিট বাকি", "-- min left")
                                : _remainingText,
                            style: GoogleFonts.hindSiliguri(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 58,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          LocaleService.t("পরবর্তী নামাজ", "Next Prayer"),
                          style: GoogleFonts.hindSiliguri(color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _nextPrayerName,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _nextPrayerTimeStr,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // রমজান স্পেশাল সেকশন (হিজরি ৯ম মাস অথবা Firebase ফ্ল্যাগে অটোমেটিক দেখাবে)
            if (_isRamadan && _prayerTimes != null) ...[
              const SizedBox(height: 14),
              RamadanSpecialCard(
                prayerTimes: _prayerTimes!,
                onOpenCalendar: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RamadanCalendarScreen(lat: _lat, lng: _lng),
                    ),
                  );
                },
              ),
            ] else
              const SizedBox.shrink(),

            // ৩. তাহাজ্জুদ ও নফল নামাজের সংক্ষিপ্ত সময়সূচি (সেটিংস টগল অন থাকলে দেখাবে)
            if (PrayerSettingsService.showNawafil && _prayerTimes != null) ...[
              const SizedBox(height: 12),
              _buildHomeNawafilStrip(_prayerTimes!),
            ],

            const SizedBox(height: 18),

            // ২২-খ. কন্টেক্সটুয়াল দোয়া (বৃষ্টি / বজ্রপাত / ঝড় / ভ্রমণ শনাক্ত হলে দেখাবে)
            if (_contextualDua != null && !_contextualDismissed) ...[
              _buildContextualDuaCard(_contextualDua!),
              const SizedBox(height: 14),
            ],

            // হোম পেজের ৫টি মূল ফোল্ডার
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: folders.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                return _buildCompactFolderCard(context, folders[index]);
              },
            ),

            const SizedBox(height: 22),

            // তিলাওয়াত পরিসংখ্যান ও অর্জিত ব্যাজ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  LocaleService.t("আমার তিলাওয়াত পরিসংখ্যান", "My Reading Stats"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_stats.maxStreakForBadges >= 7)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.accentGold.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.workspace_premium_rounded, color: AppTheme.accentGold, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          _stats.maxStreakForBadges >= 100
                              ? LocaleService.t("১০০ দিন ব্যাজ", "100d Badge")
                              : (_stats.maxStreakForBadges >= 30
                                  ? LocaleService.t("৩০ দিন ব্যাজ", "30d Badge")
                                  : LocaleService.t("৭ দিন ব্যাজ", "7d Badge")),
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: LocaleService.t("আজকের তিলাওয়াত", "Today"),
                    value: ReadingTrackerService.formatReadingDuration(_stats.todaySeconds),
                    icon: Icons.today_rounded,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatCard(
                    title: LocaleService.t("শুরুর তারিখ", "Started On"),
                    value: _stats.startDate,
                    icon: Icons.flag_rounded,
                    color: AppTheme.accentGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildStatCard(
              title: LocaleService.t("এ পর্যন্ত মোট কুরআন তিলাওয়াত", "Total Quran Reading Time"),
              value: ReadingTrackerService.formatReadingDuration(_stats.totalSeconds),
              icon: Icons.timer_rounded,
              color: const Color(0xFF38BDF8),
              isFullWidth: true,
            ),

            const SizedBox(height: 18),

            // ২. আয়াত অব দ্য ডে (Verse of the Day)
            _buildVerseOfDayCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactFolderCard(BuildContext ctx, _HomeFolderItem folder, {bool popFirst = false}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: folder.accentColor.withOpacity(0.28), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            if (popFirst) Navigator.pop(ctx);
            await Navigator.push(
              context,
              MaterialPageRoute(builder: folder.screenBuilder),
            );
            _loadStats();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: folder.accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(folder.icon, color: folder.accentColor, size: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  folder.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeNawafilStrip(PrayerTimes pt) {
    final nawafil = PrayerSettingsService.computeNawafilTimes(pt);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accentGold.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text(
                  LocaleService.t("তাহাজ্জুদ", "Tahajjud"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11),
                ),
                Text(
                  LocaleService.formatPrayerTime(nawafil.tahajjudStart),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.accentGold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: Colors.white12),
          Expanded(
            child: Column(
              children: [
                Text(
                  LocaleService.t("ইশরাক", "Ishraq"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11),
                ),
                Text(
                  LocaleService.formatPrayerTime(nawafil.ishraqStart),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: Colors.white12),
          Expanded(
            child: Column(
              children: [
                Text(
                  LocaleService.t("চাশত", "Chasht"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11),
                ),
                Text(
                  LocaleService.formatPrayerTime(nawafil.chashtStart),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shuffleRandomAyah() async {
    if (_isShufflingVerse) return;
    setState(() => _isShufflingVerse = true);

    try {
      final int randomGlobalAyah = Random().nextInt(6236) + 1;
      final uri = Uri.parse(
        'https://api.alquran.cloud/v1/ayah/$randomGlobalAyah/editions/quran-uthmani,bn.bengali,en.asad',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body)['data'];
        final arObj = data[0] as Map<String, dynamic>;
        final bnObj = data[1] as Map<String, dynamic>;
        final enObj = data[2] as Map<String, dynamic>;
        final surahObj = arObj['surah'] as Map<String, dynamic>;
        final int surahNum = (surahObj['number'] as num).toInt();
        final String surahEn = (surahObj['englishName'] ?? 'Surah $surahNum').toString();
        final int ayahInSurah = (arObj['numberInSurah'] as num).toInt();

        if (mounted) {
          setState(() {
            _shuffledVerse = DailyVerse(
              arabic: (arObj['text'] ?? '').toString().trim(),
              refBn: "$surahEn ($surahNum:$ayahInSurah)",
              refEn: "$surahEn ($surahNum:$ayahInSurah)",
              translationBn: (bnObj['text'] ?? '').toString().trim(),
              translationEn: (enObj['text'] ?? '').toString().trim(),
              tafsirBn: "",
              tafsirEn: "",
            );
            _isShufflingVerse = false;
          });
          return;
        }
      }
    } catch (_) {}

    // Offline fallback: shuffle from local dailyVerses
    if (mounted) {
      final local = dailyVerses[Random().nextInt(dailyVerses.length)];
      setState(() {
        _shuffledVerse = local;
        _isShufflingVerse = false;
      });
    }
  }

  Widget _buildContextualDuaCard(ContextualDuaInfo dua) {
    final IconData icon = dua.type == 'rain'
        ? Icons.water_drop_rounded
        : (dua.type == 'thunder'
            ? Icons.thunderstorm_rounded
            : (dua.type == 'wind' ? Icons.air_rounded : Icons.flight_takeoff_rounded));

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF0284C7).withOpacity(0.22), AppTheme.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF38BDF8), size: 20),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  LocaleService.isEnglish ? dua.badgeEn : dua.badgeBn,
                  style: GoogleFonts.hindSiliguri(
                    color: const Color(0xFF38BDF8),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(Icons.close_rounded, color: AppTheme.textSecondary, size: 18),
                onPressed: () => setState(() => _contextualDismissed = true),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            LocaleService.isEnglish ? dua.titleEn : dua.titleBn,
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dua.arabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: ArabicFontService.textStyle(
              color: AppTheme.accentGold,
              fontSize: 22,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            LocaleService.isEnglish ? dua.meaningEn : dua.meaningBn,
            style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12.5, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildVerseOfDayCard() {
    final verse = _shuffledVerse ?? getTodayVerse();
    final refText = LocaleService.isEnglish ? verse.refEn : verse.refBn;
    final trText = LocaleService.isEnglish ? verse.translationEn : verse.translationBn;
    final tafsirText = LocaleService.isEnglish ? verse.tafsirEn : verse.tafsirBn;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.surface, AppTheme.primary.withOpacity(0.12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppTheme.accentGold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _shuffledVerse == null
                      ? LocaleService.t("আজকের আয়াত", "Verse of the Day")
                      : LocaleService.t("র‍্যান্ডম আয়াত", "Random Ayah"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.accentGold,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: LocaleService.t("র‍্যান্ডম আয়াত (Shuffle)", "Shuffle Random Ayah"),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: _isShufflingVerse
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                      )
                    : const Icon(Icons.shuffle_rounded, color: AppTheme.primary, size: 20),
                onPressed: _shuffleRandomAyah,
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: LocaleService.t("ইমেজ হিসেবে শেয়ার", "Share as Image"),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.share_rounded, color: AppTheme.accentGold, size: 19),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AyahQuoteGeneratorScreen(
                        arabicText: verse.arabic,
                        translationText: trText,
                        referenceText: refText,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            refText,
            style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Text(
            verse.arabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: ArabicFontService.textStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            trText,
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          if (tafsirText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tafsirText,
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textSecondary,
                    fontSize: 10.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: isFullWidth ? 17 : 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
