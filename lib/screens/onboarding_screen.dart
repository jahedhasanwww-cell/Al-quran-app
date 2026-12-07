import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';
import 'main_navigation.dart';

class _SlideInfo {
  final IconData icon;
  final Color color;
  final String titleBn;
  final String titleEn;
  final String descBn;
  final String descEn;

  const _SlideInfo({
    required this.icon,
    required this.color,
    required this.titleBn,
    required this.titleEn,
    required this.descBn,
    required this.descEn,
  });
}

class OnboardingScreen extends StatefulWidget {
  final bool openedFromSettings;

  const OnboardingScreen({super.key, this.openedFromSettings = false});

  static const String kOnboardingDoneKey = 'onboarding_completed_v1';

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const List<_SlideInfo> _slides = [
    _SlideInfo(
      icon: Icons.menu_book_rounded,
      color: AppTheme.primary,
      titleBn: "আল-কুরআন মাজীদ ও হিফজ",
      titleEn: "Al-Quran Majeed & Hifz",
      descBn: "সম্পূর্ণ ১১৪ সূরা, শব্দে শব্দে বাংলা অর্থ, তাফসীরে ইবনে কাসীর, বুকমার্ক, প্রাইভেট নোট এবং অফলাইন পড়ার সুবিধা।",
      descEn: "All 114 Surahs with Word-by-Word translation, Tafsir, bookmarks, private notes, and full offline support.",
    ),
    _SlideInfo(
      icon: Icons.mosque_rounded,
      color: AppTheme.accentGold,
      titleBn: "নিখুঁত নামাজ, আজান ও কিবলা",
      titleEn: "Accurate Prayers, Azan & Qibla",
      descBn: "আপনার শহর ও মাযহাব অনুযায়ী ৫ ওয়াক্ত ও তাহাজ্জুদ-ইশরাকের সময়, কাস্টম MP3 আজান, লাইভ কিবলা কম্পাস এবং হোম/লক স্ক্রিন উইজেট।",
      descEn: "Precise 5 daily prayers, Tahajjud & Ishraq, custom MP3 Azan alerts, live Qibla compass, and Home/Lock Screen widget.",
    ),
    _SlideInfo(
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFF38BDF8),
      titleBn: "রমজান, খতম প্ল্যানার ও ইসলামিক কুইজ",
      titleEn: "Ramadan, Khatam Planner & Quiz",
      descBn: "৩০ দিনের রমজান ক্যালেন্ডার, সেহরি-ইফতার কাউন্টডাউন, খতম প্ল্যানার, তাসবীহ, যাকাত ক্যালকুলেটর, নবীজীর জীবনী ও দৈনিক কুইজ।",
      descEn: "30-day Ramadan calendar, live Sehri/Iftar countdown, Khatam planner, Tasbih, Zakat calculator, Seerah timeline & daily quiz.",
    ),
    _SlideInfo(
      icon: Icons.palette_rounded,
      color: Color(0xFFA78BFA),
      titleBn: "বাংলা/ইংরেজি, থিম ও ক্লাউড সিঙ্ক",
      titleEn: "Bilingual, Themes & Cloud Sync",
      descBn: "এক ট্যাপে বাংলা-ইংরেজি ভাষা পরিবর্তন, ডার্ক ও লাইট মোড, পছন্দের আরবি ফন্ট এবং জিমেইল দিয়ে নিরাপদ ব্যাকআপ।",
      descEn: "Instant Bangla/English toggle, Dark & Light themes, customizable Arabic fonts, and secure Gmail cloud sync.",
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingScreen.kOnboardingDoneKey, true);
    if (!mounted) return;
    if (widget.openedFromSettings) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  LocaleService.t("স্কিপ করুন", "Skip"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, idx) {
                  final s = _slides[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: s.color.withOpacity(0.16),
                            shape: BoxShape.circle,
                            border: Border.all(color: s.color.withOpacity(0.55), width: 2),
                          ),
                          child: Icon(s.icon, color: s.color, size: 58),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          LocaleService.isEnglish ? s.titleEn : s.titleBn,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          LocaleService.isEnglish ? s.descEn : s.descBn,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Animated dots indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (idx) {
                final active = idx == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppTheme.primary : AppTheme.dividerColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 26),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    if (isLast) {
                      _finish();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(
                    isLast
                        ? LocaleService.t("শুরু করুন", "Get Started")
                        : LocaleService.t("পরবর্তী", "Next"),
                    style: GoogleFonts.hindSiliguri(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
