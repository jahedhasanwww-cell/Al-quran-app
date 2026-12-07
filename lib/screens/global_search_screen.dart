import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../data/asma_ul_husna_data.dart';
import '../data/ayah_data.dart';
import '../data/surah_data.dart';
import '../data/verse_of_day_data.dart';
import '../models/surah_model.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';
import 'asma_ul_husna_screen.dart';
import 'dua_hadith_screen.dart';
import 'quran_reader_screen.dart';

class _OnlineAyahMatch {
  final int surahId;
  final int ayahNumber;
  final String text;

  const _OnlineAyahMatch({
    required this.surahId,
    required this.ayahNumber,
    required this.text,
  });
}

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');
  final TextEditingController _ctrl = TextEditingController();
  String _query = "";
  String _filter = 'all'; // all, quran, dua, names

  bool _searchingOnline = false;
  List<_OnlineAyahMatch> _onlineAyahs = [];

  Future<void> _startVoiceSearch() async {
    try {
      final spoken = await _utilsChannel.invokeMethod<String>('startVoiceSearch', {
        'lang': LocaleService.isEnglish ? 'en-US' : 'bn-BD',
        'prompt': LocaleService.t('কুরআন, হাদিস বা দোয়া বলুন...', 'Speak Quran, Hadith, or Dua...'),
      });
      if (spoken != null && spoken.trim().isNotEmpty && mounted) {
        _ctrl.text = spoken.trim();
        setState(() => _query = spoken.trim());
        _searchOnlineAyahs(spoken.trim());
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          backgroundColor: AppTheme.surface,
          content: Text(
            LocaleService.t("এই ফোনে ভয়েস সার্চ পাওয়া যায়নি।", "Voice search is unavailable on this device."),
            style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _searchOnlineAyahs(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      setState(() {
        _onlineAyahs = [];
        _searchingOnline = false;
      });
      return;
    }

    setState(() => _searchingOnline = true);
    try {
      final edition = LocaleService.isEnglish ? 'en.asad' : 'bn.bengali';
      final uri = Uri.parse(
        'https://api.alquran.cloud/v1/search/${Uri.encodeComponent(q)}/all/$edition',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final matches = (data['data']?['matches'] as List<dynamic>?) ?? [];
        final parsed = matches.take(15).map((m) {
          final surahObj = m['surah'] as Map<String, dynamic>?;
          return _OnlineAyahMatch(
            surahId: (surahObj?['number'] as num?)?.toInt() ?? 1,
            ayahNumber: (m['numberInSurah'] as num?)?.toInt() ?? 1,
            text: (m['text'] ?? '').toString().trim(),
          );
        }).toList();
        if (mounted && _query.trim() == q) {
          setState(() {
            _onlineAyahs = parsed;
            _searchingOnline = false;
          });
        }
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _onlineAyahs = [];
        _searchingOnline = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();

    final List<Surah> matchedSurahs = q.isEmpty
        ? []
        : surahList
            .where((s) =>
                s.nameBengali.toLowerCase().contains(q) ||
                s.nameArabic.contains(q) ||
                s.meaning.toLowerCase().contains(q) ||
                s.id.toString() == q)
            .take(10)
            .toList();

    final matchedFatiha = q.isEmpty
        ? []
        : fatihaAyahs
            .where((a) => a.arabicText.contains(q) || a.bengaliText.toLowerCase().contains(q))
            .toList();

    final matchedDailyVerses = q.isEmpty
        ? []
        : dailyVerses
            .where((v) =>
                v.arabic.contains(q) ||
                v.translationBn.toLowerCase().contains(q) ||
                v.translationEn.toLowerCase().contains(q) ||
                v.tafsirBn.toLowerCase().contains(q))
            .toList();

    final matchedDuas = q.isEmpty
        ? <DuaItem>[]
        : DuaHadithScreen.allDailyDuas
            .where((d) =>
                d.titleBn.toLowerCase().contains(q) ||
                d.titleEn.toLowerCase().contains(q) ||
                d.meaningBn.toLowerCase().contains(q) ||
                d.meaningEn.toLowerCase().contains(q) ||
                d.arabic.contains(q))
            .toList();

    final matchedHadiths = q.isEmpty
        ? <HadithItem>[]
        : DuaHadithScreen.allHadiths
            .where((h) =>
                h.textBn.toLowerCase().contains(q) ||
                h.textEn.toLowerCase().contains(q) ||
                h.sourceBn.toLowerCase().contains(q) ||
                h.sourceEn.toLowerCase().contains(q))
            .toList();

    final matchedNames = q.isEmpty
        ? <AllahName>[]
        : asmaUlHusnaList
            .where((n) =>
                n.nameBn.toLowerCase().contains(q) ||
                n.nameEn.toLowerCase().contains(q) ||
                n.meaningBn.toLowerCase().contains(q) ||
                n.meaningEn.toLowerCase().contains(q) ||
                n.arabic.contains(q))
            .take(12)
            .toList();

    final bool showQuran = _filter == 'all' || _filter == 'quran';
    final bool showDua = _filter == 'all' || _filter == 'dua';
    final bool showNames = _filter == 'all' || _filter == 'names';

    final bool hasAnyResult =
        (showQuran && (matchedSurahs.isNotEmpty || matchedFatiha.isNotEmpty || matchedDailyVerses.isNotEmpty || _onlineAyahs.isNotEmpty)) ||
        (showDua && (matchedDuas.isNotEmpty || matchedHadiths.isNotEmpty)) ||
        (showNames && matchedNames.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: LocaleService.t("কুরআন, হাদিস, দোয়া বা ৯৯ নাম খুঁজুন...", "Search Quran, Hadith, Dua, 99 Names..."),
            hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14),
            border: InputBorder.none,
          ),
          onChanged: (val) {
            setState(() => _query = val);
          },
          onSubmitted: _searchOnlineAyahs,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.mic_rounded, color: AppTheme.accentGold),
            tooltip: LocaleService.t("ভয়েস সার্চ", "Voice Search"),
            onPressed: _startVoiceSearch,
          ),
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.search_rounded, color: AppTheme.primary),
              tooltip: LocaleService.t("আয়াত সার্চ", "Search Ayahs"),
              onPressed: () => _searchOnlineAyahs(_query),
            ),
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _ctrl.clear();
                setState(() {
                  _query = "";
                  _onlineAyahs = [];
                });
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // ক্যাটাগরি ফিল্টার চিপস
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              children: [
                _chip('all', LocaleService.t("সব", "All")),
                _chip('quran', LocaleService.t("কুরআন", "Quran")),
                _chip('dua', LocaleService.t("দোয়া ও হাদিস", "Dua & Hadith")),
                _chip('names', LocaleService.t("৯৯ নাম", "99 Names")),
              ],
            ),
          ),

          if (_searchingOnline)
            const LinearProgressIndicator(minHeight: 2, color: AppTheme.primary),

          Expanded(
            child: q.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.manage_search_rounded, size: 64, color: AppTheme.primary.withOpacity(0.7)),
                          const SizedBox(height: 12),
                          Text(
                            LocaleService.t(
                              "সূরার নাম, আয়াতের শব্দ, দোয়া, হাদিস অথবা আল্লাহর নাম লিখে সার্চ করুন।",
                              "Type a Surah name, Ayah keyword, Dua, Hadith, or Name of Allah to search.",
                            ),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14.5, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  )
                : !hasAnyResult && !_searchingOnline
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, size: 54, color: AppTheme.textSecondary),
                            const SizedBox(height: 10),
                            Text(
                              LocaleService.t("কোনো ফলাফল পাওয়া যায়নি", "No results found"),
                              style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 15),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.public_rounded, color: AppTheme.primary, size: 18),
                              label: Text(
                                LocaleService.t("অনলাইনে সম্পূর্ণ কুরআনে খুঁজুন", "Search Full Quran Online"),
                                style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold),
                              ),
                              onPressed: () => _searchOnlineAyahs(_query),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          if (showQuran && _onlineAyahs.isEmpty && !_searchingOnline)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.menu_book_rounded, color: AppTheme.primary, size: 18),
                                label: Text(
                                  LocaleService.t("সম্পূর্ণ ৬২৩৬ আয়াতে '$_query' খুঁজুন", "Search '$_query' across all 6236 Ayahs"),
                                  style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                                onPressed: () => _searchOnlineAyahs(_query),
                              ),
                            ),

                          if (showQuran && matchedSurahs.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("সূরা সমূহ", "Surahs")),
                            ...matchedSurahs.map((s) => _resultCard(
                                  icon: Icons.menu_book_rounded,
                                  color: AppTheme.primary,
                                  title: "${s.id}. ${s.nameBengali} (${s.nameArabic})",
                                  subtitle: "${s.meaning} • ${s.ayahCount} ${LocaleService.t('আয়াত', 'Ayahs')}",
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => QuranReaderScreen(surah: s)),
                                  ),
                                )),
                          ],

                          if (showQuran && _onlineAyahs.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("কুরআনের আয়াত", "Quran Ayahs")),
                            ..._onlineAyahs.map((m) {
                              final surah = surahList.firstWhere(
                                (s) => s.id == m.surahId,
                                orElse: () => surahList.first,
                              );
                              return _resultCard(
                                icon: Icons.format_quote_rounded,
                                color: AppTheme.accentGold,
                                title: "${surah.nameBengali} • ${LocaleService.t('আয়াত', 'Ayah')} ${m.ayahNumber}",
                                subtitle: m.text,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => QuranReaderScreen(
                                      surah: surah,
                                      initialAyahNumber: m.ayahNumber,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],

                          if (showQuran && matchedDailyVerses.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("নির্বাচিত আয়াত ও তাফসীর", "Featured Verses")),
                            ...matchedDailyVerses.map((v) => _resultCard(
                                  icon: Icons.auto_stories_rounded,
                                  color: AppTheme.accentGold,
                                  title: LocaleService.isEnglish ? v.refEn : v.refBn,
                                  subtitle: LocaleService.isEnglish ? v.translationEn : v.translationBn,
                                  onTap: () {},
                                )),
                          ],

                          if (showDua && matchedDuas.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("দৈনন্দিন দোয়া", "Daily Duas")),
                            ...matchedDuas.map((d) => _resultCard(
                                  icon: Icons.volunteer_activism_rounded,
                                  color: const Color(0xFFFBBF24),
                                  title: LocaleService.isEnglish ? d.titleEn : d.titleBn,
                                  subtitle: LocaleService.isEnglish ? d.meaningEn : d.meaningBn,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const DuaHadithScreen()),
                                  ),
                                )),
                          ],

                          if (showDua && matchedHadiths.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("হাদিস", "Hadiths")),
                            ...matchedHadiths.map((h) => _resultCard(
                                  icon: Icons.auto_awesome_rounded,
                                  color: const Color(0xFF38BDF8),
                                  title: LocaleService.isEnglish ? h.sourceEn : h.sourceBn,
                                  subtitle: LocaleService.isEnglish ? h.textEn : h.textBn,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const DuaHadithScreen()),
                                  ),
                                )),
                          ],

                          if (showNames && matchedNames.isNotEmpty) ...[
                            _sectionHeader(LocaleService.t("আল্লাহর ৯৯ নাম", "99 Names of Allah")),
                            ...matchedNames.map((n) => _resultCard(
                                  icon: Icons.stars_rounded,
                                  color: const Color(0xFFA78BFA),
                                  title: "${n.number}. ${LocaleService.isEnglish ? n.nameEn : n.nameBn} (${n.arabic})",
                                  subtitle: LocaleService.isEnglish ? n.meaningEn : n.meaningBn,
                                  onTap: () => showAllahNameDetailsSheet(context, n),
                                )),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String key, String label) {
    final sel = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: sel,
        selectedColor: AppTheme.primary,
        backgroundColor: AppTheme.surface,
        label: Text(
          label,
          style: GoogleFonts.hindSiliguri(
            color: sel ? Colors.white : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
      child: Text(
        title,
        style: GoogleFonts.hindSiliguri(
          color: AppTheme.accentGold,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _resultCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 14.5,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12.5),
        ),
        onTap: onTap,
      ),
    );
  }
}
