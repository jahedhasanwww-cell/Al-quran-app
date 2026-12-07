import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalcMethodOption {
  final String key;
  final String nameBn;
  final String nameEn;
  final CalculationMethod method;

  const CalcMethodOption({
    required this.key,
    required this.nameBn,
    required this.nameEn,
    required this.method,
  });
}

class NawafilTimes {
  final DateTime tahajjudStart;
  final DateTime tahajjudEnd;
  final DateTime ishraqStart;
  final DateTime chashtStart;
  final DateTime chashtEnd;

  const NawafilTimes({
    required this.tahajjudStart,
    required this.tahajjudEnd,
    required this.ishraqStart,
    required this.chashtStart,
    required this.chashtEnd,
  });
}

class PrayerSettingsService {
  static const _kMadhabKey = 'prayer_madhab_key';
  static const _kMethodKey = 'prayer_calc_method_key';
  static const _kShowNawafilKey = 'prayer_show_nawafil';
  static const _kLastLatKey = 'last_known_lat';
  static const _kLastLngKey = 'last_known_lng';

  static final ValueNotifier<int> settingsChanged = ValueNotifier<int>(0);

  static String _madhabKey = 'shafi';
  static String _methodKey = 'umm_al_qura';
  static bool _showNawafil = true;
  static double _cachedLat = 16.9689;
  static double _cachedLng = 42.8325;

  static const List<CalcMethodOption> methods = [
    CalcMethodOption(
      key: 'umm_al_qura',
      nameBn: 'উম্মুল কুরা (মক্কা / সৌদি আরব)',
      nameEn: 'Umm Al-Qura (Makkah / KSA)',
      method: CalculationMethod.umm_al_qura,
    ),
    CalcMethodOption(
      key: 'karachi',
      nameBn: 'করাচি (বাংলাদেশ / ভারত / পাকিস্তান)',
      nameEn: 'Karachi (BD / India / Pakistan)',
      method: CalculationMethod.karachi,
    ),
    CalcMethodOption(
      key: 'muslim_world_league',
      nameBn: 'মুসলিম ওয়ার্ল্ড লিগ (MWL)',
      nameEn: 'Muslim World League (MWL)',
      method: CalculationMethod.muslim_world_league,
    ),
    CalcMethodOption(
      key: 'egyptian',
      nameBn: 'মিশরীয় পদ্ধতি (Egyptian)',
      nameEn: 'Egyptian General Authority',
      method: CalculationMethod.egyptian,
    ),
    CalcMethodOption(
      key: 'north_america',
      nameBn: 'উত্তর আমেরিকা (ISNA)',
      nameEn: 'North America (ISNA)',
      method: CalculationMethod.north_america,
    ),
    CalcMethodOption(
      key: 'dubai',
      nameBn: 'দুবাই (UAE)',
      nameEn: 'Dubai (UAE)',
      method: CalculationMethod.dubai,
    ),
    CalcMethodOption(
      key: 'qatar',
      nameBn: 'কাতার (Qatar)',
      nameEn: 'Qatar',
      method: CalculationMethod.qatar,
    ),
    CalcMethodOption(
      key: 'kuwait',
      nameBn: 'কুয়েত (Kuwait)',
      nameEn: 'Kuwait',
      method: CalculationMethod.kuwait,
    ),
    CalcMethodOption(
      key: 'singapore',
      nameBn: 'সিঙ্গাপুর (Singapore)',
      nameEn: 'Singapore',
      method: CalculationMethod.singapore,
    ),
    CalcMethodOption(
      key: 'turkey',
      nameBn: 'তুরস্ক (Turkey)',
      nameEn: 'Turkey (Diyanet)',
      method: CalculationMethod.turkey,
    ),
  ];

  static String get madhabKey => _madhabKey;
  static String get methodKey => _methodKey;
  static bool get showNawafil => _showNawafil;
  static double get cachedLat => _cachedLat;
  static double get cachedLng => _cachedLng;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _madhabKey = prefs.getString(_kMadhabKey) ?? 'shafi';
    _methodKey = prefs.getString(_kMethodKey) ?? 'umm_al_qura';
    _showNawafil = prefs.getBool(_kShowNawafilKey) ?? true;
    _cachedLat = prefs.getDouble('manual_city_lat') ?? prefs.getDouble(_kLastLatKey) ?? 16.9689;
    _cachedLng = prefs.getDouble('manual_city_lng') ?? prefs.getDouble(_kLastLngKey) ?? 42.8325;
  }

  static Future<void> setMadhab(String key) async {
    _madhabKey = key;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMadhabKey, key);
    settingsChanged.value++;
  }

  static Future<void> setMethod(String key) async {
    _methodKey = key;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMethodKey, key);
    settingsChanged.value++;
  }

  static Future<void> saveLastCoordinates(double lat, double lng) async {
    _cachedLat = lat;
    _cachedLng = lng;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kLastLatKey, lat);
    await prefs.setDouble(_kLastLngKey, lng);
  }

  static Future<void> setShowNawafil(bool show) async {
    _showNawafil = show;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kShowNawafilKey, show);
    settingsChanged.value++;
  }

  static CalculationParameters getCalculationParameters() {
    final opt = methods.firstWhere(
      (m) => m.key == _methodKey,
      orElse: () => methods.first,
    );
    final params = opt.method.getParameters();
    params.madhab = _madhabKey == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    return params;
  }

  /// বেসিক নামাজের সময় থেকে তাহাজ্জুদ (রাতের শেষ তৃতীয়াংশ), ইশরাক ও চাশতের সময় হিসাব
  static NawafilTimes computeNawafilTimes(PrayerTimes pt) {
    final DateTime nextFajr = pt.fajr.isBefore(pt.maghrib)
        ? pt.fajr.add(const Duration(days: 1))
        : pt.fajr;
    final int nightMinutes = nextFajr.difference(pt.maghrib).inMinutes;
    final int lastThirdMinutes = (nightMinutes / 3).round();

    final DateTime tahajjudStart = nextFajr.subtract(Duration(minutes: lastThirdMinutes));
    final DateTime tahajjudEnd = nextFajr;
    final DateTime ishraqStart = pt.sunrise.add(const Duration(minutes: 15));
    final DateTime chashtStart = pt.sunrise.add(const Duration(minutes: 45));
    final DateTime chashtEnd = pt.dhuhr.subtract(const Duration(minutes: 10));

    return NawafilTimes(
      tahajjudStart: tahajjudStart,
      tahajjudEnd: tahajjudEnd,
      ishraqStart: ishraqStart,
      chashtStart: chashtStart,
      chashtEnd: chashtEnd,
    );
  }
}
