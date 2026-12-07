import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../data/surah_data.dart';
import '../services/bookmark_service.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';
import 'quran_reader_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<QuranBookmark> _bookmarks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    BookmarkService.bookmarksChanged.addListener(_load);
  }

  @override
  void dispose() {
    BookmarkService.bookmarksChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await BookmarkService.getAll();
    if (!mounted) return;
    setState(() {
      _bookmarks = list;
      _loading = false;
    });
  }

  void _editNoteDialog(QuranBookmark bm) {
    final ctrl = TextEditingController(text: bm.noteText);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          LocaleService.t("প্রাইভেট নোট সম্পাদনা", "Edit Private Note"),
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
            hintText: LocaleService.t("আপনার নোট লিখুন...", "Write your note..."),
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
                surahId: bm.surahId,
                surahName: bm.surahName,
                ayahNumber: bm.ayahNumber,
                arabicPreview: bm.arabicPreview,
                noteText: ctrl.text,
              );
            },
            child: Text(LocaleService.t("সেভ করুন", "Save"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("আমার বুকমার্ক ও নোট", "My Bookmarks & Notes"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _bookmarks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_border_rounded, size: 64, color: AppTheme.textSecondary),
                        const SizedBox(height: 14),
                        Text(
                          LocaleService.t(
                            "এখনো কোনো বুকমার্ক সেভ করা হয়নি।\nকুরআন মাজীদ পড়ার সময় আয়াতের পাশের বুকমার্ক আইকনে ট্যাপ করুন।",
                            "No bookmarks saved yet.\nTap the bookmark icon on any Ayah while reading Quran Majeed.",
                          ),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14.5, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _bookmarks.length,
                  itemBuilder: (context, idx) {
                    final bm = _bookmarks[idx];
                    final dt = DateTime.fromMillisecondsSinceEpoch(bm.timestamp);
                    final dateStr = DateFormat('dd MMM yyyy, h:mm a').format(dt);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          final surah = surahList.firstWhere(
                            (s) => s.id == bm.surahId,
                            orElse: () => surahList.first,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuranReaderScreen(
                                surah: surah,
                                initialAyahNumber: bm.ayahNumber,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.bookmark_rounded, color: AppTheme.accentGold, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "${bm.surahName} • ${LocaleService.t('আয়াত', 'Ayah')} ${bm.ayahNumber}",
                                      style: GoogleFonts.hindSiliguri(
                                        color: AppTheme.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_note_rounded, color: AppTheme.primary, size: 22),
                                    tooltip: LocaleService.t("নোট এডিট", "Edit Note"),
                                    onPressed: () => _editNoteDialog(bm),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.error, size: 20),
                                    tooltip: LocaleService.t("মুছুন", "Delete"),
                                    onPressed: () => BookmarkService.removeBookmark(bm.surahId, bm.ayahNumber),
                                  ),
                                ],
                              ),
                              if (bm.arabicPreview.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  bm.arabicPreview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  style: GoogleFonts.amiri(
                                    color: AppTheme.textPrimary,
                                    fontSize: 20,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                              if (bm.noteText.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.subtleSurface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.sticky_note_2_outlined, color: AppTheme.accentGold, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          bm.noteText,
                                          style: GoogleFonts.hindSiliguri(
                                            color: AppTheme.textPrimary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                dateStr,
                                style: GoogleFonts.poppins(color: AppTheme.textSecondary, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
