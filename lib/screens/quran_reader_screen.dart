import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import '../models/surah_model.dart';
import '../models/ayah_model.dart';
import '../services/arabic_font_service.dart';
import '../services/bookmark_service.dart';
import '../services/feedback_service.dart';
import '../services/font_size_service.dart';
import '../services/locale_service.dart';
import '../services/quran_api_service.dart';
import '../services/reading_tracker_service.dart';
import '../theme/app_theme.dart';
import 'ayah_quote_generator_screen.dart';

class QuranReaderScreen extends StatefulWidget {
  final Surah surah;
  final int? initialAyahNumber;
  final double? initialScrollOffset;

  const QuranReaderScreen({
    super.key,
    required this.surah,
    this.initialAyahNumber,
    this.initialScrollOffset,
  });

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late AudioPlayer _audioPlayer;
  late DateTime _sessionStart;

  late double arabicFontSize;
  late double banglaFontSize;
  bool showSettings = false;
  bool _hasAudioError = false;

  final ScrollController _scrollController = ScrollController();
  double _lastSavedOffset = 0.0;
  int _currentVisibleAyah = 1;
  int _currentVisiblePage = 1;
  Map<int, QuranBookmark> _surahBookmarks = {};

  bool _isRepeat = false;
  Timer? _sleepTimer;
  int _sleepRemainingSec = 0;

  bool _isLoadingAyahs = true;
  String? _ayahError;
  List<Ayah> _ayahs = [];

  bool _wordByWordEnabled = false;
  bool _isLoadingWbw = false;
  Map<int, List<QuranWord>> _wbwMap = {};

  @override
  void initState() {
    super.initState();
    arabicFontSize = FontSizeService.arabicSize;
    banglaFontSize = FontSizeService.banglaSize;
    _sessionStart = DateTime.now();
    _audioPlayer = AudioPlayer();
    _scrollController.addListener(_onScrollChanged);
    _loadBookmarks();
    _loadAyahs();
    _initAudio();
  }

  Future<void> _loadAyahs() async {
    setState(() {
      _isLoadingAyahs = true;
      _ayahError = null;
    });
    try {
      final list = await QuranApiService.getSurahWithTranslation(widget.surah.id);
      final int firstPage = list.isNotEmpty ? list.first.page : 1;
      ReadingTrackerService.saveLastRead(
        isHifzMode: false,
        surahId: widget.surah.id,
        surahName: widget.surah.nameBengali,
        page: firstPage,
      );
      if (!mounted) return;
      setState(() {
        _ayahs = list;
        _isLoadingAyahs = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients || list.isEmpty) return;
        final maxExt = _scrollController.position.maxScrollExtent;
        if (widget.initialScrollOffset != null && widget.initialScrollOffset! > 0) {
          _scrollController.jumpTo(widget.initialScrollOffset!.clamp(0.0, maxExt));
        } else if (widget.initialAyahNumber != null && widget.initialAyahNumber! > 1) {
          final idx = (widget.initialAyahNumber! - 1).clamp(0, list.length - 1);
          final ratio = idx / list.length;
          final target = (maxExt * ratio).clamp(0.0, maxExt);
          _scrollController.jumpTo(target);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ayahError = "আয়াত লোড করতে ইন্টারনেট সংযোগ প্রয়োজন।\nআবার চেষ্টা করুন।";
        _isLoadingAyahs = false;
      });
    }
  }

  Future<void> _initAudio() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      final surahCode = widget.surah.id.toString().padLeft(3, '0');
      final url = "https://download.quranicaudio.com/quran/mishaari_raashid_al_3afaasee/$surahCode.mp3";
      await _audioPlayer.setUrl(url);
      if (mounted) {
        setState(() {
          _hasAudioError = false;
        });
      }
    } catch (e) {
      debugPrint("অডিও লোড করতে সমস্যা হয়েছে: $e");
      if (mounted) {
        setState(() {
          _hasAudioError = true;
        });
      }
    }
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients || _ayahs.isEmpty) return;
    final offset = _scrollController.offset;
    final maxExt = _scrollController.position.maxScrollExtent;
    final ratio = maxExt > 0 ? (offset / maxExt).clamp(0.0, 1.0) : 0.0;
    final idx = (ratio * (_ayahs.length - 1)).round().clamp(0, _ayahs.length - 1);
    _lastSavedOffset = offset;
    _currentVisibleAyah = _ayahs[idx].number;
    _currentVisiblePage = _ayahs[idx].page;
  }

  @override
  void dispose() {
    if (_ayahs.isNotEmpty) {
      ReadingTrackerService.saveLastRead(
        isHifzMode: false,
        surahId: widget.surah.id,
        surahName: widget.surah.nameBengali,
        page: _currentVisiblePage,
        ayahNumber: _currentVisibleAyah,
        scrollOffset: _lastSavedOffset,
      );
    }
    final elapsed = DateTime.now().difference(_sessionStart).inSeconds;
    ReadingTrackerService.addReadingSeconds(elapsed);
    _sleepTimer?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadBookmarks() async {
    final all = await BookmarkService.getAll();
    final Map<int, QuranBookmark> map = {};
    for (final b in all) {
      if (b.surahId == widget.surah.id) {
        map[b.ayahNumber] = b;
      }
    }
    if (mounted) setState(() => _surahBookmarks = map);
  }

  Future<void> _toggleBookmark(Ayah ayah) async {
    if (_surahBookmarks.containsKey(ayah.number)) {
      await BookmarkService.removeBookmark(widget.surah.id, ayah.number);
    } else {
      await BookmarkService.saveBookmark(
        surahId: widget.surah.id,
        surahName: widget.surah.nameBengali,
        ayahNumber: ayah.number,
        arabicPreview: ayah.arabicText,
      );
    }
    await _loadBookmarks();
  }

  void _showNoteDialog(Ayah ayah) {
    final existing = _surahBookmarks[ayah.number];
    final ctrl = TextEditingController(text: existing?.noteText ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          "${LocaleService.t('প্রাইভেট নোট', 'Private Note')} (${ayah.number})",
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          style: TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: LocaleService.t("এই আয়াত সম্পর্কে নোট লিখুন...", "Write a note for this Ayah..."),
            hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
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
              Navigator.pop(ctx);
              await BookmarkService.saveBookmark(
                surahId: widget.surah.id,
                surahName: widget.surah.nameBengali,
                ayahNumber: ayah.number,
                arabicPreview: ayah.arabicText,
                noteText: ctrl.text,
              );
              await _loadBookmarks();
            },
            child: Text(LocaleService.t("সেভ করুন", "Save"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _changeFontSize(bool increase) async {
    if (increase) {
      await FontSizeService.increaseBoth();
    } else {
      await FontSizeService.decreaseBoth();
    }
    setState(() {
      arabicFontSize = FontSizeService.arabicSize;
      banglaFontSize = FontSizeService.banglaSize;
    });
  }

  Future<void> _toggleRepeat() async {
    final next = !_isRepeat;
    setState(() => _isRepeat = next);
    await _audioPlayer.setLoopMode(next ? LoopMode.one : LoopMode.off);
  }

  void _startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes <= 0) {
      setState(() => _sleepRemainingSec = 0);
      return;
    }
    setState(() => _sleepRemainingSec = minutes * 60);
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_sleepRemainingSec <= 1) {
        timer.cancel();
        _audioPlayer.stop();
        setState(() => _sleepRemainingSec = 0);
      } else {
        setState(() => _sleepRemainingSec--);
      }
    });
  }

  void _showSleepTimerDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.bedtime_rounded, color: AppTheme.accentGold),
            const SizedBox(width: 8),
            Text(
              LocaleService.t("স্লিপ টাইমার", "Sleep Timer"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [0, 10, 15, 30, 45, 60].map((m) {
            return ListTile(
              dense: true,
              title: Text(
                m == 0
                    ? LocaleService.t("টাইমার বন্ধ করুন", "Turn Off Timer")
                    : LocaleService.t("$m মিনিট পর বন্ধ হবে", "Stop after $m minutes"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _startSleepTimer(m);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _seekRelative(int seconds) async {
    final current = _audioPlayer.position;
    final total = _audioPlayer.duration ?? Duration.zero;
    if (total == Duration.zero) return;
    final targetMs = (current.inMilliseconds + seconds * 1000).clamp(0, total.inMilliseconds);
    await _audioPlayer.seek(Duration(milliseconds: targetMs));
  }

  @override
  Widget build(BuildContext context) {
    final bool showBismillahBanner = widget.surah.id != 1 && widget.surah.id != 9;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              widget.surah.nameBengali,
              style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              widget.surah.nameArabic,
              style: GoogleFonts.amiri(color: AppTheme.accentGold, fontSize: 16),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.translate_rounded,
              color: _wordByWordEnabled ? AppTheme.accentGold : AppTheme.textPrimary,
            ),
            tooltip: LocaleService.t("শব্দে শব্দে অর্থ", "Word-by-Word"),
            onPressed: _toggleWordByWord,
          ),
          IconButton(
            icon: Icon(
              Icons.text_fields,
              color: showSettings ? AppTheme.primary : AppTheme.textPrimary,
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border(
                  bottom: BorderSide(color: AppTheme.dividerColor),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    LocaleService.t("ফন্ট সাইজ", "Font Size"),
                    style: GoogleFonts.hindSiliguri(
                      fontSize: 13.5,
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      side: const BorderSide(color: AppTheme.primary),
                    ),
                    onPressed: () => _changeFontSize(false),
                    child: Text("A-", style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: Slider(
                      value: arabicFontSize,
                      min: 18,
                      max: 44,
                      activeColor: AppTheme.primary,
                      inactiveColor: AppTheme.dividerColor,
                      onChanged: (value) async {
                        final delta = value - arabicFontSize;
                        await FontSizeService.setSizes(
                          arabic: value,
                          bangla: banglaFontSize + delta * 0.5,
                        );
                        setState(() {
                          arabicFontSize = FontSizeService.arabicSize;
                          banglaFontSize = FontSizeService.banglaSize;
                        });
                      },
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      side: const BorderSide(color: AppTheme.primary),
                    ),
                    onPressed: () => _changeFontSize(true),
                    child: Text("A+", style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

          Expanded(
            child: _isLoadingAyahs
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : _ayahError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.wifi_off_rounded, color: AppTheme.accentGold, size: 52),
                              const SizedBox(height: 14),
                              Text(
                                _ayahError!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 15),
                              ),
                              const SizedBox(height: 18),
                              ElevatedButton(
                                onPressed: _loadAyahs,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text("আবার চেষ্টা করুন", style: GoogleFonts.hindSiliguri()),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 160),
                        itemCount: _ayahs.length + (showBismillahBanner ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (showBismillahBanner && index == 0) {
                            return _buildBismillahCard();
                          }
                          final ayah = _ayahs[showBismillahBanner ? index - 1 : index];
                          return _buildAyahCard(ayah);
                        },
                      ),
          ),
        ],
      ),
      bottomSheet: _buildAudioPlayer(),
    );
  }

  Future<void> _toggleWordByWord() async {
    final nextVal = !_wordByWordEnabled;
    setState(() => _wordByWordEnabled = nextVal);
    if (nextVal && _wbwMap.isEmpty && !_isLoadingWbw) {
      setState(() => _isLoadingWbw = true);
      try {
        final data = await QuranApiService.getSurahWordByWord(
          widget.surah.id,
          isEnglish: LocaleService.isEnglish,
        );
        if (mounted) {
          setState(() {
            _wbwMap = data;
            _isLoadingWbw = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isLoadingWbw = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              backgroundColor: AppTheme.surface,
              content: Text(
                LocaleService.t(
                  "শব্দে শব্দে অর্থ লোড করতে ইন্টারনেট সংযোগ প্রয়োজন।",
                  "Internet connection required for Word-by-Word translation.",
                ),
                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
              ),
            ),
          );
        }
      }
    }
  }

  void _showWordPopup(QuranWord word, int ayahNumber) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.accentGold.withOpacity(0.4)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              word.arabic,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.amiri(
                color: AppTheme.accentGold,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (word.transliteration.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                word.transliteration,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
            const Divider(color: Colors.white12, height: 22),
            Text(
              word.translation.isNotEmpty
                  ? word.translation
                  : LocaleService.t("অর্থ পাওয়া যায়নি", "Meaning unavailable"),
              textAlign: TextAlign.center,
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "${widget.surah.nameBengali} • ${LocaleService.t('আয়াত', 'Ayah')} $ayahNumber",
              style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LocaleService.t("বন্ধ করুন", "Close"),
              style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showTafsirBottomSheet(Ayah ayah) {
    int selectedTafsirId = LocaleService.isEnglish ? 169 : 164;
    Future<TafsirResult> future = QuranApiService.getAyahTafsir(
      surahId: widget.surah.id,
      ayahNumber: ayah.number,
      tafsirId: selectedTafsirId,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void switchTafsir(int id) {
            setSheetState(() {
              selectedTafsirId = id;
              future = QuranApiService.getAyahTafsir(
                surahId: widget.surah.id,
                ayahNumber: ayah.number,
                tafsirId: id,
              );
            });
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollController) => Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.auto_stories_rounded, color: AppTheme.accentGold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${LocaleService.t('তাফসীর', 'Tafsir')} — ${widget.surah.nameBengali} (${ayah.number})",
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  // তাফসীর সোর্স চিপস
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          selected: selectedTafsirId == 164,
                          selectedColor: AppTheme.primary,
                          backgroundColor: Colors.black26,
                          label: Text(
                            "ইবনে কাসীর (বাংলা)",
                            style: GoogleFonts.hindSiliguri(
                              color: selectedTafsirId == 164 ? Colors.white : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onSelected: (_) => switchTafsir(164),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          selected: selectedTafsirId == 166,
                          selectedColor: AppTheme.primary,
                          backgroundColor: Colors.black26,
                          label: Text(
                            "আবু বকর যাকারিয়া (বাংলা)",
                            style: GoogleFonts.hindSiliguri(
                              color: selectedTafsirId == 166 ? Colors.white : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onSelected: (_) => switchTafsir(166),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          selected: selectedTafsirId == 169,
                          selectedColor: AppTheme.primary,
                          backgroundColor: Colors.black26,
                          label: Text(
                            "Ibn Kathir (EN)",
                            style: GoogleFonts.poppins(
                              color: selectedTafsirId == 169 ? Colors.white : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onSelected: (_) => switchTafsir(169),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: FutureBuilder<TafsirResult>(
                      future: future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
                        }
                        if (snapshot.hasError || !snapshot.hasData) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.wifi_off_rounded, color: AppTheme.accentGold, size: 42),
                                const SizedBox(height: 10),
                                Text(
                                  LocaleService.t(
                                    "তাফসীর লোড করা যায়নি। ইন্টারনেট সংযোগ যাচাই করুন।",
                                    "Could not load Tafsir. Check your internet connection.",
                                  ),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          );
                        }
                        final tafsir = snapshot.data!;
                        return ListView(
                          controller: scrollController,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: Colors.black26,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    ayah.arabicText,
                                    textAlign: TextAlign.right,
                                    textDirection: TextDirection.rtl,
                                    style: GoogleFonts.amiri(color: AppTheme.textPrimary, fontSize: 22, height: 1.8),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    ayah.bengaliText,
                                    style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13.5, height: 1.5),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              tafsir.resourceName,
                              style: GoogleFonts.hindSiliguri(
                                color: AppTheme.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tafsir.text,
                              style: GoogleFonts.hindSiliguri(
                                color: AppTheme.textPrimary,
                                fontSize: 15,
                                height: 1.7,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBismillahCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      ),
      child: Text(
        "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: GoogleFonts.amiri(
          fontSize: 26,
          color: AppTheme.accentGold,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAyahCard(Ayah ayah) {
    final words = _wbwMap[ayah.number];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.initialAyahNumber == ayah.number
              ? AppTheme.accentGold
              : AppTheme.dividerColor,
          width: widget.initialAyahNumber == ayah.number ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_wordByWordEnabled && _isLoadingWbw)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: AppTheme.accentGold,
                backgroundColor: Colors.white12,
              ),
            ),
          if (_wordByWordEnabled && words != null && words.isNotEmpty)
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                spacing: 8,
                runSpacing: 10,
                alignment: WrapAlignment.start,
                children: words.map((w) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _showWordPopup(w, ayah.number),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.primary.withOpacity(0.22)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            w.arabic,
                            style: ArabicFontService.textStyle(
                              fontSize: (arabicFontSize - 2).clamp(18.0, 36.0),
                              color: AppTheme.textPrimary,
                              height: 1.4,
                            ),
                          ),
                          if (w.translation.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              w.translation,
                              textDirection: TextDirection.ltr,
                              style: GoogleFonts.hindSiliguri(
                                fontSize: 11,
                                color: AppTheme.accentGold,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            )
          else
            Text(
              ayah.arabicText,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: ArabicFontService.textStyle(
                fontSize: arabicFontSize,
                color: AppTheme.textPrimary,
                height: 1.8,
              ),
            ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withOpacity(0.1), thickness: 1),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    ayah.number.toString(),
                    style: GoogleFonts.poppins(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ayah.bengaliText,
                  style: GoogleFonts.hindSiliguri(
                    fontSize: banglaFontSize,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_surahBookmarks[ayah.number]?.noteText.isNotEmpty ?? false) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.subtleSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sticky_note_2_outlined, color: AppTheme.accentGold, size: 15),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _surahBookmarks[ayah.number]!.noteText,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // বুকমার্ক + নোট + তাফসীর অ্যাকশন বার
          Row(
            children: [
              IconButton(
                tooltip: LocaleService.t("বুকমার্ক", "Bookmark"),
                icon: Icon(
                  _surahBookmarks.containsKey(ayah.number)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: _surahBookmarks.containsKey(ayah.number)
                      ? AppTheme.accentGold
                      : AppTheme.textSecondary,
                  size: 22,
                ),
                onPressed: () => _toggleBookmark(ayah),
              ),
              IconButton(
                tooltip: LocaleService.t("প্রাইভেট নোট", "Private Note"),
                icon: Icon(
                  Icons.edit_note_rounded,
                  color: (_surahBookmarks[ayah.number]?.noteText.isNotEmpty ?? false)
                      ? AppTheme.primary
                      : AppTheme.textSecondary,
                  size: 22,
                ),
                onPressed: () => _showNoteDialog(ayah),
              ),
              IconButton(
                tooltip: LocaleService.t("ইমেজ শেয়ার", "Share Quote Image"),
                icon: Icon(Icons.share_rounded, color: AppTheme.textSecondary, size: 20),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AyahQuoteGeneratorScreen(
                        arabicText: ayah.arabicText,
                        translationText: ayah.bengaliText,
                        referenceText: "${widget.surah.nameBengali} (${widget.surah.id}:${ayah.number})",
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: LocaleService.t("ভুল রিপোর্ট করুন", "Report Mistake"),
                icon: Icon(Icons.flag_outlined, color: AppTheme.textSecondary, size: 20),
                onPressed: () => FeedbackService.showReportDialog(
                  context,
                  contextTitle: "${widget.surah.nameBengali} (${widget.surah.id}:${ayah.number})",
                  surahId: widget.surah.id,
                  ayahNumber: ayah.number,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.primary.withOpacity(0.12),
                  foregroundColor: AppTheme.accentGold,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: Text(
                  LocaleService.t("তাফসীর দেখুন", "Read Tafsir"),
                  style: GoogleFonts.hindSiliguri(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _showTafsirBottomSheet(ayah),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlayer() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StreamBuilder<Duration>(
              stream: _audioPlayer.positionStream,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                final duration = _audioPlayer.duration ?? Duration.zero;
                final double progress = duration.inMilliseconds > 0
                    ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                    : 0.0;

                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatDuration(position), style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                        if (_sleepRemainingSec > 0)
                          Text("⏱ ${_formatDuration(Duration(seconds: _sleepRemainingSec))}", style: TextStyle(fontSize: 10, color: AppTheme.accentGold, fontWeight: FontWeight.bold)),
                        Text(_formatDuration(duration), style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "মিশারী রাশিদ আল-আফাসী",
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _hasAudioError ? "ইন্টারনেট সংযোগ চেক করুন" : "সূরা ${widget.surah.nameBengali}",
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.hindSiliguri(
                          color: _hasAudioError ? AppTheme.accentGold : AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isRepeat ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                        color: _isRepeat ? AppTheme.accentGold : AppTheme.textSecondary,
                        size: 20,
                      ),
                      tooltip: LocaleService.t("রিপিট", "Repeat"),
                      onPressed: _toggleRepeat,
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.bedtime_rounded,
                        color: _sleepRemainingSec > 0 ? AppTheme.accentGold : AppTheme.textSecondary,
                        size: 20,
                      ),
                      tooltip: LocaleService.t("স্লিপ টাইমার", "Sleep Timer"),
                      onPressed: _showSleepTimerDialog,
                    ),
                    IconButton(
                      icon: Icon(Icons.replay_10, color: AppTheme.textSecondary, size: 22),
                      tooltip: "১০ সেকেন্ড পেছনে",
                      onPressed: () => _seekRelative(-10),
                    ),
                    StreamBuilder<PlayerState>(
                      stream: _audioPlayer.playerStateStream,
                      builder: (context, snapshot) {
                        final playerState = snapshot.data;
                        final processingState = playerState?.processingState;
                        final playing = playerState?.playing;

                        if (processingState == ProcessingState.loading ||
                            processingState == ProcessingState.buffering) {
                          return const SizedBox(
                            width: 48,
                            height: 48,
                            child: Padding(
                              padding: EdgeInsets.all(12.0),
                              child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2),
                            ),
                          );
                        } else if (processingState == ProcessingState.completed) {
                          return Container(
                            decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                            child: IconButton(
                              iconSize: 32,
                              icon: const Icon(Icons.replay, color: Colors.white),
                              onPressed: () async {
                                await _audioPlayer.seek(Duration.zero);
                                await _audioPlayer.play();
                              },
                            ),
                          );
                        } else if (playing != true) {
                          return Container(
                            decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                            child: IconButton(
                              iconSize: 32,
                              icon: const Icon(Icons.play_arrow, color: Colors.white),
                              onPressed: () async {
                                if (_hasAudioError) {
                                  await _initAudio();
                                }
                                await _audioPlayer.play();
                              },
                            ),
                          );
                        } else {
                          return Container(
                            decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                            child: IconButton(
                              iconSize: 32,
                              icon: const Icon(Icons.pause, color: Colors.white),
                              onPressed: _audioPlayer.pause,
                            ),
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.forward_10, color: AppTheme.textSecondary),
                      tooltip: "১০ সেকেন্ড সামনে",
                      onPressed: () => _seekRelative(10),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(d.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(d.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}
