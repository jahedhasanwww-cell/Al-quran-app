import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class _NamazRule {
  final String stepBn;
  final String stepEn;
  final String detailBn;
  final String detailEn;

  const _NamazRule(this.stepBn, this.stepEn, this.detailBn, this.detailEn);
}

class _NamazSurah {
  final int surahId;
  final String nameBn;
  final String nameEn;
  final String arabic;
  final String meaningBn;
  final String meaningEn;

  const _NamazSurah(this.surahId, this.nameBn, this.nameEn, this.arabic, this.meaningBn, this.meaningEn);
}

class _NamazDua {
  final String titleBn;
  final String titleEn;
  final String arabic;
  final String meaningBn;
  final String meaningEn;

  const _NamazDua(this.titleBn, this.titleEn, this.arabic, this.meaningBn, this.meaningEn);
}

class NamazShikkhaScreen extends StatefulWidget {
  const NamazShikkhaScreen({super.key});

  @override
  State<NamazShikkhaScreen> createState() => _NamazShikkhaScreenState();
}

class _NamazShikkhaScreenState extends State<NamazShikkhaScreen> {
  final AudioPlayer _player = AudioPlayer();
  int? _playingSurahId;

  static const List<_NamazRule> _rules = [
    _NamazRule("১. পবিত্রতা ও ওযু", "1. Purity & Wudu", "নামাজের আগে ভালোভাবে ওযু করে পবিত্র জায়গায় কিবলামুখী হয়ে দাঁড়াতে হবে।", "Perform Wudu properly and stand facing the Qibla in a clean place."),
    _NamazRule("২. নিয়ত ও তাকবীরে তাহরীমা", "2. Niyyah & Takbir", "মনে মনে নির্দিষ্ট ওয়াক্তের নামাজের নিয়ত করে দুই হাত কান পর্যন্ত তুলে 'আল্লাহু আকবার' বলে হাত বাঁধতে হবে।", "Make intention in heart, raise hands saying 'Allahu Akbar', and fold them."),
    _NamazRule("৩. কিয়াম (সানা, ফাতিহা ও সূরা)", "3. Qiyam (Recitation)", "সানা, আউযুবিল্লাহ, বিসমিল্লাহ পড়ে সূরা ফাতিহা এবং সাথে অন্য একটি সূরা বা কয়েকটি আয়াত তিলাওয়াত করতে হবে।", "Recite Sana, Surah Al-Fatiha, and another Surah or verses."),
    _NamazRule("৪. রুকু ও কওমা", "4. Ruku & Standing", "'আল্লাহু আকবার' বলে রুকুতে গিয়ে ৩ বার 'সুবহানা রাব্বিয়াল আযীম' পড়তে হবে। এরপর 'সামিআল্লাহু লিমান হামিদাহ' বলে সোজা দাঁড়িয়ে 'রাব্বানা লাকাল হামদ' বলতে হবে।", "Bow saying 'Allahu Akbar' and recite 'Subhana Rabbiyal Azeem' 3 times, then stand straight."),
    _NamazRule("৫. সিজদা ও জলসা", "5. Sujood & Sitting", "'আল্লাহু আকবার' বলে সিজদায় গিয়ে ৩ বার 'সুবহানা রাব্বিয়াল আ'লা' পড়তে হবে। এভাবে দুইটি সিজদা সম্পন্ন করতে হবে।", "Prostrate saying 'Allahu Akbar' and recite 'Subhana Rabbiyal A'la' 3 times. Repeat for two Sujoods."),
    _NamazRule("৬. তাশাহহুদ, দরূদ ও সালাম", "6. Tashahhud, Durood & Salam", "শেষ বৈঠকে তাশাহহুদ, দরূদ শরীফ ও দোয়ায়ে মাসূরা পড়ে ডান ও বাম দিকে 'আসসালামু আলাইকুম ওয়া রাহমাতুল্লাহ' বলে নামাজ শেষ করতে হবে।", "In the final sitting, recite Tashahhud, Durood, and Dua Masura, then end with Salam to right and left."),
  ];

  static const List<_NamazSurah> _surahs = [
    _NamazSurah(
      1,
      "সূরা আল-ফাতিহা",
      "Surah Al-Fatiha",
      "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ",
      "সমস্ত প্রশংসা আল্লাহর, যিনি সকল সৃষ্টিজগতের প্রতিপালক। দয়াময়, পরম দয়ালু। বিচার দিনের মালিক। আমরা কেবল তোমারই ইবাদত করি এবং তোমারই সাহায্য চাই। আমাদের সরল পথ দেখাও।",
      "All praise is due to Allah, Lord of the worlds. The Most Gracious, Most Merciful. Master of the Day of Judgment. You alone we worship and ask for help. Guide us to the straight path.",
    ),
    _NamazSurah(
      108,
      "সূরা আল-কাউসার",
      "Surah Al-Kawthar",
      "إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ ۝ فَصَلِّ لِرَبِّكَ وَانْحَرْ ۝ إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ",
      "নিশ্চয়ই আমি আপনাকে কাউসার দান করেছি। অতএব আপনার প্রতিপালকের উদ্দেশ্যে নামাজ আদায় করুন এবং কুরবানি করুন। নিশ্চয়ই আপনার শত্রুই নির্বংশ।",
      "Indeed, We have granted you Al-Kawthar. So pray to your Lord and sacrifice. Indeed, your enemy is the one cut off.",
    ),
    _NamazSurah(
      112,
      "সূরা আল-ইখলাস",
      "Surah Al-Ikhlas",
      "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ",
      "বলুন, তিনি আল্লাহ, এক। আল্লাহ অমুখাপেক্ষী। তিনি কাউকে জন্ম দেননি এবং কেউ তাঁকে জন্ম দেয়নি। আর তাঁর সমতুল্য কেউ নেই।",
      "Say, He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent.",
    ),
    _NamazSurah(
      113,
      "সূরা আল-ফালাক",
      "Surah Al-Falaq",
      "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ",
      "বলুন, আমি আশ্রয় প্রার্থনা করছি ঊষার প্রতিপালকের, তিনি যা সৃষ্টি করেছেন তার অনিষ্ট থেকে, এবং হিংসুকের অনিষ্ট থেকে যখন সে হিংসা করে।",
      "Say, I seek refuge in the Lord of daybreak, from the evil of that which He created, and from the evil of an envier when he envies.",
    ),
    _NamazSurah(
      114,
      "সূরা আন-নাস",
      "Surah An-Nas",
      "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ",
      "বলুন, আমি আশ্রয় প্রার্থনা করছি মানুষের প্রতিপালকের, মানুষের অধিপতির, মানুষের উপাস্যের—আত্মগোপনকারী কুমন্ত্রণাদাতার অনিষ্ট থেকে।",
      "Say, I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind, from the evil of the retreating whisperer.",
    ),
  ];

  static const List<_NamazDua> _duas = [
    _NamazDua(
      "সানা",
      "Sana (Opening Dua)",
      "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ",
      "হে আল্লাহ! আমি তোমার পবিত্রতা ও প্রশংসা ঘোষণা করছি। তোমার নাম বরকতময়, তোমার মর্যাদা অতি উচ্চ এবং তুমি ছাড়া কোনো উপাস্য নেই।",
      "Glory be to You, O Allah, and praise. Blessed is Your Name and exalted is Your Majesty. There is no god besides You.",
    ),
    _NamazDua(
      "তাশাহহুদ (আত্তাহিয়্যাতু)",
      "Tashahhud",
      "التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ",
      "সকল মৌখিক, শারীরিক ও আর্থিক ইবাদত আল্লাহর জন্য। হে নবী! আপনার ওপর শান্তি, আল্লাহর রহমত ও বরকত বর্ষিত হোক।",
      "All compliments, prayers and pure words are due to Allah. Peace be upon you, O Prophet, and the mercy of Allah and His blessings.",
    ),
    _NamazDua(
      "দোয়ায়ে মাসূরা",
      "Dua Masura",
      "اللَّهُمَّ إِنِّي ظَلَمْتُ نَفْسِي ظُلْمًا كَثِيرًا وَلَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ فَاغْفِرْ لِي مَغْفِرَةً مِنْ عِنْدِكَ وَارْحَمْنِي إِنَّكَ أَنْتَ الْغَفُورُ الرَّحِيمُ",
      "হে আল্লাহ! আমি নিজের ওপর অনেক জুলুম করেছি, আর তুমি ছাড়া গুনাহ মাফকারী কেউ নেই। আমাকে ক্ষমা করো এবং দয়া করো।",
      "O Allah, I have greatly wronged myself and no one forgives sins except You. Grant me forgiveness and have mercy on me.",
    ),
  ];

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleSurahAudio(int surahId) async {
    if (_playingSurahId == surahId) {
      await _player.stop();
      setState(() => _playingSurahId = null);
      return;
    }
    setState(() => _playingSurahId = surahId);
    try {
      final code = surahId.toString().padLeft(3, '0');
      final url = "https://download.quranicaudio.com/quran/mishaari_raashid_al_3afaasee/$code.mp3";
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {
      if (mounted) setState(() => _playingSurahId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            LocaleService.t("নামাজ শিক্ষা", "Namaz Shikkha"),
            style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.primary,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            labelStyle: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: LocaleService.t("নিয়মাবলী", "Rules")),
              Tab(text: LocaleService.t("সূরা ও অডিও", "Surahs")),
              Tab(text: LocaleService.t("দোয়া", "Duas")),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Rules
            ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _rules.length,
              itemBuilder: (context, idx) {
                final r = _rules[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleService.isEnglish ? r.stepEn : r.stepBn,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.accentGold,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        LocaleService.isEnglish ? r.detailEn : r.detailBn,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Tab 2: Surahs + Audio
            ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _surahs.length,
              itemBuilder: (context, idx) {
                final s = _surahs[idx];
                final isPlaying = _playingSurahId == s.surahId;
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isPlaying ? AppTheme.primary : Colors.white.withOpacity(0.06),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            LocaleService.isEnglish ? s.nameEn : s.nameBn,
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.accentGold,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isPlaying ? AppTheme.error : AppTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: Icon(isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded, size: 16),
                            label: Text(
                              isPlaying
                                  ? LocaleService.t("থামান", "Stop")
                                  : LocaleService.t("শুনুন", "Play"),
                              style: GoogleFonts.hindSiliguri(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _toggleSurahAudio(s.surahId),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: GoogleFonts.amiri(color: AppTheme.textPrimary, fontSize: 21, height: 1.9),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        LocaleService.isEnglish ? s.meaningEn : s.meaningBn,
                        style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Tab 3: Duas
            ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _duas.length,
              itemBuilder: (context, idx) {
                final d = _duas[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        LocaleService.isEnglish ? d.titleEn : d.titleBn,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.accentGold,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        d.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: GoogleFonts.amiri(color: AppTheme.textPrimary, fontSize: 21, height: 1.9),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        LocaleService.isEnglish ? d.meaningEn : d.meaningBn,
                        style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13, height: 1.5),
                      ),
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
