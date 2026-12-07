import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';
import 'locale_service.dart';

class UpdateService {
  static const String githubOwner = "jahedhasanwww-cell";
  static const String githubRepo = "Al-quran-app";
  static const String currentVersion = "2.8.0";

  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');

  static Future<void> checkForUpdate(
    BuildContext context, {
    bool showDialogWhenUpToDate = false,
  }) async {
    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest',
      );
      final response = await http
          .get(uri, headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        if (showDialogWhenUpToDate && context.mounted) {
          _showUpToDateDialog(context);
        }
        return;
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      final String tagName = (data['tag_name'] ?? '').toString().replaceFirst(RegExp(r'^[vV]'), '');
      final String notes = (data['body'] ??
              LocaleService.t('নতুন ফিচার ও বাগ ফিক্স যুক্ত হয়েছে।', 'New features and bug fixes included.'))
          .toString();
      String downloadUrl = (data['html_url'] ?? '').toString();
      bool isDirectApk = false;

      final List<dynamic> assets = data['assets'] ?? [];
      for (final asset in assets) {
        final String name = (asset['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk') && asset['browser_download_url'] != null) {
          downloadUrl = asset['browser_download_url'].toString();
          isDirectApk = true;
          break;
        }
      }

      if (tagName.isNotEmpty && _isNewerVersion(tagName, currentVersion)) {
        if (!context.mounted) return;
        _showUpdateDialog(context, tagName, notes, downloadUrl, isDirectApk);
      } else if (showDialogWhenUpToDate && context.mounted) {
        _showUpToDateDialog(context);
      }
    } catch (_) {
      if (showDialogWhenUpToDate && context.mounted) {
        _showUpToDateDialog(context, isNetworkError: true);
      }
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = lParts.length > cParts.length ? lParts.length : cParts.length;

    for (int i = 0; i < maxLen; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static void _showUpToDateDialog(BuildContext context, {bool isNetworkError = false}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isNetworkError ? Icons.wifi_off_rounded : Icons.check_circle_rounded,
              color: isNetworkError ? AppTheme.accentGold : AppTheme.primary,
            ),
            const SizedBox(width: 10),
            Text(
              LocaleService.t("অ্যাপ আপডেট", "App Update"),
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Text(
          isNetworkError
              ? LocaleService.t(
                  "আপডেট চেক করা যায়নি। ইন্টারনেট সংযোগ যাচাই করুন।\nবর্তমান ভার্সন: v$currentVersion",
                  "Could not check for updates. Check your internet connection.\nCurrent Version: v$currentVersion",
                )
              : LocaleService.t(
                  "আপনার অ্যাপটি সর্বশেষ ভার্সনে (v$currentVersion) আছে। কোনো নতুন আপডেট নেই।",
                  "Your app is up to date (v$currentVersion). No new updates available.",
                ),
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.5,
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
            child: Text(LocaleService.t("ঠিক আছে", "OK"), style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  static void _showUpdateDialog(
    BuildContext context,
    String newVersion,
    String notes,
    String downloadUrl,
    bool isDirectApk,
  ) {
    bool isDownloading = false;
    double progress = 0.0;
    String? errorMsg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.system_update_rounded, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  LocaleService.t("নতুন আপডেট (v$newVersion)", "New Update (v$newVersion)"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                notes,
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              if (isDownloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: progress > 0 ? progress : null,
                  backgroundColor: Colors.white12,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  minHeight: 6,
                ),
                const SizedBox(height: 8),
                Text(
                  progress > 0
                      ? LocaleService.t(
                          "ডাউনলোড হচ্ছে... ${(progress * 100).toStringAsFixed(0)}%",
                          "Downloading... ${(progress * 100).toStringAsFixed(0)}%",
                        )
                      : LocaleService.t("ডাউনলোড শুরু হচ্ছে...", "Starting download..."),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 12),
                ),
              ],
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMsg!,
                  style: GoogleFonts.hindSiliguri(color: AppTheme.error, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            if (!isDownloading)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  LocaleService.t("পরে", "Later"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary),
                ),
              ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: isDownloading
                  ? null
                  : () async {
                      if (!isDirectApk) {
                        Navigator.pop(ctx);
                        try {
                          await _utilsChannel.invokeMethod('openUrl', {'url': downloadUrl});
                        } catch (_) {}
                        return;
                      }
                      setDialogState(() {
                        isDownloading = true;
                        progress = 0.0;
                        errorMsg = null;
                      });
                      try {
                        final cacheDir = await _utilsChannel.invokeMethod<String>('getCacheDir');
                        if (cacheDir == null || cacheDir.isEmpty) {
                          throw Exception("Cache dir unavailable");
                        }
                        final apkFile = File('$cacheDir/al_quran_update.apk');
                        final client = http.Client();
                        try {
                          final request = http.Request('GET', Uri.parse(downloadUrl));
                          final streamed = await client.send(request);
                          final totalBytes = streamed.contentLength ?? 0;
                          int received = 0;
                          final sink = apkFile.openWrite();
                          await for (final chunk in streamed.stream) {
                            sink.add(chunk);
                            received += chunk.length;
                            if (totalBytes > 0 && ctx.mounted) {
                              setDialogState(() {
                                progress = (received / totalBytes).clamp(0.0, 1.0);
                              });
                            }
                          }
                          await sink.flush();
                          await sink.close();
                        } finally {
                          client.close();
                        }

                        if (ctx.mounted) Navigator.pop(ctx);
                        await _utilsChannel.invokeMethod('installApk', {'path': apkFile.path});
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isDownloading = false;
                            errorMsg = LocaleService.t(
                              "ডাউনলোডে সমস্যা হয়েছে। আবার চেষ্টা করুন।",
                              "Download failed. Please try again.",
                            );
                          });
                        }
                      }
                    },
              child: Text(
                LocaleService.t("আপডেট করুন", "Update Now"),
                style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
