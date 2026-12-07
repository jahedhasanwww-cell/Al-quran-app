import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import 'auth_sync_service.dart';
import 'locale_service.dart';
import 'update_service.dart';

class FeedbackService {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');
  static const String supportEmail = 'jahedhasan.www@gmail.com';

  static void showReportDialog(
    BuildContext context, {
    String? contextTitle,
    int? surahId,
    int? ayahNumber,
  }) {
    final ctrl = TextEditingController();
    bool isSending = false;
    String? statusMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.flag_rounded, color: AppTheme.accentGold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  contextTitle != null
                      ? LocaleService.t("ভুল আছে কি?", "Report an Issue?")
                      : LocaleService.t("ফিডব্যাক ও রিপোর্ট", "Feedback & Report"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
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
                if (contextTitle != null) ...[
                  Text(
                    contextTitle,
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: ctrl,
                  maxLines: 4,
                  style: TextStyle(color: AppTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: LocaleService.t(
                      "যেকোনো ভুল, পরামর্শ বা সমস্যার কথা লিখুন...",
                      "Describe any mistake, suggestion, or issue...",
                    ),
                    hintStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13),
                    filled: true,
                    fillColor: AppTheme.subtleSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    statusMsg!,
                    style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                LocaleService.t("বন্ধ করুন", "Close"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.email_outlined, size: 16, color: AppTheme.accentGold),
              label: Text(
                LocaleService.t("ইমেইল", "Email"),
                style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold),
              ),
              onPressed: () async {
                final subject = Uri.encodeComponent(
                  "Al-Quran App Report (v${UpdateService.currentVersion})${contextTitle != null ? ' - $contextTitle' : ''}",
                );
                final body = Uri.encodeComponent(
                  ctrl.text.trim().isEmpty
                      ? "Context: ${contextTitle ?? 'General Feedback'}"
                      : "${contextTitle != null ? '$contextTitle\n\n' : ''}${ctrl.text.trim()}",
                );
                final mailto = "mailto:$supportEmail?subject=$subject&body=$body";
                try {
                  await _utilsChannel.invokeMethod('openUrl', {'url': mailto});
                } catch (_) {}
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
              onPressed: isSending
                  ? null
                  : () async {
                      final msg = ctrl.text.trim();
                      if (msg.isEmpty) {
                        setDialogState(() {
                          statusMsg = LocaleService.t("দয়া করে কিছু লিখুন।", "Please enter a message.");
                        });
                        return;
                      }
                      setDialogState(() {
                        isSending = true;
                        statusMsg = null;
                      });
                      try {
                        if (AuthSyncService.isFirebaseReady) {
                          await FirebaseFirestore.instance.collection('reports').add({
                            'context': contextTitle ?? 'General',
                            'surahId': surahId,
                            'ayahNumber': ayahNumber,
                            'message': msg,
                            'appVersion': UpdateService.currentVersion,
                            'createdAt': FieldValue.serverTimestamp(),
                          }).timeout(const Duration(seconds: 6));
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              backgroundColor: AppTheme.surface,
                              content: Text(
                                LocaleService.t(
                                  "আপনার রিপোর্ট সফলভাবে পাঠানো হয়েছে। জাযাকাল্লাহু খাইরান!",
                                  "Report submitted successfully. JazakAllahu Khayran!",
                                ),
                                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
                              ),
                            ),
                          );
                        }
                      } catch (_) {
                        setDialogState(() {
                          isSending = false;
                          statusMsg = LocaleService.t(
                            "সার্ভারে পাঠানো যায়নি। ইমেইল বাটন ব্যবহার করুন।",
                            "Could not send online. Please use the Email button.",
                          );
                        });
                      }
                    },
              child: isSending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      LocaleService.t("পাঠান", "Submit"),
                      style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
