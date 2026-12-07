import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/surah_model.dart';
import '../models/ayah_model.dart';
import '../services/arabic_font_service.dart';
import '../services/font_size_service.dart';
import '../services/quran_api_service.dart';
import '../services/reading_tracker_service.dart';
import '../theme/app_theme.dart';

class HifzQuranReaderScreen extends StatefulWidget {
  final Surah surah;
  final double? initialScrollOffset;

  const HifzQuranReaderScreen({
    super.key,
    required this.surah,
    this.initialScrollOffset,
  });

  @override
  State<HifzQuranReaderScreen> createState() => _HifzQuranReaderScreenState();
}

class _HifzQuranReaderScreenState extends State<HifzQuranReaderScreen> {
  double arabicFontSize = 28.0;
  bool showSettings = false;
  bool _isLoading = true;
  String? _errorMessage;
  List<MapEntry<int, List<Ayah>>> _pages = [];
  final ScrollController _scrollController = ScrollController();
  double _lastSavedOffset = 0.0;
  int _currentVisiblePage = 1;

  late DateTime _sessionStart;

  @override
  void initState() {
    super.initState();
    arabicFontSize = FontSizeService.arabicSize;
    _scrollController.addListener(_onScrollChanged);
    _sessionStart = DateTime.now();
    _loadSurahArabic();
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients || _pages.isEmpty) return;
    final offset = _scrollController.offset;
    final maxExt = _scrollController.position.maxScrollExtent;
    final ratio = maxExt > 0 ? (offset / maxExt).clamp(0.0, 1.0) : 0.0;
    final idx = (ratio * (_pages.length - 1)).round().clamp(0, _pages.length - 1);
    _lastSavedOffset = offset;
    _currentVisiblePage = _pages[idx].key;
  }

  @override
  void dispose() {
    if (_pages.isNotEmpty) {
      ReadingTrackerService.saveLastRead(
        isHifzMode: true,
        surahId: widget.surah.id,
        surahName: widget.surah.nameBengali,
        page: _currentVisiblePage,
        scrollOffset: _lastSavedOffset,
      );
    }
    final elapsed = DateTime.now().difference(_sessionStart).inSeconds;
    ReadingTrackerService.addReadingSeconds(elapsed);
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSurahArabic() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await QuranApiService.getSurahArabicOnly(widget.surah.id);
      // পৃষ্ঠা নম্বর অনুযায়ী আয়াতগুলো আলাদা গ্রুপ করা
      final Map<int, List<Ayah>> grouped = {};
      for (final ayah in list) {
        grouped.putIfAbsent(ayah.page, () => []).add(ayah);
      }
      final sortedPages = grouped.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
      final firstPage = sortedPages.isNotEmpty ? sortedPages.first.key : 1;

      ReadingTrackerService.saveLastRead(
        isHifzMode: true,
        surahId: widget.surah.id,
        surahName: widget.surah.nameBengali,
        page: firstPage,
      );

      _currentVisiblePage = firstPage;
      if (!mounted) return;
      setState(() {
        _pages = sortedPages;
        _isLoading = false;
      });
      if (widget.initialScrollOffset != null && widget.initialScrollOffset! > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            final maxExt = _scrollController.position.maxScrollExtent;
            _scrollController.jumpTo(widget.initialScrollOffset!.clamp(0.0, maxExt));
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "কুরআন শরীফ লোড করতে ইন্টারনেট সংযোগ প্রয়োজন।\nআবার চেষ্টা করুন।";
        _isLoading = false;
      });
    }
  }

  String _toArabicDigits(int number) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number
        .toString()
        .split('')
        .map((ch) => arabicDigits[int.parse(ch)])
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final bool showBismillah = widget.surah.id != 1 && widget.surah.id != 9;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              widget.surah.nameArabic,
              style: GoogleFonts.amiri(
                color: AppTheme.accentGold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "হিফজ কুরআন • ${widget.surah.nameBengali}",
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.text_fields,
              color: showSettings ? AppTheme.accentGold : AppTheme.textPrimary,
            ),
            tooltip: "ফন্ট সাইজ",
            onPressed: () {
              setState(() {
                showSettings = !showSettings;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (showSettings)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    "ফন্ট (${arabicFontSize.round()}):",
                    style: GoogleFonts.hindSiliguri(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.remove, color: AppTheme.accentGold),
                    onPressed: () => setState(() => arabicFontSize = (arabicFontSize > 20) ? arabicFontSize - 2 : 20),
                  ),
                  Expanded(
                    child: Slider(
                      value: arabicFontSize,
                      min: 20,
                      max: 44,
                      activeColor: AppTheme.accentGold,
                      inactiveColor: Colors.white.withOpacity(0.15),
                      onChanged: (value) async {
                        await FontSizeService.setSizes(arabic: value);
                        setState(() => arabicFontSize = FontSizeService.arabicSize);
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: AppTheme.accentGold),
                    onPressed: () async {
                      await FontSizeService.setSizes(arabic: arabicFontSize + 2);
                      setState(() => arabicFontSize = FontSizeService.arabicSize);
                    },
                  ),
                ],
              ),
            ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.accentGold))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.wifi_off_rounded, color: AppTheme.accentGold, size: 52),
                              const SizedBox(height: 14),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 15),
                              ),
                              const SizedBox(height: 18),
                              ElevatedButton(
                                onPressed: _loadSurahArabic,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.accentGold,
                                  foregroundColor: Colors.black,
                                ),
                                child: Text("আবার চেষ্টা করুন", style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _pages.length,
                        itemBuilder: (context, index) {
                          final pageEntry = _pages[index];
                          final int pageNumber = pageEntry.key;
                          final List<Ayah> pageAyahs = pageEntry.value;
                          final bool isFirstPage = index == 0;

                          return _buildMushafPageCard(
                            pageNumber: pageNumber,
                            pageAyahs: pageAyahs,
                            isFirstPage: isFirstPage,
                            showBismillah: showBismillah,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildMushafPageCard({
    required int pageNumber,
    required List<Ayah> pageAyahs,
    required bool isFirstPage,
    required bool showBismillah,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.accentGold.withOpacity(0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // পৃষ্ঠা নম্বর হেডার
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentGold.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "পৃষ্ঠা $pageNumber",
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.accentGold,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                "صفحة ${_toArabicDigits(pageNumber)}",
                style: GoogleFonts.amiri(
                  color: AppTheme.textSecondary,
                  fontSize: 16,
                ),
              ),
            ],
          ),

          if (isFirstPage) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.4)),
              ),
              child: Text(
                "سُورَةُ ${widget.surah.nameArabic}",
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  color: AppTheme.accentGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (showBismillah) ...[
              const SizedBox(height: 14),
              Text(
                "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  fontSize: arabicFontSize,
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],

          const SizedBox(height: 14),
          Divider(color: AppTheme.accentGold.withOpacity(0.25), height: 1),
          const SizedBox(height: 16),

          // শুধু আরবি আয়াত
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text.rich(
              TextSpan(
                children: pageAyahs.expand((ayah) {
                  return [
                    TextSpan(
                      text: "${ayah.arabicText} ",
                      style: GoogleFonts.amiri(
                        fontSize: arabicFontSize,
                        color: AppTheme.textPrimary,
                        height: 2.1,
                      ),
                    ),
                    TextSpan(
                      text: "﴿${_toArabicDigits(ayah.number)}﴾ ",
                      style: GoogleFonts.amiri(
                        fontSize: arabicFontSize * 0.85,
                        color: AppTheme.accentGold,
                        fontWeight: FontWeight.bold,
                        height: 2.1,
                      ),
                    ),
                  ];
                }).toList(),
              ),
              textAlign: TextAlign.justify,
            ),
          ),

          const SizedBox(height: 14),
          Divider(color: AppTheme.accentGold.withOpacity(0.2), height: 1),
          const SizedBox(height: 8),
          Text(
            "— পৃষ্ঠা $pageNumber সমাপ্ত —",
            textAlign: TextAlign.center,
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
