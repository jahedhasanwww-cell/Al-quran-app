import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class _DhikrItem {
  final String arabic;
  final String bn;
  final String en;
  final int defaultTarget;

  const _DhikrItem(this.arabic, this.bn, this.en, this.defaultTarget);
}

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const List<_DhikrItem> _dhikrs = [
    _DhikrItem("سُبْحَانَ اللَّهِ", "সুবহানাল্লাহ", "SubhanAllah", 33),
    _DhikrItem("الْحَمْدُ لِلَّهِ", "আলহামদুলিল্লাহ", "Alhamdulillah", 33),
    _DhikrItem("اللَّهُ أَكْبَرُ", "আল্লাহু আকবার", "Allahu Akbar", 34),
    _DhikrItem("لَا إِلَٰهَ إِلَّا اللَّهُ", "লা ইলাহা ইল্লাল্লাহ", "La ilaha illallah", 100),
    _DhikrItem("أَسْتَغْفِرُ اللَّهَ", "আস্তাগফিরুল্লাহ", "Astaghfirullah", 100),
  ];

  int _selectedIdx = 0;
  int _count = 0;
  int _totalCount = 0;
  int _target = 33;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _count = prefs.getInt('tasbih_count') ?? 0;
      _totalCount = prefs.getInt('tasbih_total') ?? 0;
    });
  }

  Future<void> _saveCounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', _count);
    await prefs.setInt('tasbih_total', _totalCount);
  }

  void _increment() {
    HapticFeedback.lightImpact();
    setState(() {
      _count++;
      _totalCount++;
      if (_target > 0 && _count == _target) {
        HapticFeedback.heavyImpact();
      }
    });
    _saveCounts();
  }

  void _reset() {
    setState(() => _count = 0);
    _saveCounts();
  }

  @override
  Widget build(BuildContext context) {
    final dhikr = _dhikrs[_selectedIdx];
    final progress = _target > 0 ? (_count / _target).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("তাসবীহ কাউন্টার", "Digital Tasbih"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: LocaleService.t("রিসেট", "Reset"),
            onPressed: _reset,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // জিকির নির্বাচন চিপস
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _dhikrs.length,
                itemBuilder: (context, idx) {
                  final d = _dhikrs[idx];
                  final sel = idx == _selectedIdx;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: sel,
                      selectedColor: AppTheme.primary,
                      backgroundColor: AppTheme.surface,
                      label: Text(
                        LocaleService.isEnglish ? d.en : d.bn,
                        style: GoogleFonts.hindSiliguri(
                          color: sel ? Colors.white : AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedIdx = idx;
                          _target = d.defaultTarget;
                          _count = 0;
                        });
                        _saveCounts();
                      },
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 22),

            // আরবি জিকির কার্ড
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    dhikr.arabic,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      color: AppTheme.accentGold,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    LocaleService.isEnglish ? dhikr.en : dhikr.bn,
                    style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 16),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // বড় ট্যাপ কাউন্টার বাটন
            GestureDetector(
              onTap: _increment,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 210,
                    height: 210,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 8,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                    ),
                  ),
                  Container(
                    width: 184,
                    height: 184,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppTheme.primary.withOpacity(0.9), const Color(0xFF065F46)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "$_count",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "${LocaleService.t('লক্ষ্য', 'Target')}: $_target",
                          style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // নিচের মোট গণনা ও টার্গেট বাটন
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${LocaleService.t('মোট গণনা', 'Total')}: $_totalCount",
                  style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 14),
                ),
                Row(
                  children: [33, 99, 100].map((t) {
                    final active = _target == t;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: InkWell(
                        onTap: () => setState(() => _target = t),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: active ? AppTheme.primary : AppTheme.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            "$t",
                            style: GoogleFonts.poppins(
                              color: active ? Colors.white : AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
