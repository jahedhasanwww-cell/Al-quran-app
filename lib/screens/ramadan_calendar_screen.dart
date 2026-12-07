import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/hijri_date_service.dart';
import '../services/locale_service.dart';
import '../services/ramadan_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ramadan_special_card.dart';

class RamadanCalendarScreen extends StatelessWidget {
  final double lat;
  final double lng;

  const RamadanCalendarScreen({
    super.key,
    required this.lat,
    required this.lng,
  });

  @override
  Widget build(BuildContext context) {
    final startInfo = RamadanService.findRamadanStart(DateTime.now());
    final schedule = RamadanService.build30DaySchedule(lat: lat, lng: lng);
    final yearLabel = LocaleService.isEnglish
        ? "${startInfo.hijriYear} AH"
        : "${HijriDateService.toBanglaDigits(startInfo.hijriYear.toString())} হিজরি";

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("রমজান ক্যালেন্ডার ($yearLabel)", "Ramadan Calendar ($yearLabel)"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_rounded, color: AppTheme.accentGold),
            tooltip: LocaleService.t("সেহরি ও ইফতারের দোয়া", "Sehri & Iftar Duas"),
            onPressed: () => showRamadanDuasDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // টেবিল হেডার
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primary.withOpacity(0.45)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    LocaleService.t("রমজান", "Day"),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.accentGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    LocaleService.t("তারিখ", "Date"),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.accentGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    LocaleService.t("সেহরি শেষ", "Sehri"),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.accentGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    LocaleService.t("ইফতার", "Iftar"),
                    textAlign: TextAlign.end,
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.accentGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ৩০ দিনের তালিকা
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
              itemCount: schedule.length,
              itemBuilder: (context, idx) {
                final day = schedule[idx];
                final dayText = LocaleService.isEnglish
                    ? "${day.ramadanDay}"
                    : HijriDateService.toBanglaDigits("${day.ramadanDay}");
                final dateText = DateFormat('dd MMM').format(day.gregorianDate);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: day.isToday ? AppTheme.primary.withOpacity(0.22) : AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: day.isToday
                          ? AppTheme.accentGold
                          : Colors.white.withOpacity(0.06),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          dayText,
                          style: GoogleFonts.hindSiliguri(
                            color: day.isToday ? AppTheme.accentGold : AppTheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          dateText,
                          style: GoogleFonts.poppins(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          LocaleService.formatPrayerTime(day.sehriEnd),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          LocaleService.formatPrayerTime(day.iftarTime),
                          textAlign: TextAlign.end,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.accentGold,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
