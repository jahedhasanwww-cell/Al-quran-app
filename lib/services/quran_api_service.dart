import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../data/ayah_data.dart';
import '../models/ayah_model.dart';

class QuranWord {
  final String arabic;
  final String translation;
  final String transliteration;

  const QuranWord({
    required this.arabic,
    required this.translation,
    required this.transliteration,
  });
}

class TafsirResult {
  final String resourceName;
  final String text;

  const TafsirResult({
    required this.resourceName,
    required this.text,
  });
}

class QuranApiService {
  static const MethodChannel _utilsChannel = MethodChannel('com.alquran.app/utils');
  static String? _filesDirCache;

  static final Map<int, List<Ayah>> _translationCache = {};
  static final Map<int, List<Ayah>> _arabicOnlyCache = {};
  static final Map<String, Map<int, List<QuranWord>>> _wbwCache = {};
  static final Map<String, TafsirResult> _tafsirCache = {};

  static Future<String?> _getFilesDir() async {
    if (_filesDirCache != null) return _filesDirCache;
    try {
      _filesDirCache = await _utilsChannel.invokeMethod<String>('getFilesDir');
    } catch (_) {
      _filesDirCache = null;
    }
    return _filesDirCache;
  }

  static Future<File?> _surahCacheFile(int surahId, {required bool isArabicOnly}) async {
    final dir = await _getFilesDir();
    if (dir == null || dir.isEmpty) return null;
    final sub = Directory('$dir/offline_quran');
    if (!await sub.exists()) {
      await sub.create(recursive: true);
    }
    final prefix = isArabicOnly ? 'ar' : 'tr';
    return File('${sub.path}/${prefix}_$surahId.json');
  }

  static Future<List<Ayah>?> _readCachedSurah(int surahId, {required bool isArabicOnly}) async {
    try {
      final f = await _surahCacheFile(surahId, isArabicOnly: isArabicOnly);
      if (f == null || !await f.exists()) return null;
      final List<dynamic> list = jsonDecode(await f.readAsString());
      return list
          .map(
            (m) => Ayah(
              number: (m['n'] as num).toInt(),
              arabicText: (m['a'] ?? '').toString(),
              bengaliText: (m['b'] ?? '').toString(),
              page: (m['p'] as num?)?.toInt() ?? 1,
            ),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeCachedSurah(
    int surahId,
    List<Ayah> ayahs, {
    required bool isArabicOnly,
  }) async {
    try {
      final f = await _surahCacheFile(surahId, isArabicOnly: isArabicOnly);
      if (f == null) return;
      final encoded = jsonEncode(
        ayahs
            .map((a) => {'n': a.number, 'a': a.arabicText, 'b': a.bengaliText, 'p': a.page})
            .toList(),
      );
      await f.writeAsString(encoded);
    } catch (_) {}
  }

  /// অফলাইনে কতগুলো সূরা সেভ করা আছে তা যাচাই
  static Future<int> getOfflineDownloadedCount() async {
    try {
      final dir = await _getFilesDir();
      if (dir == null || dir.isEmpty) return 1;
      final sub = Directory('$dir/offline_quran');
      if (!await sub.exists()) return 1;
      final files = sub
          .listSync()
          .whereType<File>()
          .where((f) => f.path.split(Platform.pathSeparator).last.startsWith('tr_'))
          .length;
      return files > 0 ? files : 1;
    } catch (_) {
      return 1;
    }
  }

  /// পুরো ১১৪ সূরা (আরবি + বাংলা অনুবাদ) এক ক্লিকে অফলাইনে ডাউনলোড
  static Future<void> downloadFullQuranForOffline({
    void Function(double progress, String status)? onProgress,
  }) async {
    onProgress?.call(0.1, 'আরবি কুরআন ডাউনলোড হচ্ছে...');
    final arRes = await http
        .get(Uri.parse('https://api.alquran.cloud/v1/quran/quran-uthmani'))
        .timeout(const Duration(seconds: 45));
    if (arRes.statusCode != 200) {
      throw Exception('Arabic download failed (${arRes.statusCode})');
    }

    onProgress?.call(0.45, 'বাংলা অনুবাদ ডাউনলোড হচ্ছে...');
    final bnRes = await http
        .get(Uri.parse('https://api.alquran.cloud/v1/quran/bn.bengali'))
        .timeout(const Duration(seconds: 45));
    if (bnRes.statusCode != 200) {
      throw Exception('Bengali download failed (${bnRes.statusCode})');
    }

    onProgress?.call(0.75, 'অফলাইন স্টোরেজে সেভ হচ্ছে...');
    final List<dynamic> arSurahs = jsonDecode(arRes.body)['data']['surahs'];
    final List<dynamic> bnSurahs = jsonDecode(bnRes.body)['data']['surahs'];

    for (int s = 0; s < arSurahs.length; s++) {
      final int surahId = (arSurahs[s]['number'] as num).toInt();
      final List<dynamic> arAyahs = arSurahs[s]['ayahs'];
      final List<dynamic> bnAyahs = s < bnSurahs.length ? bnSurahs[s]['ayahs'] : [];

      final List<Ayah> trList = [];
      final List<Ayah> arOnlyList = [];

      for (int i = 0; i < arAyahs.length; i++) {
        final int ayahNum = (arAyahs[i]['numberInSurah'] as num).toInt();
        final int pageNum = (arAyahs[i]['page'] as num?)?.toInt() ?? 1;
        String arabicText = (arAyahs[i]['text'] ?? '').toString().trim();
        final String bnText = i < bnAyahs.length ? (bnAyahs[i]['text'] ?? '').toString().trim() : '';

        if (surahId != 1 && surahId != 9 && ayahNum == 1) {
          arabicText = _stripBismillahPrefix(arabicText);
        }

        trList.add(Ayah(number: ayahNum, arabicText: arabicText, bengaliText: bnText, page: pageNum));
        arOnlyList.add(Ayah(number: ayahNum, arabicText: arabicText, bengaliText: '', page: pageNum));
      }

      _translationCache[surahId] = trList;
      _arabicOnlyCache[surahId] = arOnlyList;
      await _writeCachedSurah(surahId, trList, isArabicOnly: false);
      await _writeCachedSurah(surahId, arOnlyList, isArabicOnly: true);

      if (s % 10 == 0) {
        onProgress?.call(0.75 + (0.25 * (s / arSurahs.length)), 'সূরা $surahId / 114 সেভ হচ্ছে...');
      }
    }

    onProgress?.call(1.0, 'সম্পন্ন!');
  }

  /// অর্থসহ কুরআন মাজীদ (মেমরি -> অফলাইন ডিস্ক -> অনলাইন API + অটো অফলাইন সেভ)
  static Future<List<Ayah>> getSurahWithTranslation(int surahId) async {
    if (_translationCache.containsKey(surahId)) {
      return _translationCache[surahId]!;
    }

    final diskCached = await _readCachedSurah(surahId, isArabicOnly: false);
    if (diskCached != null && diskCached.isNotEmpty) {
      _translationCache[surahId] = diskCached;
      return diskCached;
    }

    if (surahId == 1) {
      _translationCache[1] = fatihaAyahs;
      return fatihaAyahs;
    }

    final uri = Uri.parse(
      'https://api.alquran.cloud/v1/surah/$surahId/editions/quran-uthmani,bn.bengali',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('সার্ভার থেকে সূরা লোড করা যায়নি (${response.statusCode})');
    }

    final Map<String, dynamic> body = jsonDecode(response.body);
    final List<dynamic> data = body['data'];
    final List<dynamic> arabicAyahs = data[0]['ayahs'];
    final List<dynamic> bengaliAyahs = data[1]['ayahs'];

    final List<Ayah> result = [];
    for (int i = 0; i < arabicAyahs.length; i++) {
      final int ayahNum = arabicAyahs[i]['numberInSurah'] as int;
      final int pageNum = (arabicAyahs[i]['page'] as int?) ?? 1;
      String arabicText = (arabicAyahs[i]['text'] as String).trim();
      final String bengaliText = i < bengaliAyahs.length
          ? (bengaliAyahs[i]['text'] as String).trim()
          : '';

      if (surahId != 1 && surahId != 9 && ayahNum == 1) {
        arabicText = _stripBismillahPrefix(arabicText);
      }

      result.add(
        Ayah(
          number: ayahNum,
          arabicText: arabicText,
          bengaliText: bengaliText,
          page: pageNum,
        ),
      );
    }

    _translationCache[surahId] = result;
    await _writeCachedSurah(surahId, result, isArabicOnly: false);
    return result;
  }

  /// হিফজ কুরআন (শুধু আরবি টেক্সট + মুসহাফ পৃষ্ঠা নম্বর + অফলাইন ক্যাশ)
  static Future<List<Ayah>> getSurahArabicOnly(int surahId) async {
    if (_arabicOnlyCache.containsKey(surahId)) {
      return _arabicOnlyCache[surahId]!;
    }

    final diskCached = await _readCachedSurah(surahId, isArabicOnly: true);
    if (diskCached != null && diskCached.isNotEmpty) {
      _arabicOnlyCache[surahId] = diskCached;
      return diskCached;
    }

    // যদি অনুবাদসহ ভার্সন ডিস্কে থাকে, সেখান থেকেও অফলাইনে আরবি দেখাতে পারবে
    final trDisk = await _readCachedSurah(surahId, isArabicOnly: false);
    if (trDisk != null && trDisk.isNotEmpty) {
      final list = trDisk
          .map((a) => Ayah(number: a.number, arabicText: a.arabicText, bengaliText: '', page: a.page))
          .toList();
      _arabicOnlyCache[surahId] = list;
      return list;
    }

    if (surahId == 1) {
      final list = fatihaAyahs
          .map((a) => Ayah(number: a.number, arabicText: a.arabicText, bengaliText: '', page: 1))
          .toList();
      _arabicOnlyCache[1] = list;
      return list;
    }

    final uri = Uri.parse(
      'https://api.alquran.cloud/v1/surah/$surahId/quran-uthmani',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('সার্ভার থেকে সূরা লোড করা যায়নি (${response.statusCode})');
    }

    final Map<String, dynamic> body = jsonDecode(response.body);
    final List<dynamic> arabicAyahs = body['data']['ayahs'];

    final List<Ayah> result = [];
    for (int i = 0; i < arabicAyahs.length; i++) {
      final int ayahNum = arabicAyahs[i]['numberInSurah'] as int;
      final int pageNum = (arabicAyahs[i]['page'] as int?) ?? 1;
      String arabicText = (arabicAyahs[i]['text'] as String).trim();

      if (surahId != 1 && surahId != 9 && ayahNum == 1) {
        arabicText = _stripBismillahPrefix(arabicText);
      }

      result.add(
        Ayah(
          number: ayahNum,
          arabicText: arabicText,
          bengaliText: '',
          page: pageNum,
        ),
      );
    }

    _arabicOnlyCache[surahId] = result;
    await _writeCachedSurah(surahId, result, isArabicOnly: true);
    return result;
  }

  /// ওয়ার্ড বাই ওয়ার্ড ট্রান্সলেশন (Quran.com v4 API — বাংলা/ইংরেজি)
  static Future<Map<int, List<QuranWord>>> getSurahWordByWord(
    int surahId, {
    required bool isEnglish,
  }) async {
    final lang = isEnglish ? 'en' : 'bn';
    final cacheKey = '${surahId}_$lang';
    if (_wbwCache.containsKey(cacheKey)) {
      return _wbwCache[cacheKey]!;
    }

    final Map<int, List<QuranWord>> map = {};
    int page = 1;
    int? nextPage = 1;

    while (nextPage != null && page <= 10) {
      final uri = Uri.parse(
        'https://api.quran.com/api/v4/verses/by_chapter/$surahId'
        '?language=$lang&words=true&word_fields=text_uthmani&per_page=50&page=$page',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('WBW API error (${res.statusCode})');
      }

      final Map<String, dynamic> body = jsonDecode(res.body);
      final List<dynamic> verses = body['verses'] ?? [];
      for (final v in verses) {
        final int vNum = (v['verse_number'] as num?)?.toInt() ?? 0;
        final List<dynamic> wordsRaw = v['words'] ?? [];
        final List<QuranWord> words = [];
        for (final w in wordsRaw) {
          final charType = (w['char_type_name'] ?? '').toString();
          if (charType == 'end') continue;
          final arabic = (w['text_uthmani'] ?? w['text'] ?? '').toString().trim();
          final transObj = w['translation'] as Map<String, dynamic>?;
          final translitObj = w['transliteration'] as Map<String, dynamic>?;
          final tr = (transObj?['text'] ?? '').toString().trim();
          final tl = (translitObj?['text'] ?? '').toString().trim();
          if (arabic.isNotEmpty) {
            words.add(QuranWord(arabic: arabic, translation: tr, transliteration: tl));
          }
        }
        if (vNum > 0 && words.isNotEmpty) {
          map[vNum] = words;
        }
      }

      final pagination = body['pagination'] as Map<String, dynamic>?;
      final np = pagination?['next_page'];
      if (np is num) {
        nextPage = np.toInt();
        page = nextPage;
      } else {
        nextPage = null;
      }
    }

    _wbwCache[cacheKey] = map;
    return map;
  }

  /// আয়াতের তাফসীর (Quran.com v4 API)
  static Future<TafsirResult> getAyahTafsir({
    required int surahId,
    required int ayahNumber,
    required int tafsirId,
  }) async {
    final cacheKey = '${tafsirId}_$surahId:$ayahNumber';
    if (_tafsirCache.containsKey(cacheKey)) {
      return _tafsirCache[cacheKey]!;
    }

    final fallbackOrder = <int>[
      tafsirId,
      if (tafsirId != 164) 164,
      if (tafsirId != 166) 166,
      if (tafsirId != 169) 169,
    ];

    for (final id in fallbackOrder) {
      try {
        final uri = Uri.parse(
          'https://api.quran.com/api/v4/tafsirs/$id/by_ayah/$surahId:$ayahNumber',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final tObj = body['tafsir'] as Map<String, dynamic>?;
          final rawText = (tObj?['text'] ?? '').toString();
          final cleaned = _stripHtml(rawText);
          if (cleaned.isNotEmpty) {
            final resName = (tObj?['resource_name'] ?? 'Tafsir').toString();
            final result = TafsirResult(resourceName: resName, text: cleaned);
            _tafsirCache[cacheKey] = result;
            return result;
          }
        }
      } catch (_) {}
    }

    throw Exception('Tafsir unavailable');
  }

  static String _stripHtml(String html) {
    var out = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</div>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
    out = out.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    return out;
  }

  static String _stripBismillahPrefix(String text) {
    const bismillahVariants = [
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ',
    ];
    for (final b in bismillahVariants) {
      if (text.startsWith(b)) {
        return text.substring(b.length).trim();
      }
    }
    return text;
  }
}
