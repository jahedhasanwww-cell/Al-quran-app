class Surah {
  final int id;
  final String nameArabic;
  final String nameBengali;
  final String meaning;
  final int ayahCount;
  final String type; // Makki or Madani

  Surah({
    required this.id,
    required this.nameArabic,
    required this.nameBengali,
    required this.meaning,
    required this.ayahCount,
    required this.type,
  });
}
