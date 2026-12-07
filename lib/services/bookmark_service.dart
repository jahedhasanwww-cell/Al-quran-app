import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranBookmark {
  final int surahId;
  final String surahName;
  final int ayahNumber;
  final String arabicPreview;
  final String noteText;
  final int timestamp;

  const QuranBookmark({
    required this.surahId,
    required this.surahName,
    required this.ayahNumber,
    required this.arabicPreview,
    required this.noteText,
    required this.timestamp,
  });

  String get key => '${surahId}_$ayahNumber';

  Map<String, dynamic> toJson() => {
        'surahId': surahId,
        'surahName': surahName,
        'ayahNumber': ayahNumber,
        'arabicPreview': arabicPreview,
        'noteText': noteText,
        'timestamp': timestamp,
      };

  factory QuranBookmark.fromJson(Map<String, dynamic> map) => QuranBookmark(
        surahId: (map['surahId'] as num).toInt(),
        surahName: (map['surahName'] ?? '').toString(),
        ayahNumber: (map['ayahNumber'] as num).toInt(),
        arabicPreview: (map['arabicPreview'] ?? '').toString(),
        noteText: (map['noteText'] ?? '').toString(),
        timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
      );
}

class BookmarkService {
  static const _kBookmarksKey = 'quran_bookmarks_v1';
  static final ValueNotifier<int> bookmarksChanged = ValueNotifier<int>(0);

  static Future<List<QuranBookmark>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kBookmarksKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(raw);
      final items = list
          .map((e) => QuranBookmark.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveList(List<QuranBookmark> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_kBookmarksKey, encoded);
    bookmarksChanged.value++;
  }

  static Future<void> saveBookmark({
    required int surahId,
    required String surahName,
    required int ayahNumber,
    required String arabicPreview,
    String noteText = '',
  }) async {
    final list = await getAll();
    list.removeWhere((b) => b.surahId == surahId && b.ayahNumber == ayahNumber);
    list.insert(
      0,
      QuranBookmark(
        surahId: surahId,
        surahName: surahName,
        ayahNumber: ayahNumber,
        arabicPreview: arabicPreview,
        noteText: noteText.trim(),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _saveList(list);
  }

  static Future<void> removeBookmark(int surahId, int ayahNumber) async {
    final list = await getAll();
    list.removeWhere((b) => b.surahId == surahId && b.ayahNumber == ayahNumber);
    await _saveList(list);
  }

  static Future<QuranBookmark?> findBookmark(int surahId, int ayahNumber) async {
    final list = await getAll();
    for (final b in list) {
      if (b.surahId == surahId && b.ayahNumber == ayahNumber) return b;
    }
    return null;
  }
}
