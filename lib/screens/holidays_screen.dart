import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class _HolidayItem {
  final String nameBn;
  final String nameEn;
  final String categoryBn;
  final String categoryEn;
  final DateTime date;
  final Color color;

  const _HolidayItem({
    required this.nameBn,
    required this.nameEn,
    required this.categoryBn,
    required this.categoryEn,
    required this.date,
    required this.color,
  });
}

class HolidaysScreen extends StatelessWidget {
  const HolidaysScreen({super.key});

  List<_HolidayItem> _buildUpcomingHolidays() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final rawList = <_HolidayItem>[
      _HolidayItem(nameBn: "বিজয় দিবস (বাংলাদেশ)", nameEn: "Victory Day (Bangladesh)", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2026, 12, 16), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "শবে মিরাজ", nameEn: "Shab-e-Miraj", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 1, 6), color: AppTheme.primary),
      _HolidayItem(nameBn: "শবে বরাত", nameEn: "Shab-e-Barat", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 1, 24), color: AppTheme.primary),
      _HolidayItem(nameBn: "পবিত্র রমজান শুরু", nameEn: "Start of Ramadan", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 2, 8), color: AppTheme.primary),
      _HolidayItem(nameBn: "আন্তর্জাতিক মাতৃভাষা দিবস", nameEn: "International Mother Language Day", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2027, 2, 21), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "সৌদি প্রতিষ্ঠা দিবস", nameEn: "Saudi Founding Day", categoryBn: "সৌদি ছুটি", categoryEn: "Saudi Holiday", date: DateTime(2027, 2, 22), color: AppTheme.accentGold),
      _HolidayItem(nameBn: "শবে কদর", nameEn: "Laylat al-Qadr", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 3, 6), color: AppTheme.primary),
      _HolidayItem(nameBn: "পবিত্র ঈদুল ফিতর", nameEn: "Eid al-Fitr", categoryBn: "ইসলামিক ও সৌদি ছুটি", categoryEn: "Islamic & Saudi Holiday", date: DateTime(2027, 3, 10), color: AppTheme.primary),
      _HolidayItem(nameBn: "স্বাধীনতা দিবস (বাংলাদেশ)", nameEn: "Independence Day (Bangladesh)", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2027, 3, 26), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "পহেলা বৈশাখ", nameEn: "Pohela Boishakh", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2027, 4, 14), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "আন্তর্জাতিক শ্রমিক দিবস", nameEn: "International Workers Day", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2027, 5, 1), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "পবিত্র আরাফা দিবস", nameEn: "Day of Arafah", categoryBn: "ইসলামিক ও সৌদি ছুটি", categoryEn: "Islamic & Saudi Holiday", date: DateTime(2027, 5, 16), color: AppTheme.primary),
      _HolidayItem(nameBn: "পবিত্র ঈদুল আযহা", nameEn: "Eid al-Adha", categoryBn: "ইসলামিক ও সৌদি ছুটি", categoryEn: "Islamic & Saudi Holiday", date: DateTime(2027, 5, 17), color: AppTheme.primary),
      _HolidayItem(nameBn: "হিজরি নববর্ষ (১ মুহাররম)", nameEn: "Islamic New Year", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 6, 7), color: AppTheme.primary),
      _HolidayItem(nameBn: "পবিত্র আশুরা (১০ মুহাররম)", nameEn: "Day of Ashura", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 6, 16), color: AppTheme.primary),
      _HolidayItem(nameBn: "ঈদে মিলাদুন্নবী (সাঃ)", nameEn: "Eid-e-Milad-un-Nabi", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2027, 8, 15), color: AppTheme.primary),
      _HolidayItem(nameBn: "সৌদি জাতীয় দিবস", nameEn: "Saudi National Day", categoryBn: "সৌদি ছুটি", categoryEn: "Saudi Holiday", date: DateTime(2027, 9, 23), color: AppTheme.accentGold),
      _HolidayItem(nameBn: "বিজয় দিবস (বাংলাদেশ)", nameEn: "Victory Day (Bangladesh)", categoryBn: "এশীয় ছুটি", categoryEn: "Asian Holiday", date: DateTime(2027, 12, 16), color: const Color(0xFF38BDF8)),
      _HolidayItem(nameBn: "পবিত্র রমজান শুরু", nameEn: "Start of Ramadan", categoryBn: "ইসলামিক ছুটি", categoryEn: "Islamic Holiday", date: DateTime(2028, 1, 28), color: AppTheme.primary),
      _HolidayItem(nameBn: "সৌদি প্রতিষ্ঠা দিবস", nameEn: "Saudi Founding Day", categoryBn: "সৌদি ছুটি", categoryEn: "Saudi Holiday", date: DateTime(2028, 2, 22), color: AppTheme.accentGold),
      _HolidayItem(nameBn: "পবিত্র ঈদুল ফিতর", nameEn: "Eid al-Fitr", categoryBn: "ইসলামিক ও সৌদি ছুটি", categoryEn: "Islamic & Saudi Holiday", date: DateTime(2028, 2, 27), color: AppTheme.primary),
      _HolidayItem(nameBn: "পবিত্র ঈদুল আযহা", nameEn: "Eid al-Adha", categoryBn: "ইসলামিক ও সৌদি ছুটি", categoryEn: "Islamic & Saudi Holiday", date: DateTime(2028, 5, 5), color: AppTheme.primary),
      _HolidayItem(nameBn: "সৌদি জাতীয় দিবস", nameEn: "Saudi National Day", categoryBn: "সৌদি ছুটি", categoryEn: "Saudi Holiday", date: DateTime(2028, 9, 23), color: AppTheme.accentGold),
    ];

    final upcoming = rawList.where((h) => !h.date.isBefore(today)).toList();
    upcoming.sort((a, b) => a.date.compareTo(b.date));
    return upcoming;
  }

  @override
  Widget build(BuildContext context) {
    final holidays = _buildUpcomingHolidays();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("ছুটি ও দিবস", "Holidays"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: holidays.length,
        itemBuilder: (context, index) {
          final item = holidays[index];
          final int daysLeft = item.date.difference(today).inDays;
          final String dateStr = DateFormat('dd MMM yyyy').format(item.date);
          final String daysStr = daysLeft == 0
              ? LocaleService.t("আজ!", "Today!")
              : LocaleService.t("আর $daysLeft দিন বাকি", "$daysLeft days left");

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: item.color.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.event_available_rounded, color: item.color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocaleService.isEnglish ? item.nameEn : item.nameBn,
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "${LocaleService.isEnglish ? item.categoryEn : item.categoryBn} • $dateStr",
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        daysStr,
                        style: GoogleFonts.hindSiliguri(
                          color: item.color,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
