import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/seerah_data.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class SeerahTimelineScreen extends StatelessWidget {
  const SeerahTimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("নবীজীর (সা.) জীবনী টাইমলাইন", "Seerah Timeline"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        itemCount: seerahTimelineEvents.length,
        itemBuilder: (context, idx) {
          final item = seerahTimelineEvents[idx];
          final isFirst = idx == 0;
          final isLast = idx == seerahTimelineEvents.length - 1;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Vertical Timeline Rail
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      Container(
                        width: 2.5,
                        height: 18,
                        color: isFirst ? Colors.transparent : AppTheme.primary.withOpacity(0.55),
                      ),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentGold,
                          border: Border.all(color: AppTheme.background, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accentGold.withOpacity(0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: 2.5,
                          color: isLast ? Colors.transparent : AppTheme.primary.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                // Event Card
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGold.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            LocaleService.isEnglish ? item.yearEn : item.yearBn,
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.accentGold,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          LocaleService.isEnglish ? item.eventEn : item.eventBn,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          LocaleService.isEnglish ? item.descEn : item.descBn,
                          style: GoogleFonts.hindSiliguri(
                            color: AppTheme.textSecondary,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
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
