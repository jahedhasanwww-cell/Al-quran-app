import 'package:http/http.dart' as http;
import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';

class AzanOption {
  final String key;
  final String nameBn;
  final String nameEn;
  final String previewUrl;

  const AzanOption({
    required this.key,
    required this.nameBn,
    required this.nameEn,
    required this.previewUrl,
  });
}

class PrayerNotificationService {
  static const MethodChannel _channel = MethodChannel('com.alquran.app/notifications');
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');

  static const _kSelectedAzan = 'selected_azan_key';
  static const _kCustomAzanPath = 'custom_azan_mp3_path';
  static const _kCustomAzanName = 'custom_azan_mp3_name';
  static const _kMasterNotif = 'prayer_notif_master';
  static const _kAutoSilentEnabled = 'prayer_auto_silent_enabled';
  static const _kAutoSilentDuration = 'prayer_auto_silent_duration';

  static const List<AzanOption> azanOptions = [
    AzanOption(
      key: 'makkah',
      nameBn: 'মক্কা আজান (হারাম শরীফ)',
      nameEn: 'Makkah Azan',
      previewUrl: 'https://www.islamcan.com/audio/adhan/azan1.mp3',
    ),
    AzanOption(
      key: 'madinah',
      nameBn: 'মদিনা আজান (মসজিদে নববী)',
      nameEn: 'Madinah Azan',
      previewUrl: 'https://www.islamcan.com/audio/adhan/azan2.mp3',
    ),
    AzanOption(
      key: 'mishary',
      nameBn: 'মিশারী রাশিদ আল-আফাসী আজান',
      nameEn: 'Mishary Alafasy Azan',
      previewUrl: 'https://www.islamcan.com/audio/adhan/azan3.mp3',
    ),
    AzanOption(
      key: 'default',
      nameBn: 'ডিফল্ট নোটিফিকেশন সাউন্ড',
      nameEn: 'Default Notification Sound',
      previewUrl: '',
    ),
  ];

  static Future<void> requestPermission() async {
    try {
      await _channel.invokeMethod('requestPermission');
    } catch (_) {}
  }

  static Future<String> getSelectedAzan() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSelectedAzan) ?? 'makkah';
  }

  static Future<void> setSelectedAzan(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSelectedAzan, key);
    await cacheAzanIfNeeded(key);
  }

  static Future<void> cacheAzanIfNeeded(String key) async {
    if (key == 'default' || key == 'custom') return;
    try {
      final opt = azanOptions.firstWhere((o) => o.key == key);
      if (opt.previewUrl.isEmpty) return;
      final res = await http.get(Uri.parse(opt.previewUrl)).timeout(const Duration(seconds: 20));
      if (res.statusCode == 200 && res.bodyBytes.length > 1000) {
        await _utilsChannel.invokeMethod('saveAzanBytes', {
          'key': key,
          'bytes': res.bodyBytes,
        });
      }
    } catch (_) {}
  }

  static Future<String?> getCustomAzanPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCustomAzanPath);
  }

  static Future<String?> getCustomAzanName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCustomAzanName);
  }

  static Future<Map<String, String>?> pickCustomMp3() async {
    try {
      final result = await _utilsChannel.invokeMethod<Map<dynamic, dynamic>>('pickCustomMp3');
      if (result == null) return null;
      final path = result['path']?.toString();
      final name = result['name']?.toString() ?? 'custom_azan.mp3';
      if (path == null || path.isEmpty) return null;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCustomAzanPath, path);
      await prefs.setString(_kCustomAzanName, name);
      await prefs.setString(_kSelectedAzan, 'custom');
      return {'path': path, 'name': name};
    } catch (_) {
      return null;
    }
  }

  static Future<void> triggerTestNotification() async {
    await requestPermission();
    final azanKey = await getSelectedAzan();
    final customPath = await getCustomAzanPath();

    final title = LocaleService.t(
      'নামাজের নোটিফিকেশন টেস্ট',
      'Prayer Notification Test',
    );
    final body = LocaleService.t(
      'আপনার নির্বাচিত আজান বাজছে। সম্পূর্ণ আজান শেষ হলে বা বন্ধ বাটনে চাপলে থামবে।',
      'Your selected Azan is playing. It will play to completion or stop when tapped.',
    );
    final stopLabel = LocaleService.t('আজান বন্ধ করুন', 'Stop Azan');

    try {
      await _channel.invokeMethod('testNotification', {
        'title': title,
        'body': body,
        'azanKey': azanKey,
        'customPath': customPath,
        'stopLabel': stopLabel,
      });
    } catch (_) {}
  }

  static Future<void> stopPlayingAzan() async {
    try {
      await _channel.invokeMethod('stopAzan');
    } catch (_) {}
  }

  static Future<bool> isMasterEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kMasterNotif) ?? true;
  }

  static Future<void> setMasterEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kMasterNotif, enabled);
  }

  static Future<bool> isPrayerEnabled(String prayerKey) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('prayer_notif_$prayerKey') ?? true;
  }

  static Future<bool> isAutoSilentEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoSilentEnabled) ?? false;
  }

  static Future<void> setAutoSilentEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoSilentEnabled, enabled);
  }

  static Future<int> getAutoSilentDuration() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(_kAutoSilentDuration) ?? 15).clamp(10, 60);
  }

  static Future<void> setAutoSilentDuration(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAutoSilentDuration, minutes.clamp(10, 60));
  }

  static Future<bool> hasDndPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('hasDndPermission');
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestDndPermission() async {
    try {
      await _channel.invokeMethod('requestDndPermission');
    } catch (_) {}
  }

  static Future<void> setPrayerEnabled(String prayerKey, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('prayer_notif_$prayerKey', enabled);
  }

  static Future<void> scheduleAllPrayers(PrayerTimes prayerTimes) async {
    await requestPermission();
    final master = await isMasterEnabled();
    final azanKey = await getSelectedAzan();
    final customPath = await getCustomAzanPath();
    final stopLabel = LocaleService.t('আজান বন্ধ করুন', 'Stop Azan');

    final prayers = <Map<String, dynamic>>[
      {'id': 101, 'key': 'fajr', 'bn': 'ফজর', 'en': 'Fajr', 'time': prayerTimes.fajr},
      {'id': 102, 'key': 'dhuhr', 'bn': 'যোহর', 'en': 'Dhuhr', 'time': prayerTimes.dhuhr},
      {'id': 103, 'key': 'asr', 'bn': 'আসর', 'en': 'Asr', 'time': prayerTimes.asr},
      {'id': 104, 'key': 'maghrib', 'bn': 'মাগরিব', 'en': 'Maghrib', 'time': prayerTimes.maghrib},
      {'id': 105, 'key': 'isha', 'bn': 'এশা', 'en': 'Isha', 'time': prayerTimes.isha},
    ];

    for (final p in prayers) {
      final int id = p['id'] as int;
      final String key = p['key'] as String;
      final DateTime time = p['time'] as DateTime;
      final bool enabled = master && await isPrayerEnabled(key);

      if (!enabled) {
        try {
          await _channel.invokeMethod('cancelPrayer', {'id': id});
        } catch (_) {}
        continue;
      }

      DateTime target = time;
      if (target.isBefore(DateTime.now())) {
        target = target.add(const Duration(days: 1));
      }

      final String title = LocaleService.t(
        '${p['bn']} নামাজের সময় হয়েছে',
        'Time for ${p['en']} Prayer',
      );
      final String body = LocaleService.t(
        'হাইয়্যা আলাস সালাহ — ${p['bn']} নামাজ আদায় করুন।',
        'Hayya alas-Salah — Time to pray ${p['en']}.',
      );

      try {
        await _channel.invokeMethod('schedulePrayer', {
          'id': id,
          'title': title,
          'body': body,
          'triggerAtMillis': target.millisecondsSinceEpoch,
          'azanKey': azanKey,
          'customPath': customPath,
          'stopLabel': stopLabel,
        });
      } catch (_) {}
    }

    // নামাজের সময় অটো সাইলেন্ট (Auto-DND) শিডিউল
    final bool autoSilentOn = await isAutoSilentEnabled();
    final int silentDuration = await getAutoSilentDuration();
    final bool hasDnd = autoSilentOn ? await hasDndPermission() : false;

    for (final p in prayers) {
      final int silentId = (p['id'] as int) + 300; // 401..405
      final DateTime time = p['time'] as DateTime;
      if (!autoSilentOn || !hasDnd) {
        try {
          await _channel.invokeMethod('cancelAutoSilent', {'id': silentId});
        } catch (_) {}
        continue;
      }

      // আজান শেষ হওয়ার ~৩ মিনিট পর (জামাতের সময়) ফোন সাইলেন্ট হবে
      DateTime silentStart = time.add(const Duration(minutes: 3));
      if (silentStart.isBefore(DateTime.now())) {
        silentStart = silentStart.add(const Duration(days: 1));
      }
      try {
        await _channel.invokeMethod('scheduleAutoSilent', {
          'id': silentId,
          'startMillis': silentStart.millisecondsSinceEpoch,
          'durationMinutes': silentDuration,
        });
      } catch (_) {}
    }
  }

  /// ধাপ ৬: রমজান মাসে সেহরির ১৫ মিনিট আগে ও ইফতারের সময় লোকাল নোটিফিকেশন
  static Future<void> scheduleRamadanNotifications(
    PrayerTimes prayerTimes, {
    required bool isRamadan,
  }) async {
    const int sehriNotifId = 201;
    const int iftarNotifId = 202;

    final master = await isMasterEnabled();
    if (!isRamadan || !master) {
      try {
        await _channel.invokeMethod('cancelPrayer', {'id': sehriNotifId});
        await _channel.invokeMethod('cancelPrayer', {'id': iftarNotifId});
      } catch (_) {}
      return;
    }

    await requestPermission();
    final azanKey = await getSelectedAzan();
    final customPath = await getCustomAzanPath();
    final stopLabel = LocaleService.t('আজান বন্ধ করুন', 'Stop Azan');

    final DateTime sehriEnd = prayerTimes.fajr.subtract(const Duration(minutes: 3));
    DateTime sehriAlertTime = sehriEnd.subtract(const Duration(minutes: 15));
    if (sehriAlertTime.isBefore(DateTime.now())) {
      sehriAlertTime = sehriAlertTime.add(const Duration(days: 1));
    }

    DateTime iftarAlertTime = prayerTimes.maghrib;
    if (iftarAlertTime.isBefore(DateTime.now())) {
      iftarAlertTime = iftarAlertTime.add(const Duration(days: 1));
    }

    try {
      await _channel.invokeMethod('schedulePrayer', {
        'id': sehriNotifId,
        'title': LocaleService.t('সেহরির সতর্কতা', 'Sehri Alert'),
        'body': LocaleService.t(
          'সেহরির শেষ সময় ঘনিয়ে আসছে।',
          'Sehri time is about to end.',
        ),
        'triggerAtMillis': sehriAlertTime.millisecondsSinceEpoch,
        'azanKey': 'default',
        'customPath': null,
        'stopLabel': stopLabel,
      });

      await _channel.invokeMethod('schedulePrayer', {
        'id': iftarNotifId,
        'title': LocaleService.t('ইফতারের সময় হয়েছে', 'Iftar Time'),
        'body': LocaleService.t(
          'ইফতারের সময় হয়েছে, দোয়া পড়ে নিন।',
          'It is time for Iftar, please recite the dua.',
        ),
        'triggerAtMillis': iftarAlertTime.millisecondsSinceEpoch,
        'azanKey': azanKey,
        'customPath': customPath,
        'stopLabel': stopLabel,
      });
    } catch (_) {}
  }
}
