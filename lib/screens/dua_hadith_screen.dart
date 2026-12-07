import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class DuaItem {
  final String titleBn;
  final String titleEn;
  final String arabic;
  final String meaningBn;
  final String meaningEn;

  const DuaItem(this.titleBn, this.titleEn, this.arabic, this.meaningBn, this.meaningEn);
}

class HadithItem {
  final String textBn;
  final String textEn;
  final String sourceBn;
  final String sourceEn;
  final String gradeBn;
  final String gradeEn;
  final String referenceBn;
  final String referenceEn;

  const HadithItem({
    required this.textBn,
    required this.textEn,
    required this.sourceBn,
    required this.sourceEn,
    required this.gradeBn,
    required this.gradeEn,
    required this.referenceBn,
    required this.referenceEn,
  });
}

class DuaHadithScreen extends StatefulWidget {
  const DuaHadithScreen({super.key});

  static const List<HadithItem> allHadiths = [
    HadithItem(
      textBn: "তোমাদের মধ্যে সেই ব্যক্তি সর্বোত্তম, যে নিজে কুরআন শিখে এবং অন্যকে শিখায়।",
      textEn: "The best among you are those who learn the Quran and teach it.",
      sourceBn: "সহীহ বুখারী",
      sourceEn: "Sahih al-Bukhari",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ বুখারী: ৫০২৭",
      referenceEn: "Sahih al-Bukhari: 5027",
    ),
    HadithItem(
      textBn: "প্রত্যেক কাজ নিয়তের ওপর নির্ভরশীল, আর প্রত্যেক ব্যক্তি তাই পাবে যা সে নিয়ত করে।",
      textEn: "Actions are judged by intentions, and every person will get what they intended.",
      sourceBn: "সহীহ বুখারী ও মুসলিম",
      sourceEn: "Sahih al-Bukhari & Muslim",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ বুখারী: ১",
      referenceEn: "Sahih al-Bukhari: 1",
    ),
    HadithItem(
      textBn: "পবিত্রতা ঈমানের অর্ধেক।",
      textEn: "Cleanliness is half of faith.",
      sourceBn: "সহীহ মুসলিম",
      sourceEn: "Sahih Muslim",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ মুসলিম: ২২৩",
      referenceEn: "Sahih Muslim: 223",
    ),
    HadithItem(
      textBn: "যে ব্যক্তি আল্লাহর সন্তুষ্টির জন্য একটি মসজিদ নির্মাণ করবে, আল্লাহ তার জন্য জান্নাতে অনুরূপ ঘর নির্মাণ করবেন।",
      textEn: "Whoever builds a mosque for the sake of Allah, Allah will build for him a house in Paradise.",
      sourceBn: "সহীহ বুখারী ও মুসলিম",
      sourceEn: "Sahih al-Bukhari & Muslim",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ বুখারী: ৪৫০",
      referenceEn: "Sahih al-Bukhari: 450",
    ),
    HadithItem(
      textBn: "হাসিমুখে তোমার ভাইয়ের সাথে সাক্ষাৎ করাও একটি সদকা।",
      textEn: "Smiling in the face of your brother is an act of charity.",
      sourceBn: "জামে তিরমিযী",
      sourceEn: "Jami at-Tirmidhi",
      gradeBn: "হাসান সহীহ",
      gradeEn: "Hasan Sahih",
      referenceBn: "জামে তিরমিযী: ১৯৫৬",
      referenceEn: "Jami at-Tirmidhi: 1956",
    ),
    HadithItem(
      textBn: "সহজ করো, কঠিন করো না; সুসংবাদ দাও, ঘৃণা সৃষ্টি করো না।",
      textEn: "Make things easy and do not make them difficult; give glad tidings and do not repel people.",
      sourceBn: "সহীহ বুখারী",
      sourceEn: "Sahih al-Bukhari",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ বুখারী: ৬৯",
      referenceEn: "Sahih al-Bukhari: 69",
    ),
    HadithItem(
      textBn: "আল্লাহর কাছে সবচেয়ে প্রিয় আমল হলো যা নিয়মিত করা হয়, যদিও তা পরিমাণে অল্প হয়।",
      textEn: "The most beloved deeds to Allah are those done consistently, even if they are small.",
      sourceBn: "সহীহ বুখারী",
      sourceEn: "Sahih al-Bukhari",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সহীহ বুখারী: ৬৪৬৪",
      referenceEn: "Sahih al-Bukhari: 6464",
    ),
    HadithItem(
      textBn: "যে ব্যক্তি মানুষকে ধন্যবাদ দেয় না, সে আল্লাহরও শুকরিয়া আদায় করে না।",
      textEn: "He who does not thank people does not thank Allah.",
      sourceBn: "সুনানে আবু দাউদ",
      sourceEn: "Sunan Abi Dawud",
      gradeBn: "সহীহ",
      gradeEn: "Sahih",
      referenceBn: "সুনানে আবু দাউদ: ৪৮১১",
      referenceEn: "Sunan Abi Dawud: 4811",
    ),
  ];

  static const List<DuaItem> allDailyDuas = [
    DuaItem(
      "সকাল-সন্ধ্যার দোয়া",
      "Morning & Evening Dua",
      "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
      "আল্লাহর নামে শুরু করছি, যাঁর নামের সাথে আসমান ও জমিনের কোনো কিছুই ক্ষতি করতে পারে না। তিনি সর্বশ্রোতা ও সর্বজ্ঞ।",
      "In the name of Allah with whose name nothing is harmed on earth nor in the heavens, and He is the All-Hearing, All-Knowing.",
    ),
    DuaItem(
      "খাবার শুরুর দোয়া",
      "Before Eating",
      "بِسْمِ اللَّهِ وَعَلَى بَرَكَةِ اللَّهِ",
      "আল্লাহর নামে এবং আল্লাহর বরকতের সাথে শুরু করছি।",
      "In the name of Allah and with the blessings of Allah.",
    ),
    DuaItem(
      "খাবার শেষের দোয়া",
      "After Eating",
      "الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ",
      "সমস্ত প্রশংসা আল্লাহর, যিনি আমাদের খাইয়েছেন, পান করিয়েছেন এবং আমাদের মুসলিম বানিয়েছেন।",
      "All praise is due to Allah who has fed us, given us drink, and made us Muslims.",
    ),
    DuaItem(
      "ঘুমানোর আগের দোয়া",
      "Before Sleeping",
      "اللَّهُمَّ بِاسْمِكَ أَمُوتُ وَأَحْيَا",
      "হে আল্লাহ! তোমার নামেই আমি মৃত্যুবরণ করি (ঘুমাই) এবং তোমার নামেই জীবিত হই (জাগ্রত হই)।",
      "O Allah, in Your name I die (sleep) and I live (wake up).",
    ),
    DuaItem(
      "ঘুম থেকে ওঠার দোয়া",
      "Upon Waking Up",
      "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ",
      "সমস্ত প্রশংসা আল্লাহর, যিনি আমাদের মৃত্যুর (ঘুমের) পর পুনরায় জীবন দান করেছেন এবং তাঁর কাছেই আমাদের প্রত্যাবর্তন।",
      "All praise is for Allah who gave us life after having taken it from us, and unto Him is the resurrection.",
    ),
    DuaItem(
      "ঘর থেকে বের হওয়ার দোয়া",
      "Leaving Home",
      "بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
      "আল্লাহর নামে বের হচ্ছি, আল্লাহর উপর ভরসা করলাম। আল্লাহর সাহায্য ছাড়া কোনো শক্তি ও সামর্থ্য নেই।",
      "In the name of Allah, I place my trust in Allah; there is no might nor power except with Allah.",
    ),
  ];

  @override
  State<DuaHadithScreen> createState() => _DuaHadithScreenState();
}

class _DuaHadithScreenState extends State<DuaHadithScreen> {
  late int _featuredHadithIdx;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    _featuredHadithIdx = dayOfYear % DuaHadithScreen.allHadiths.length;
  }

  void _shuffleHadith() {
    final len = DuaHadithScreen.allHadiths.length;
    if (len <= 1) return;
    int next = Random().nextInt(len);
    if (next == _featuredHadithIdx) {
      next = (next + 1) % len;
    }
    setState(() => _featuredHadithIdx = next);
  }

  Widget _buildGradeAndRefRow(HadithItem h) {
    final isSahih = h.gradeEn.toLowerCase() == 'sahih';
    final badgeColor = isSahih ? AppTheme.primary : AppTheme.accentGold;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: badgeColor.withOpacity(0.18),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: badgeColor.withOpacity(0.55)),
          ),
          child: Text(
            LocaleService.isEnglish ? h.gradeEn : h.gradeBn,
            style: GoogleFonts.hindSiliguri(
              color: badgeColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            LocaleService.isEnglish ? h.referenceEn : h.referenceBn,
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = DuaHadithScreen.allHadiths[_featuredHadithIdx];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            LocaleService.t("দোয়া ও হাদিস", "Dua & Hadith"),
            style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.primary,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            labelStyle: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: [
              Tab(text: LocaleService.t("দৈনন্দিন দোয়া", "Daily Duas")),
              Tab(text: LocaleService.t("সহীহ হাদিস", "Graded Hadiths")),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Featured Hadith (with Shuffle + Grade) + Daily Duas
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.primary.withOpacity(0.22), AppTheme.surface],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.primary.withOpacity(0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: AppTheme.accentGold, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              LocaleService.t("আজকের হাদিস", "Hadith of the Day"),
                              style: GoogleFonts.hindSiliguri(
                                color: AppTheme.accentGold,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: LocaleService.t("অন্য হাদিস দেখুন", "Shuffle Hadith"),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.shuffle_rounded, color: AppTheme.primary, size: 20),
                            onPressed: _shuffleHadith,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '"${LocaleService.isEnglish ? featured.textEn : featured.textBn}"',
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildGradeAndRefRow(featured),
                    ],
                  ),
                ),

                Text(
                  LocaleService.t("দৈনন্দিন দোয়া সমূহ", "Daily Duas"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                ...DuaHadithScreen.allDailyDuas.map((dua) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          LocaleService.isEnglish ? dua.titleEn : dua.titleBn,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          dua.arabic,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.amiri(
                            color: AppTheme.textPrimary,
                            fontSize: 22,
                            height: 1.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          LocaleService.isEnglish ? dua.meaningEn : dua.meaningBn,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),

            // Tab 2: Full Graded Hadiths List with Authenticity Badges
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: DuaHadithScreen.allHadiths.length,
              itemBuilder: (context, idx) {
                final h = DuaHadithScreen.allHadiths[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '"${LocaleService.isEnglish ? h.textEn : h.textBn}"',
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildGradeAndRefRow(h),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
