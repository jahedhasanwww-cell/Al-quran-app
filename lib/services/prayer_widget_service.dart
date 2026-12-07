import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'hijri_date_service.dart';
import 'locale_service.dart';

class PrayerWidgetService {
  static const MethodChannel _channel = MethodChannel('com.alquran.app/widget');

  static Future<void> updateWidget(PrayerTimes pt) async {
    final fmt = DateFormat('h:mm');
    final sunriseFmt = DateFormat('HH:mm');
    final now = DateTime.now();

    try {
      await _channel.invokeMethod('updateWidget', {
        'isEn': LocaleService.isEnglish,
        'hijri': HijriDateService.formatHijriShort(now),
        'sunrise': sunriseFmt.format(pt.sunrise),
        'fajrStr': fmt.format(pt.fajr),
        'dhuhrStr': fmt.format(pt.dhuhr),
        'asrStr': fmt.format(pt.asr),
        'maghribStr': fmt.format(pt.maghrib),
        'ishaStr': fmt.format(pt.isha),
        'fajrMs': pt.fajr.millisecondsSinceEpoch,
        'dhuhrMs': pt.dhuhr.millisecondsSinceEpoch,
        'asrMs': pt.asr.millisecondsSinceEpoch,
        'maghribMs': pt.maghrib.millisecondsSinceEpoch,
        'ishaMs': pt.isha.millisecondsSinceEpoch,
      });
    } catch (_) {}
  }
}
