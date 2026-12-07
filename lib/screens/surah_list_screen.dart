import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/surah_model.dart';
import '../data/surah_data.dart';
import '../services/locale_service.dart';
import '../services/reading_tracker_service.dart';
import '../theme/app_theme.dart';
import 'quran_reader_screen.dart';
import 'bookmarks_screen.dart';
import 'hifz_quran_reader_screen.dart';

class SurahListScreen extends StatefulWidget {
  final bool isHifzMode;

  const SurahListScreen({super.key, this.isHifzMode = false});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  bool _isSearching = false;
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  LastReadInfo? _lastRead;

  @override
  void initState() {
    super.initState();
    _loadLastRead();
  }

  Future<void> _loadLastRead() async {
    final info = await ReadingTrackerService.getLastRead(isHifzMode: widget.isHifzMode);
    if (!mounted) return;
    setState(() {
      _lastRead = info;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Surah> get _filteredSurahs {
    if (_searchQuery.trim().isEmpty) return surahList;
    final q = _searchQuery.trim().toLowerCase();
    return surahList.where((surah) {
      return surah.nameBengali.toLowerCase().contains(q) ||
          surah.nameArabic.contains(q) ||
          surah.meaning.toLowerCase().contains(q) ||
          surah.id.toString() == q;
    }).toList();
  }

  Future<void> _openSurah(
    Surah surah, {
    int? initialAyahNumber,
    double? initialScrollOffset,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => widget.isHifzMode
            ? HifzQuranReaderScreen(
                surah: surah,
                initialScrollOffset: initialScrollOffset,
              )
            : QuranReaderScreen(
                surah: surah,
                initialAyahNumber: initialAyahNumber,
                initialScrollOffset: initialScrollOffset,
              ),
      ),
    );
    _loadLastRead();
  }

  @override
  Widget build(BuildContext context) {
    final displayedSurahs = _filteredSurahs;
    final accent = widget.isHifzMode ? AppTheme.accentGold : AppTheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 16),
                decoration: InputDecoration(
                  hintText: LocaleService.t("সূরার নাম বা নম্বর লিখুন (১-১১৪)...", "Search Surah name or number (1-114)..."),
                  hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              )
            : Text(
                widget.isHifzMode ? LocaleService.t("হিফজ কুরআন", "Hifz Quran") : LocaleService.t("কুরআন মাজীদ", "Quran Majeed"),
                style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
              ),
        actions: [
          if (!widget.isHifzMode && !_isSearching)
            IconButton(
              icon: const Icon(Icons.bookmarks_rounded, color: AppTheme.accentGold),
              tooltip: LocaleService.t("আমার বুকমার্ক", "My Bookmarks"),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BookmarksScreen()),
                );
              },
            ),
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = "";
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ৪. সবার উপরে সর্বশেষ পড়া সূরার কার্ড
          if (_lastRead != null && !_isSearching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  final surah = surahList.firstWhere(
                    (s) => s.id == _lastRead!.surahId,
                    orElse: () => surahList.first,
                  );
                  _openSurah(
                    surah,
                    initialAyahNumber: _lastRead!.ayahNumber,
                    initialScrollOffset: _lastRead!.scrollOffset,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accent.withOpacity(0.22),
                        AppTheme.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.bookmark_rounded, color: accent, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LocaleService.t("সর্বশেষ পড়া", "Last Read"),
                              style: GoogleFonts.hindSiliguri(
                                color: accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              widget.isHifzMode ? LocaleService.t("সূরা ${_lastRead!.surahName} • পৃষ্ঠা ${_lastRead!.page}", "Surah ${_lastRead!.surahName} • Page ${_lastRead!.page}") : LocaleService.t("সূরা ${_lastRead!.surahName} • আয়াত ${_lastRead!.ayahNumber} • পৃষ্ঠা ${_lastRead!.page}", "Surah ${_lastRead!.surahName} • Ayah ${_lastRead!.ayahNumber} • Page ${_lastRead!.page}"),
                              style: GoogleFonts.hindSiliguri(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded, color: accent, size: 16),
                    ],
                  ),
                ),
              ),
            ),

          Expanded(
            child: displayedSurahs.isEmpty
                ? Center(
                    child: Text(
                      LocaleService.t("কোনো সূরা পাওয়া যায়নি", "No Surah found"),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: displayedSurahs.length,
                    itemBuilder: (context, index) {
                      final surah = displayedSurahs[index];
                      return _buildSurahCard(context, surah, accent);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurahCard(BuildContext context, Surah surah, Color accent) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openSurah(surah),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withOpacity(0.35), width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      surah.id.toString(),
                      style: GoogleFonts.poppins(
                        color: accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah.nameBengali,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.isHifzMode
                            ? "${surah.ayahCount} আয়াত • ${surah.type}"
                            : "${surah.meaning} • ${surah.ayahCount} আয়াত",
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      surah.nameArabic,
                      style: GoogleFonts.amiri(
                        color: AppTheme.accentGold,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      surah.type,
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
