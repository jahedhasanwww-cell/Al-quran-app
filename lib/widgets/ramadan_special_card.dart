import 'dart:async';
import 'dart:ui';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/ramadan_duas_data.dart';
import '../services/hijri_date_service.dart';
import '../services/locale_service.dart';
import '../services/ramadan_service.dart';
import '../theme/app_theme.dart';

void showRamadanDuasDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppTheme.accentGold.withOpacity(0.4)),
      ),
      title: Row(
        children: [
          const Icon(Icons.nights_stay_rounded, color: AppTheme.accentGold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              LocaleService.t("সেহরি ও ইফতারের দোয়া", "Sehri & Iftar Duas"),
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.accentGold,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildDuaSection(sehriDua),
            const SizedBox(height: 14),
            _buildDuaSection(iftarDua),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            LocaleService.t("বন্ধ করুন", "Close"),
            style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

Widget _buildDuaSection(RamadanDua dua) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.accentGold.withOpacity(0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          LocaleService.isEnglish ? dua.titleEn : dua.titleBn,
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.accentGold,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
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
        const SizedBox(height: 8),
        Text(
          LocaleService.isEnglish ? dua.translationEn : dua.translationBn,
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textSecondary,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}

class RamadanSpecialCard extends StatefulWidget {
  final PrayerTimes prayerTimes;
  final VoidCallback onOpenCalendar;

  const RamadanSpecialCard({
    super.key,
    required this.prayerTimes,
    required this.onOpenCalendar,
  });

  @override
  State<RamadanSpecialCard> createState() => _RamadanSpecialCardState();
}

class _RamadanSpecialCardState extends State<RamadanSpecialCard> {
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 86400);
    final hrs = totalSecs ~/ 3600;
    final mins = (totalSecs % 3600) ~/ 60;
    final secs = totalSecs % 60;

    if (LocaleService.isEnglish) {
      final hh = hrs.toString().padLeft(2, '0');
      final mm = mins.toString().padLeft(2, '0');
      final ss = secs.toString().padLeft(2, '0');
      return "$hh:$mm:$ss";
    }
    final hBn = HijriDateService.toBanglaDigits(hrs.toString());
    final mBn = HijriDateService.toBanglaDigits(mins.toString());
    final sBn = HijriDateService.toBanglaDigits(secs.toString());
    if (hrs > 0) {
      return "$hBn ঘণ্টা $mBn মিনিট $sBn সেকেন্ড";
    }
    return "$mBn মিনিট $sBn সেকেন্ড";
  }

  @override
  Widget build(BuildContext context) {
    final sehriEnd = RamadanService.getSehriEndTime(widget.prayerTimes);
    final iftarTime = RamadanService.getIftarTime(widget.prayerTimes);

    final String statusLabel;
    final String countdownValue;

    if (_now.isBefore(sehriEnd)) {
      statusLabel = LocaleService.t("সেহরির বাকি:", "Sehri ends in:");
      countdownValue = _formatDuration(sehriEnd.difference(_now));
    } else if (_now.isBefore(iftarTime)) {
      statusLabel = LocaleService.t("ইফতারের বাকি:", "Iftar in:");
      countdownValue = _formatDuration(iftarTime.difference(_now));
    } else {
      final nextSehri = sehriEnd.add(const Duration(days: 1));
      statusLabel = LocaleService.t("ইফতার সম্পন্ন • পরবর্তী সেহরি:", "Iftar completed • Next Sehri:");
      countdownValue = _formatDuration(nextSehri.difference(_now));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF1E1B4B).withOpacity(0.75),
                const Color(0xFF064E3B).withOpacity(0.75),
                AppTheme.accentGold.withOpacity(0.22),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppTheme.accentGold.withOpacity(0.55),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentGold.withOpacity(0.16),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // হেডার: চাঁদ/তারকা + শিরোনাম + ৩০ দিনের ক্যালেন্ডার আইকন
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.mosque_rounded, color: AppTheme.accentGold, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              LocaleService.t("রমজান স্পেশাল", "Ramadan Special"),
                              style: GoogleFonts.hindSiliguri(
                                color: AppTheme.accentGold,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(Icons.auto_awesome_rounded, color: AppTheme.accentGold, size: 15),
                          ],
                        ),
                        Text(
                          LocaleService.t("সেহরি ও ইফতারের সময়সূচি", "Sehri & Iftar Schedule"),
                          style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: LocaleService.t("৩০ দিনের ক্যালেন্ডার", "30-Day Calendar"),
                    onPressed: widget.onOpenCalendar,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, color: AppTheme.accentGold, size: 20),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // লাইভ কাউন্টডাউন ব্যাজ
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.32),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.timer_rounded, color: AppTheme.accentGold, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        "$statusLabel $countdownValue",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.hindSiliguri(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // সেহরি ও ইফতারের সময় কার্ড
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Text(
                            LocaleService.t("সেহরির শেষ সময়", "Sehri Ends"),
                            style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 11.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            LocaleService.formatPrayerTime(sehriEnd),
                            style: GoogleFonts.hindSiliguri(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Text(
                            LocaleService.t("ইফতারের সময়", "Iftar Time"),
                            style: GoogleFonts.hindSiliguri(color: Colors.white70, fontSize: 11.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            LocaleService.formatPrayerTime(iftarTime),
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.accentGold,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // নিচের অ্যাকশন বাটন: দোয়া + ৩০ দিনের ক্যালেন্ডার
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accentGold,
                        side: BorderSide(color: AppTheme.accentGold.withOpacity(0.55)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 16),
                      label: Text(
                        LocaleService.t("সেহরি ও ইফতারের দোয়া", "Sehri & Iftar Duas"),
                        style: GoogleFonts.hindSiliguri(fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => showRamadanDuasDialog(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
