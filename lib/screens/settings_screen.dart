import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_sync_service.dart';
import '../services/locale_service.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_settings_service.dart';
import '../services/quran_api_service.dart';
import '../services/arabic_font_service.dart';
import '../services/feedback_service.dart';
import '../services/hijri_date_service.dart';
import '../services/theme_service.dart';
import 'onboarding_screen.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');
  bool _batteryUnrestricted = false;
  bool _autoSilentOn = false;
  int _autoSilentMinutes = 15;
  bool _hasDndPerm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSystemSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSystemSettings();
    }
  }

  Future<void> _loadSystemSettings() async {
    bool batteryOk = false;
    try {
      final res = await _utilsChannel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      batteryOk = res == true;
    } catch (_) {}
    final silentOn = await PrayerNotificationService.isAutoSilentEnabled();
    final silentDur = await PrayerNotificationService.getAutoSilentDuration();
    final dndOk = await PrayerNotificationService.hasDndPermission();
    if (!mounted) return;
    setState(() {
      _batteryUnrestricted = batteryOk;
      _autoSilentOn = silentOn;
      _autoSilentMinutes = silentDur;
      _hasDndPerm = dndOk;
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("সেটিংস", "Settings"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 21),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ৯. লাইট মোড / ডার্ক মোড থিম কন্ট্রোল
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.accentGold.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.accentGold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        ThemeService.isCurrentlyLight ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                        color: AppTheme.accentGold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        LocaleService.t("অ্যাপ থিম (লাইট / ডার্ক)", "App Theme (Light / Dark)"),
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        selected: ThemeService.modeKey == 'dark',
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.subtleSurface,
                        label: Text(
                          LocaleService.t("ডার্ক", "Dark"),
                          style: GoogleFonts.hindSiliguri(
                            color: ThemeService.modeKey == 'dark' ? Colors.white : AppTheme.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onSelected: (_) async {
                          await ThemeService.setThemeMode('dark');
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        selected: ThemeService.modeKey == 'light',
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.subtleSurface,
                        label: Text(
                          LocaleService.t("লাইট", "Light"),
                          style: GoogleFonts.hindSiliguri(
                            color: ThemeService.modeKey == 'light' ? Colors.white : AppTheme.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onSelected: (_) async {
                          await ThemeService.setThemeMode('light');
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        selected: ThemeService.modeKey == 'system',
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.subtleSurface,
                        label: Text(
                          LocaleService.t("সিস্টেম", "System"),
                          style: GoogleFonts.hindSiliguri(
                            color: ThemeService.modeKey == 'system' ? Colors.white : AppTheme.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onSelected: (_) async {
                          await ThemeService.setThemeMode('system');
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ২৪-ঘ. আরবি ফন্ট কাস্টমাইজেশন
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.font_download_rounded, color: AppTheme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        LocaleService.t("কুরআনের আরবি ফন্ট", "Quran Arabic Font"),
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: ArabicFontService.textStyle(
                      fontSize: 22,
                      color: AppTheme.accentGold,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: ArabicFontService.currentKey,
                      isExpanded: true,
                      dropdownColor: AppTheme.surface,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 13.5),
                      items: ArabicFontService.options
                          .map(
                            (opt) => DropdownMenuItem(
                              value: opt.key,
                              child: Text(LocaleService.isEnglish ? opt.nameEn : opt.nameBn),
                            ),
                          )
                          .toList(),
                      onChanged: (val) async {
                        if (val != null) {
                          await ArabicFontService.setFont(val);
                          setState(() {});
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ১৩. অফলাইন কুরআন ডাউনলোড
          _buildSettingItem(
            icon: Icons.cloud_download_rounded,
            color: AppTheme.primary,
            title: LocaleService.t("অফলাইন কুরআন ডাউনলোড (১১৪ সূরা)", "Offline Quran Download (114 Surahs)"),
            onTap: _showOfflineQuranDialog,
          ),

          // ১. মাযহাব ও ক্যালকুলেশন মেথড + ৩. তাহাজ্জুদ ও নফল টগল
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.mosque_rounded, color: AppTheme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      LocaleService.t("নামাজের হিসাব পদ্ধতি", "Prayer Calculation"),
                      style: GoogleFonts.hindSiliguri(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  LocaleService.t("মাযহাব (আসরের সময়)", "Madhab (Asr Time)"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: PrayerSettingsService.madhabKey,
                      isExpanded: true,
                      dropdownColor: AppTheme.surface,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 14),
                      items: [
                        DropdownMenuItem(
                          value: 'shafi',
                          child: Text(LocaleService.t("শাফেঈ / মালেকী / হাম্বলী", "Shafi'i / Maliki / Hanbali")),
                        ),
                        DropdownMenuItem(
                          value: 'hanafi',
                          child: Text(LocaleService.t("হানাফি", "Hanafi")),
                        ),
                      ],
                      onChanged: (val) async {
                        if (val != null) {
                          await PrayerSettingsService.setMadhab(val);
                          setState(() {});
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  LocaleService.t("ক্যালকুলেশন মেথড", "Calculation Method"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.subtleSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: PrayerSettingsService.methodKey,
                      isExpanded: true,
                      dropdownColor: AppTheme.surface,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 13.5),
                      items: PrayerSettingsService.methods
                          .map(
                            (m) => DropdownMenuItem(
                              value: m.key,
                              child: Text(
                                LocaleService.isEnglish ? m.nameEn : m.nameBn,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) async {
                        if (val != null) {
                          await PrayerSettingsService.setMethod(val);
                          setState(() {});
                        }
                      },
                    ),
                  ),
                ),
                const Divider(color: Colors.white12, height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocaleService.t("তাহাজ্জুদ ও নফল নামাজের সময়", "Tahajjud & Nawafil Times"),
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            LocaleService.t("ইশরাক, চাশত ও তাহাজ্জুদ দেখান", "Show Ishraq, Chasht & Tahajjud"),
                            style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: PrayerSettingsService.showNawafil,
                      activeColor: AppTheme.primary,
                      onChanged: (val) async {
                        await PrayerSettingsService.setShowNawafil(val);
                        setState(() {});
                      },
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 22),
                // হিজরি তারিখ ±১ দিন অ্যাডজাস্টমেন্ট
                Text(
                  LocaleService.t("হিজরি তারিখ অ্যাডজাস্টমেন্ট (চাঁদ দেখা অনুযায়ী)", "Hijri Date Adjustment (±1 Day)"),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [-1, 0, 1].map((off) {
                    final sel = HijriDateService.dayOffset == off;
                    final lbl = off == 0
                        ? LocaleService.t("স্বাভাবিক (০)", "Default (0)")
                        : (off > 0 ? LocaleService.t("+১ দিন", "+1 Day") : LocaleService.t("-১ দিন", "-1 Day"));
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: off == 1 ? 0 : 6),
                        child: ChoiceChip(
                          selected: sel,
                          selectedColor: AppTheme.primary,
                          backgroundColor: AppTheme.subtleSurface,
                          label: Text(
                            lbl,
                            style: GoogleFonts.hindSiliguri(
                              color: sel ? Colors.white : AppTheme.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onSelected: (_) async {
                            await HijriDateService.setDayOffset(off);
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const Divider(color: Colors.white12, height: 22),
                // নামাজের সময় অটো সাইলেন্ট (Auto-DND)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LocaleService.t("নামাজের সময় অটো সাইলেন্ট (DND)", "Auto-Silent During Prayer (DND)"),
                            style: GoogleFonts.hindSiliguri(
                              color: AppTheme.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            LocaleService.t(
                              "জামাতের সময় ফোন সাইলেন্ট হয়ে আবার স্বাভাবিক হবে",
                              "Auto-silences phone for Jamaat, then restores ringer",
                            ),
                            style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _autoSilentOn,
                      activeColor: AppTheme.primary,
                      onChanged: (val) async {
                        if (val && !_hasDndPerm) {
                          await PrayerNotificationService.requestDndPermission();
                        }
                        await PrayerNotificationService.setAutoSilentEnabled(val);
                        PrayerSettingsService.settingsChanged.value++;
                        await _loadSystemSettings();
                      },
                    ),
                  ],
                ),
                if (_autoSilentOn) ...[
                  const SizedBox(height: 8),
                  if (!_hasDndPerm)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.accentGold),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.do_not_disturb_on_rounded, color: AppTheme.accentGold, size: 17),
                        label: Text(
                          LocaleService.t("DND পারমিশন চালু করুন", "Grant Do Not Disturb Access"),
                          style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                        onPressed: () => PrayerNotificationService.requestDndPermission(),
                      ),
                    ),
                  Row(
                    children: [10, 15, 20, 30].map((m) {
                      final sel = _autoSilentMinutes == m;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: m == 30 ? 0 : 6),
                          child: ChoiceChip(
                            selected: sel,
                            selectedColor: AppTheme.accentGold,
                            backgroundColor: AppTheme.subtleSurface,
                            label: Text(
                              LocaleService.t("$m মি.", "${m}m"),
                              style: GoogleFonts.hindSiliguri(
                                color: sel ? Colors.black : AppTheme.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onSelected: (_) async {
                              await PrayerNotificationService.setAutoSilentDuration(m);
                              PrayerSettingsService.settingsChanged.value++;
                              setState(() => _autoSilentMinutes = m);
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const Divider(color: Colors.white12, height: 22),
                // ব্যাটারি অপটিমাইজেশন বাইপাস শর্টকাট
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    _batteryUnrestricted ? Icons.verified_rounded : Icons.battery_alert_rounded,
                    color: _batteryUnrestricted ? AppTheme.primary : AppTheme.accentGold,
                  ),
                  title: Text(
                    LocaleService.t("অবিচ্ছিন্ন আজান (ব্যাটারি আনরেস্ট্রিক্টেড)", "Uninterrupted Azan (Battery Unrestricted)"),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _batteryUnrestricted
                        ? LocaleService.t("চালু আছে — ঠিক সময়ে আজান বাজবে", "Enabled — Azan will ring reliably on time")
                        : LocaleService.t("ট্যাপ করে ব্যাটারি রেস্ট্রিকশন বন্ধ করুন", "Tap to disable battery restriction for exact Azan"),
                    style: GoogleFonts.hindSiliguri(
                      color: _batteryUnrestricted ? AppTheme.primary : AppTheme.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    try {
                      await _utilsChannel.invokeMethod('requestIgnoreBatteryOptimizations');
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ),
          _buildSettingItem(
            icon: Icons.campaign_rounded,
            color: const Color(0xFFFB7185),
            title: LocaleService.t("নোটিফিকেশন টেস্ট", "Test Notification"),
            onTap: () async {
              await PrayerNotificationService.triggerTestNotification();
              if (!context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              messenger.clearSnackBars();
              messenger.showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 3),
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: AppTheme.surface,
                  content: Text(
                    LocaleService.t(
                      "টেস্ট নোটিফিকেশন ও আজান চালু হয়েছে।",
                      "Test notification and Azan triggered.",
                    ),
                    style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary),
                  ),
                  action: SnackBarAction(
                    label: LocaleService.t("বন্ধ করুন", "Stop"),
                    textColor: AppTheme.accentGold,
                    onPressed: () {
                      PrayerNotificationService.stopPlayingAzan();
                      messenger.hideCurrentSnackBar();
                    },
                  ),
                ),
              );
            },
          ),
          _buildSettingItem(
            icon: Icons.account_circle_rounded,
            color: const Color(0xFF38BDF8),
            title: LocaleService.t("অ্যাকাউন্ট ও ব্যাকআপ", "Account & Sync"),
            onTap: _showAccountDialog,
          ),
          _buildSettingItem(
            icon: Icons.feedback_outlined,
            color: AppTheme.accentGold,
            title: LocaleService.t("ফিডব্যাক ও রিপোর্ট", "Feedback & Report"),
            onTap: () => FeedbackService.showReportDialog(context),
          ),
          _buildSettingItem(
            icon: Icons.slideshow_rounded,
            color: const Color(0xFF34D399),
            title: LocaleService.t("অ্যাপ টিউটোরিয়াল দেখুন", "View App Tutorial"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OnboardingScreen(openedFromSettings: true)),
              );
            },
          ),
          _buildSettingItem(
            icon: Icons.system_update_rounded,
            color: const Color(0xFFA78BFA),
            title: LocaleService.t("অ্যাপ আপডেট", "App Update"),
            onTap: () => UpdateService.checkForUpdate(context, showDialogWhenUpToDate: true),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: GoogleFonts.hindSiliguri(
            color: AppTheme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
        onTap: onTap,
      ),
    );
  }

  void _showOfflineQuranDialog() {
    bool isDownloading = false;
    double progress = 0.0;
    String statusText = '';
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
              const Icon(Icons.offline_pin_rounded, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  LocaleService.t("অফলাইন কুরআন", "Offline Quran"),
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: FutureBuilder<int>(
            future: QuranApiService.getOfflineDownloadedCount(),
            builder: (context, snap) {
              final count = snap.data ?? 1;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    LocaleService.t(
                      "একবার ডাউনলোড করলে ইন্টারনেট ছাড়াই সম্পূর্ণ ১১৪ সূরা (আরবি ও বাংলা অনুবাদসহ) পড়তে পারবেন।\nবর্তমানে অফলাইনে সংরক্ষিত: $count / ১১৪ সূরা",
                      "Download once to read all 114 Surahs (Arabic & Bengali) completely offline.\nCurrently saved offline: $count / 114 Surahs",
                    ),
                    style: GoogleFonts.hindSiliguri(
                      color: AppTheme.textSecondary,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  if (isDownloading) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: progress > 0 ? progress : null,
                      color: AppTheme.primary,
                      backgroundColor: AppTheme.dividerColor,
                      minHeight: 6,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      statusText,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 12),
                    ),
                  ],
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(errorMsg!, style: GoogleFonts.hindSiliguri(color: AppTheme.error, fontSize: 12)),
                  ],
                ],
              );
            },
          ),
          actions: [
            if (!isDownloading)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(LocaleService.t("বন্ধ করুন", "Close"), style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary)),
              ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
              onPressed: isDownloading
                  ? null
                  : () async {
                      setDialogState(() {
                        isDownloading = true;
                        progress = 0.05;
                        errorMsg = null;
                        statusText = LocaleService.t("শুরু হচ্ছে...", "Starting...");
                      });
                      try {
                        await QuranApiService.downloadFullQuranForOffline(
                          onProgress: (p, msg) {
                            if (ctx.mounted) {
                              setDialogState(() {
                                progress = p;
                                statusText = msg;
                              });
                            }
                          },
                        );
                        if (ctx.mounted) {
                          setDialogState(() {
                            isDownloading = false;
                            statusText = LocaleService.t("সব সূরা অফলাইনে সেভ হয়েছে!", "All Surahs saved offline!");
                          });
                        }
                      } catch (_) {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isDownloading = false;
                            errorMsg = LocaleService.t(
                              "ডাউনলোড ব্যর্থ হয়েছে। ইন্টারনেট সংযোগ যাচাই করুন।",
                              "Download failed. Please check your internet connection.",
                            );
                          });
                        }
                      }
                    },
              child: Text(
                LocaleService.t("ডাউনলোড করুন", "Download Now"),
                style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAccountDialog() {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isLoading = false;
    String? statusMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final user = AuthSyncService.currentUser;

          return AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              LocaleService.t("অ্যাকাউন্ট ও ব্যাকআপ", "Account & Sync"),
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            content: SingleChildScrollView(
              child: user != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          user.email ?? user.displayName ?? "Signed In",
                          style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.cloud_upload_rounded),
                          label: Text(LocaleService.t("ব্যাকআপ সেভ করুন", "Backup Now"), style: GoogleFonts.hindSiliguri()),
                          onPressed: isLoading
                              ? null
                              : () async {
                                  setDialogState(() => isLoading = true);
                                  final err = await AuthSyncService.backupToCloud();
                                  setDialogState(() {
                                    isLoading = false;
                                    statusMsg = err ?? LocaleService.t("সফলভাবে সেভ হয়েছে!", "Backup saved!");
                                  });
                                },
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.logout_rounded, color: AppTheme.error),
                          label: Text(
                            LocaleService.t("লগআউট", "Sign Out"),
                            style: GoogleFonts.hindSiliguri(color: AppTheme.error),
                          ),
                          onPressed: () async {
                            await AuthSyncService.signOut();
                            setDialogState(() {});
                          },
                        ),
                        if (statusMsg != null) ...[
                          const SizedBox(height: 10),
                          Text(statusMsg!, style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 12)),
                        ],
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            labelText: LocaleService.t("ইমেইল", "Email"),
                            labelStyle: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: passCtrl,
                          obscureText: true,
                          style: TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            labelText: LocaleService.t("পাসওয়ার্ড", "Password"),
                            labelStyle: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: isLoading
                                    ? null
                                    : () async {
                                        setDialogState(() {
                                          isLoading = true;
                                          statusMsg = null;
                                        });
                                        final err = await AuthSyncService.signInWithEmail(emailCtrl.text, passCtrl.text);
                                        setDialogState(() {
                                          isLoading = false;
                                          statusMsg = err;
                                        });
                                      },
                                child: Text(LocaleService.t("লগইন", "Login"), style: GoogleFonts.hindSiliguri()),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isLoading
                                    ? null
                                    : () async {
                                        setDialogState(() {
                                          isLoading = true;
                                          statusMsg = null;
                                        });
                                        final err = await AuthSyncService.registerWithEmail(emailCtrl.text, passCtrl.text);
                                        setDialogState(() {
                                          isLoading = false;
                                          statusMsg = err;
                                        });
                                      },
                                child: Text(LocaleService.t("নতুন অ্যাকাউন্ট", "Sign Up"), style: GoogleFonts.hindSiliguri()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                          ),
                          icon: const Icon(Icons.g_mobiledata_rounded, size: 28, color: Colors.red),
                          label: Text(
                            LocaleService.t("জিমেইল দিয়ে লগইন", "Sign in with Gmail"),
                            style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
                          ),
                          onPressed: isLoading
                              ? null
                              : () async {
                                  setDialogState(() {
                                    isLoading = true;
                                    statusMsg = null;
                                  });
                                  final err = await AuthSyncService.signInWithGoogle();
                                  setDialogState(() {
                                    isLoading = false;
                                    statusMsg = err;
                                  });
                                },
                        ),
                        if (isLoading)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                          ),
                        if (statusMsg != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            statusMsg!,
                            style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(LocaleService.t("বন্ধ করুন", "Close"), style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary)),
              ),
            ],
          );
        },
      ),
    );
  }
}
