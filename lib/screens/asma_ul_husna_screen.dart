import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/asma_ul_husna_data.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

void showAllahNameDetailsSheet(BuildContext context, AllahName item) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppTheme.dividerColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "#${item.number}",
                  style: GoogleFonts.poppins(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          Text(
            item.arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.amiri(
              color: AppTheme.accentGold,
              fontSize: 42,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            LocaleService.isEnglish ? item.nameEn : item.nameBn,
            textAlign: TextAlign.center,
            style: GoogleFonts.hindSiliguri(
              color: AppTheme.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            LocaleService.isEnglish ? item.nameBn : item.nameEn,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.subtleSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleService.t("অর্থ", "Meaning"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  LocaleService.isEnglish ? item.meaningEn : item.meaningBn,
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.accentGold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.accentGold.withOpacity(0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: AppTheme.accentGold, size: 17),
                    const SizedBox(width: 6),
                    Text(
                      LocaleService.t("আমল ও ফজিলত", "Reflection & Benefits"),
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.accentGold,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  LocaleService.isEnglish ? item.benefitEn : item.benefitBn,
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class AsmaUlHusnaScreen extends StatefulWidget {
  const AsmaUlHusnaScreen({super.key});

  @override
  State<AsmaUlHusnaScreen> createState() => _AsmaUlHusnaScreenState();
}

class _AsmaUlHusnaScreenState extends State<AsmaUlHusnaScreen> {
  String _query = "";
  bool _isGridView = false;

  @override
  Widget build(BuildContext context) {
    final filtered = asmaUlHusnaList.where((item) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return item.nameEn.toLowerCase().contains(q) ||
          item.nameBn.toLowerCase().contains(q) ||
          item.meaningEn.toLowerCase().contains(q) ||
          item.meaningBn.toLowerCase().contains(q) ||
          item.benefitBn.toLowerCase().contains(q) ||
          item.benefitEn.toLowerCase().contains(q) ||
          item.arabic.contains(q) ||
          item.number.toString() == q;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("আল্লাহর ৯৯ নাম", "99 Names of Allah"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: _isGridView
                ? LocaleService.t("লিস্ট ভিউ", "List View")
                : LocaleService.t("গ্রিড ভিউ", "Grid View"),
            icon: Icon(_isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              style: TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: LocaleService.t("নাম, অর্থ বা ফজিলত খুঁজুন...", "Search name, meaning, or benefit..."),
                hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
                filled: true,
                fillColor: AppTheme.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: _isGridView
                ? GridView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: filtered.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.05,
                    ),
                    itemBuilder: (context, idx) {
                      final item = filtered[idx];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showAllahNameDetailsSheet(context, item),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.accentGold.withOpacity(0.22)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item.arabic,
                                textDirection: TextDirection.rtl,
                                style: GoogleFonts.amiri(
                                  color: AppTheme.accentGold,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${item.number}. ${LocaleService.isEnglish ? item.nameEn : item.nameBn}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.hindSiliguri(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                LocaleService.isEnglish ? item.meaningEn : item.meaningBn,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.hindSiliguri(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11.5,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final item = filtered[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.accentGold.withOpacity(0.18)),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => showAllahNameDetailsSheet(context, item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      item.number.toString(),
                                      style: GoogleFonts.poppins(
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        LocaleService.isEnglish ? item.nameEn : item.nameBn,
                                        style: GoogleFonts.hindSiliguri(
                                          color: AppTheme.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        LocaleService.isEnglish ? item.meaningEn : item.meaningBn,
                                        style: GoogleFonts.hindSiliguri(
                                          color: AppTheme.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        LocaleService.t("ফজিলত দেখতে ট্যাপ করুন", "Tap for benefits"),
                                        style: GoogleFonts.hindSiliguri(
                                          color: AppTheme.primary,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.arabic,
                                  textDirection: TextDirection.rtl,
                                  style: GoogleFonts.amiri(
                                    color: AppTheme.accentGold,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
