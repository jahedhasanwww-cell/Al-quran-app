import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ContextualDuaInfo {
  final String type; // rain, thunder, wind, travel
  final String badgeBn;
  final String badgeEn;
  final String titleBn;
  final String titleEn;
  final String arabic;
  final String meaningBn;
  final String meaningEn;
  final String referenceBn;
  final String referenceEn;

  const ContextualDuaInfo({
    required this.type,
    required this.badgeBn,
    required this.badgeEn,
    required this.titleBn,
    required this.titleEn,
    required this.arabic,
    required this.meaningBn,
    required this.meaningEn,
    required this.referenceBn,
    required this.referenceEn,
  });
}

class ContextualDuaService {
  static const _kHomeLat = 'contextual_home_lat';
  static const _kHomeLng = 'contextual_home_lng';

  static const ContextualDuaInfo rainDua = ContextualDuaInfo(
    type: 'rain',
    badgeBn: 'বৃষ্টি হচ্ছে',
    badgeEn: 'Raining Now',
    titleBn: 'বৃষ্টির সময় পড়ার দোয়া',
    titleEn: 'Dua When It Rains',
    arabic: 'اللَّهُمَّ صَيِّبًا نَافِعًا',
    meaningBn: 'হে আল্লাহ! উপকারী ও কল্যাণকর বৃষ্টি বর্ষণ করুন।',
    meaningEn: 'O Allah, make it a beneficial and abundant rain.',
    referenceBn: 'সহীহ বুখারী: ১০৩২',
    referenceEn: 'Sahih al-Bukhari: 1032',
  );

  static const ContextualDuaInfo thunderDua = ContextualDuaInfo(
    type: 'thunder',
    badgeBn: 'বজ্রপাত / ঝড়',
    badgeEn: 'Thunderstorm',
    titleBn: 'বজ্রপাতের সময় পড়ার দোয়া',
    titleEn: 'Dua During Thunder',
    arabic: 'سُبْحَانَ الَّذِي يُسَبِّحُ الرَّعْدُ بِحَمْدِهِ وَالْمَلَائِكَةُ مِنْ خِيفَتِهِ',
    meaningBn: 'পবিত্র সেই মহান সত্তা, যাঁর প্রশংসাসহ বজ্র এবং ফেরেশতারা তাঁর ভয়ে তাসবীহ পাঠ করে।',
    meaningEn: 'Glory be to Him whom the thunder praises and the angels in awe of Him.',
    referenceBn: 'মুয়াত্তা মালিক: ১৮০০',
    referenceEn: 'Muwatta Malik: 1800',
  );

  static const ContextualDuaInfo windDua = ContextualDuaInfo(
    type: 'wind',
    badgeBn: 'ঝড়ো হাওয়া',
    badgeEn: 'Strong Wind',
    titleBn: 'ঝড়ো বাতাসের দোয়া',
    titleEn: 'Dua During Strong Wind',
    arabic: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَهَا وَأَعُوذُ بِكَ مِنْ شَرِّهَا',
    meaningBn: 'হে আল্লাহ! আমি আপনার কাছে এই বাতাসের কল্যাণ চাই এবং এর অনিষ্ট থেকে আশ্রয় চাই।',
    meaningEn: 'O Allah, I ask You for its goodness and seek refuge in You from its evil.',
    referenceBn: 'সুনানে আবু দাউদ: ৫০৯৭',
    referenceEn: 'Sunan Abi Dawud: 5097',
  );

  static const ContextualDuaInfo travelDua = ContextualDuaInfo(
    type: 'travel',
    badgeBn: 'ভ্রমণ শনাক্ত হয়েছে',
    badgeEn: 'Travel Detected',
    titleBn: 'সফরের (ভ্রমণের) দোয়া',
    titleEn: 'Dua for Traveling',
    arabic: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ',
    meaningBn: 'পবিত্র সেই সত্তা যিনি এই বাহনকে আমাদের অধীন করে দিয়েছেন, নতুবা আমরা একে বশ করতে পারতাম না। আর আমরা অবশ্যই আমাদের প্রতিপালকের কাছে ফিরে যাব।',
    meaningEn: 'Glory to Him who has subjected this to us, and we could never have done it ourselves; and surely to our Lord we shall return.',
    referenceBn: 'সূরা যুখরুফ: ১৩-১৪ • সহীহ মুসলিম',
    referenceEn: 'Surah Az-Zukhruf: 13-14 • Sahih Muslim',
  );

  static Future<ContextualDuaInfo?> detect({
    required double lat,
    required double lng,
  }) async {
    // ১. আবহাওয়া চেক (Open-Meteo Free API — কোনো API key লাগে না)
    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lng&current=weather_code,wind_speed_10m',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final cur = data['current'] as Map<String, dynamic>?;
        if (cur != null) {
          final int code = (cur['weather_code'] as num?)?.toInt() ?? 0;
          final double wind = (cur['wind_speed_10m'] as num?)?.toDouble() ?? 0.0;

          // WMO codes: 95, 96, 99 = Thunderstorm
          if (code == 95 || code == 96 || code == 99) {
            return thunderDua;
          }
          // WMO codes: 51-67 (Drizzle/Rain), 80-82 (Rain showers)
          if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) {
            return rainDua;
          }
          if (wind >= 35.0) {
            return windDua;
          }
        }
      }
    } catch (_) {}

    // ২. ভ্রমণ চেক (আগের সেভ করা অবস্থান থেকে ২০ কি.মি.+ দূরে গেলে)
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLat = prefs.getDouble(_kHomeLat);
      final savedLng = prefs.getDouble(_kHomeLng);

      if (savedLat == null || savedLng == null) {
        await prefs.setDouble(_kHomeLat, lat);
        await prefs.setDouble(_kHomeLng, lng);
      } else {
        final distMeters = Geolocator.distanceBetween(savedLat, savedLng, lat, lng);
        if (distMeters >= 20000) {
          return travelDua;
        }
      }
    } catch (_) {}

    return null;
  }
}
