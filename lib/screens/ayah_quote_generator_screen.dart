import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/arabic_font_service.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class _QuoteTheme {
  final String nameBn;
  final List<Color> gradient;
  final Color textColor;
  final Color accentColor;

  const _QuoteTheme(this.nameBn, this.gradient, this.textColor, this.accentColor);
}

class AyahQuoteGeneratorScreen extends StatefulWidget {
  final String arabicText;
  final String translationText;
  final String referenceText;

  const AyahQuoteGeneratorScreen({
    super.key,
    required this.arabicText,
    required this.translationText,
    required this.referenceText,
  });

  @override
  State<AyahQuoteGeneratorScreen> createState() => _AyahQuoteGeneratorScreenState();
}

class _AyahQuoteGeneratorScreenState extends State<AyahQuoteGeneratorScreen> {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');
  final GlobalKey _repaintKey = GlobalKey();

  static const List<_QuoteTheme> _themes = [
    _QuoteTheme("Emerald", [Color(0xFF064E3B), Color(0xFF0F172A)], Colors.white, Color(0xFFF59E0B)),
    _QuoteTheme("Midnight", [Color(0xFF1E1B4B), Color(0xFF0F172A)], Colors.white, Color(0xFF38BDF8)),
    _QuoteTheme("Gold", [Color(0xFF451A03), Color(0xFF1C1917)], Colors.white, Color(0xFFFBBF24)),
    _QuoteTheme("Teal", [Color(0xFF115E59), Color(0xFF042F2E)], Colors.white, Color(0xFF34D399)),
    _QuoteTheme("Parchment", [Color(0xFFFEF3C7), Color(0xFFFDE68A)], Color(0xFF1E293B), Color(0xFF065F46)),
  ];

  int _selectedTheme = 0;
  bool _isBusy = false;

  Future<Uint8List?> _capturePngBytes() async {
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _shareQuote() async {
    setState(() => _isBusy = true);
    final bytes = await _capturePngBytes();
    if (bytes != null) {
      try {
        await _utilsChannel.invokeMethod('shareImageBytes', {
          'bytes': bytes,
          'text': '${widget.translationText} — ${widget.referenceText}',
        });
      } catch (_) {}
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Future<void> _saveToGallery() async {
    setState(() => _isBusy = true);
    final bytes = await _capturePngBytes();
    bool ok = false;
    if (bytes != null) {
      try {
        final res = await _utilsChannel.invokeMethod<bool>('saveImageToGallery', {
          'bytes': bytes,
          'fileName': 'AlQuran_${DateTime.now().millisecondsSinceEpoch}.png',
        });
        ok = res == true;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: AppTheme.surface,
        content: Text(
          ok
              ? LocaleService.t("গ্যালারিতে সফলভাবে সেভ হয়েছে!", "Saved to Gallery successfully!")
              : LocaleService.t("সেভ করতে সমস্যা হয়েছে। শেয়ার বাটন ব্যবহার করুন।", "Could not save. Please use Share."),
          style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _themes[_selectedTheme];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("আয়াত ইমেজ জেনারেটর", "Ayah Quote Generator"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quote Preview wrapped in RepaintBoundary
            RepaintBoundary(
              key: _repaintKey,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: t.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: t.accentColor.withOpacity(0.55), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome_rounded, color: t.accentColor, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          LocaleService.t("আল-কুরআন", "AL-QURAN"),
                          style: GoogleFonts.hindSiliguri(
                            color: t.accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.auto_awesome_rounded, color: t.accentColor, size: 16),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      widget.arabicText,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: ArabicFontService.textStyle(
                        fontSize: 26,
                        color: t.textColor,
                        height: 1.9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      color: t.accentColor.withOpacity(0.35),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.translationText,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.hindSiliguri(
                        color: t.textColor.withOpacity(0.92),
                        fontSize: 15.5,
                        height: 1.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "— ${widget.referenceText}",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.hindSiliguri(
                        color: t.accentColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ব্যাকগ্রাউন্ড থিম সিলেক্টর
            Text(
              LocaleService.t("ব্যাকগ্রাউন্ড থিম বেছে নিন", "Choose Background Theme"),
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(_themes.length, (idx) {
                final th = _themes[idx];
                final selected = idx == _selectedTheme;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTheme = idx),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: th.gradient),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? AppTheme.accentGold : Colors.white24,
                        width: selected ? 3 : 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(Icons.check_rounded, color: th.accentColor)
                        : null,
                  ),
                );
              }),
            ),

            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.download_rounded, color: AppTheme.primary),
                    label: Text(
                      LocaleService.t("গ্যালারিতে সেভ", "Save Image"),
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                    ),
                    onPressed: _isBusy ? null : _saveToGallery,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: _isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.share_rounded),
                    label: Text(
                      LocaleService.t("শেয়ার করুন", "Share Quote"),
                      style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 14.5),
                    ),
                    onPressed: _isBusy ? null : _shareQuote,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
