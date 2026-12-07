import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/islamic_quiz_data.dart';
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class IslamicQuizScreen extends StatefulWidget {
  const IslamicQuizScreen({super.key});

  @override
  State<IslamicQuizScreen> createState() => _IslamicQuizScreenState();
}

class _IslamicQuizScreenState extends State<IslamicQuizScreen> {
  static const int _questionsPerSession = 5;

  List<QuizQuestion> _questions = [];
  int _currentIdx = 0;
  int? _selectedOpt;
  int _score = 0;
  bool _finished = false;
  bool _isPracticeMode = false;

  int _totalPoints = 0;
  bool _todayDone = false;
  int _todayScore = 0;

  @override
  void initState() {
    super.initState();
    _initQuiz();
  }

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _initQuiz() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final lastDate = prefs.getString('quiz_last_date');
    final totalPts = prefs.getInt('quiz_total_points') ?? 0;
    final tScore = (lastDate == today) ? (prefs.getInt('quiz_today_score') ?? 0) : 0;
    final done = lastDate == today;

    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final pool = List<QuizQuestion>.from(islamicQuizBank);
    pool.shuffle(Random(seed));

    if (!mounted) return;
    setState(() {
      _totalPoints = totalPts;
      _todayDone = done;
      _todayScore = tScore;
      _questions = pool.take(_questionsPerSession).toList();
      _currentIdx = 0;
      _selectedOpt = null;
      _score = 0;
      _finished = false;
      _isPracticeMode = false;
    });
  }

  void _startPractice() {
    final pool = List<QuizQuestion>.from(islamicQuizBank);
    pool.shuffle(Random());
    setState(() {
      _questions = pool.take(_questionsPerSession).toList();
      _currentIdx = 0;
      _selectedOpt = null;
      _score = 0;
      _finished = false;
      _isPracticeMode = true;
    });
  }

  Future<void> _selectOption(int index) async {
    if (_selectedOpt != null) return;
    final q = _questions[_currentIdx];
    final isCorrect = index == q.correctIndex;
    setState(() {
      _selectedOpt = index;
      if (isCorrect) _score++;
    });
  }

  Future<void> _nextQuestion() async {
    if (_currentIdx + 1 < _questions.length) {
      setState(() {
        _currentIdx++;
        _selectedOpt = null;
      });
    } else {
      if (!_isPracticeMode && !_todayDone) {
        final prefs = await SharedPreferences.getInstance();
        final earnedPoints = _score * 10;
        final newTotal = _totalPoints + earnedPoints;
        await prefs.setString('quiz_last_date', _todayKey());
        await prefs.setInt('quiz_today_score', _score);
        await prefs.setInt('quiz_total_points', newTotal);
        if (mounted) {
          setState(() {
            _totalPoints = newTotal;
            _todayDone = true;
            _todayScore = _score;
            _finished = true;
          });
        }
      } else {
        setState(() => _finished = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("ইসলামিক কুইজ", "Islamic Quiz"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentGold.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: AppTheme.accentGold, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "$_totalPoints",
                      style: GoogleFonts.poppins(
                        color: AppTheme.accentGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _questions.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : (_todayDone && !_isPracticeMode && !_finished)
              ? _buildAlreadyDoneView()
              : _finished
                  ? _buildResultView()
                  : _buildQuestionView(),
    );
  }

  Widget _buildAlreadyDoneView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.primary.withOpacity(0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded, color: AppTheme.accentGold, size: 64),
              const SizedBox(height: 14),
              Text(
                LocaleService.t("আজকের কুইজ সম্পন্ন হয়েছে!", "Today's Quiz Completed!"),
                textAlign: TextAlign.center,
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                LocaleService.t(
                  "আজকের স্কোর: $_todayScore / $_questionsPerSession\nমোট পয়েন্ট: $_totalPoints",
                  "Today's Score: $_todayScore / $_questionsPerSession\nTotal Points: $_totalPoints",
                ),
                textAlign: TextAlign.center,
                style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 15),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  LocaleService.t("অনুশীলন কুইজ খেলুন", "Play Practice Quiz"),
                  style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                onPressed: _startPractice,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.accentGold.withOpacity(0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.workspace_premium_rounded, color: AppTheme.accentGold, size: 68),
              const SizedBox(height: 12),
              Text(
                LocaleService.t("মাশাআল্লাহ!", "MashaAllah!"),
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.accentGold,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                LocaleService.t(
                  "সঠিক উত্তর: $_score / ${_questions.length}",
                  "Correct Answers: $_score / ${_questions.length}",
                ),
                style: GoogleFonts.hindSiliguri(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (!_isPracticeMode) ...[
                const SizedBox(height: 4),
                Text(
                  LocaleService.t(
                    "অর্জিত পয়েন্ট: +${_score * 10} (মোট: $_totalPoints)",
                    "Points Earned: +${_score * 10} (Total: $_totalPoints)",
                  ),
                  style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 14),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(
                  LocaleService.t("আবার অনুশীলন করুন", "Practice Again"),
                  style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold),
                ),
                onPressed: _startPractice,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView() {
    final q = _questions[_currentIdx];
    final options = LocaleService.isEnglish ? q.optionsEn : q.optionsBn;
    final progress = (_currentIdx + 1) / _questions.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService.t(
                  "প্রশ্ন ${_currentIdx + 1} / ${_questions.length}",
                  "Question ${_currentIdx + 1} / ${_questions.length}",
                ),
                style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontWeight: FontWeight.bold),
              ),
              Text(
                "${LocaleService.t('স্কোর', 'Score')}: $_score",
                style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.dividerColor,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
          ),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
            ),
            child: Text(
              LocaleService.isEnglish ? q.questionEn : q.questionBn,
              style: GoogleFonts.hindSiliguri(
                color: AppTheme.textPrimary,
                fontSize: 17.5,
                fontWeight: FontWeight.bold,
                height: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 16),

          ...List.generate(options.length, (idx) {
            final bool answered = _selectedOpt != null;
            final bool isSelected = _selectedOpt == idx;
            final bool isCorrect = idx == q.correctIndex;

            Color borderColor = AppTheme.dividerColor;
            Color bgColor = AppTheme.surface;
            if (answered) {
              if (isCorrect) {
                borderColor = AppTheme.primary;
                bgColor = AppTheme.primary.withOpacity(0.18);
              } else if (isSelected) {
                borderColor = AppTheme.error;
                bgColor = AppTheme.error.withOpacity(0.16);
              }
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.3),
              ),
              child: ListTile(
                title: Text(
                  options[idx],
                  style: GoogleFonts.hindSiliguri(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: answered
                    ? Icon(
                        isCorrect
                            ? Icons.check_circle_rounded
                            : (isSelected ? Icons.cancel_rounded : null),
                        color: isCorrect ? AppTheme.primary : AppTheme.error,
                      )
                    : null,
                onTap: () => _selectOption(idx),
              ),
            );
          }),

          if (_selectedOpt != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.subtleSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.35)),
              ),
              child: Text(
                LocaleService.isEnglish ? q.explanationEn : q.explanationBn,
                style: GoogleFonts.hindSiliguri(color: AppTheme.textPrimary, fontSize: 13.5, height: 1.5),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _nextQuestion,
              child: Text(
                _currentIdx + 1 < _questions.length
                    ? LocaleService.t("পরবর্তী প্রশ্ন", "Next Question")
                    : LocaleService.t("ফলাফল দেখুন", "View Result"),
                style: GoogleFonts.hindSiliguri(fontSize: 15.5, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
