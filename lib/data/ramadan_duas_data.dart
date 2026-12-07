class RamadanDua {
  final String titleBn;
  final String titleEn;
  final String arabic;
  final String translationBn;
  final String translationEn;

  const RamadanDua({
    required this.titleBn,
    required this.titleEn,
    required this.arabic,
    required this.translationBn,
    required this.translationEn,
  });
}

const RamadanDua sehriDua = RamadanDua(
  titleBn: "সেহরির দোয়া (রোজার নিয়ত)",
  titleEn: "Sehri Dua (Niyyah for Fasting)",
  arabic: "نَوَيْتُ اَنْ اَصُوْمَ غَدًا مِّنْ شَهْرِ رَمَضَانَ",
  translationBn: "হে আল্লাহ! আমি আগামীকাল পবিত্র রমজান মাসের রোজা রাখার নিয়ত করলাম।",
  translationEn: "O Allah! I intend to keep the fast for tomorrow in the holy month of Ramadan.",
);

const RamadanDua iftarDua = RamadanDua(
  titleBn: "ইফতারের দোয়া",
  titleEn: "Iftar Dua",
  arabic: "اَللّٰهُمَّ اِنِّى لَكَ صُمْتُ وَبِكَ اٰمَنْتُ وَعَلٰى رِزْقِكَ اَفْطَرْتُ",
  translationBn: "হে আল্লাহ! আমি আপনারই জন্য রোজা রেখেছি, আপনার উপর ঈমান এনেছি এবং আপনার দেওয়া রিজিক দ্বারা ইফতার করছি।",
  translationEn: "O Allah! I fasted for You, I believe in You, and I break my fast with Your sustenance.",
);
