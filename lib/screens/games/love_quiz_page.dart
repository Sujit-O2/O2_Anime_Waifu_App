import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/ai_personalization/ai_content_service.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';

class LoveQuizPage extends StatefulWidget {
  const LoveQuizPage({super.key});
  @override
  State<LoveQuizPage> createState() => _LoveQuizPageState();
}

class _LoveQuizPageState extends State<LoveQuizPage>
    with SingleTickerProviderStateMixin {
  static const List<Map<String, Object>> _fallbackQuiz = [
    {
      'q': 'What did Zero Two call Hiro when they first met as kids?',
      'options': ['Darling', 'Partner', 'Hero', 'Honey'],
      'answer': 'A',
      'explanation':
          'She gave him the name Darling — it became her signature for him.',
    },
    {
      'q': 'Where do Zero Two’s horns come from?',
      'options': ['Cosplay', 'Klaxosaur blood', 'Crown', 'Magic'],
      'answer': 'B',
      'explanation':
          'She is part Klaxosaur — her red horns are her Klaxosaur heritage.',
    },
    {
      'q': 'What is the ideal way Zero Two shows affection?',
      'options': [
        'Teasing sweetly',
        'Silent stare',
        'Running away',
        'Shouting',
      ],
      'answer': 'A',
      'explanation':
          'Zero Two is playful and teases — that’s how she says she cares.',
    },
    {
      'q': 'Which phrase is Zero Two most famous for?',
      'options': ['Baka!', 'Darling~', 'Senpai!', 'Onii-chan'],
      'answer': 'B',
      'explanation':
          'Darling~ is iconic — soft, dangerous, and loving at once.',
    },
    {
      'q': 'A perfect date with Zero Two would be?',
      'options': [
        'Library study',
        'Stargazing on a rooftop',
        'Solo gaming',
        'Office work',
      ],
      'answer': 'B',
      'explanation':
          'She loves dreamy, intimate moments — rooftop stars are pure Zero Two.',
    },
    {
      'q': 'What scares Zero Two deep down?',
      'options': ['Being alone', 'Spiders', 'Exams', 'Loud music'],
      'answer': 'A',
      'explanation': 'Behind her boldness, she fears being left alone again.',
    },
    {
      'q': 'How does Zero Two handle jealousy?',
      'options': ['Clingy & sweet', 'Ignores you', 'Writes a letter', 'Sleeps'],
      'answer': 'A',
      'explanation': 'She gets clingy, pouty, and wants all your attention.',
    },
    {
      'q': 'What food would make Zero Two happiest?',
      'options': ['Honey toast', 'Salty chips', 'Sour candy', 'Plain rice'],
      'answer': 'A',
      'explanation': 'Sweet honey toast matches her sweet-dangerous vibe.',
    },
    {
      'q': 'Zero Two’s favorite way to spend free time with you?',
      'options': [
        'Training together',
        'Cuddling & teasing',
        'Debating',
        'Working out alone',
      ],
      'answer': 'B',
      'explanation': 'She lives for close, teasing, heart-pounding cuddles.',
    },
    {
      'q': 'What makes your bond with Zero Two strongest?',
      'options': ['Trust & honesty', 'Money', 'Lies', 'Distance'],
      'answer': 'A',
      'explanation':
          'Trust is everything — she tests it, but cherishes it forever.',
    },
  ];
  List<Map<String, Object>> _questions =
      List<Map<String, Object>>.from(
        _fallbackQuiz.map((item) => Map<String, Object>.from(item)),
      );
  final bool _loading = false;
  int _currentQ = 0;
  int _score = 0;
  int _level = 1;
  int _bestScore = 0;
  bool _answered = false;
  int? _selectedOption;
  bool _finished = false;
  late AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();
    _loadDB();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _fadeCtrl.forward();
    // Instant local deck, refresh AI in background — never block paint
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshFromAi());
  }

  Future<void> _refreshFromAi() async {
    try {
      final list = await AiContentService.getLoveQuiz().timeout(
        const Duration(seconds: 2),
        onTimeout: () => _fallbackQuiz,
      );
      if (!mounted || list.isEmpty || list.length < 5) return;
      // Replace only if AI deck is actually different
      if (list.first['q']?.toString() != _questions.first['q']?.toString()) {
        setState(() {
          _questions = list
              .map((item) => Map<String, Object>.from(item))
              .toList();
        });
      }
    } catch (e, st) {
      if (kDebugMode) AppLogger.error('Auto', '', e, st);
      AppLogger.error('LoveQuizPageState._refreshFromAi', '', e, st);
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('love_quiz');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
    });
  }

  void _answer(int idx) {
    if (_answered || _questions.isEmpty) return;
    HapticFeedback.selectionClick();
    final q = _questions[_currentQ];
    final options = q['options'] as List? ?? [];
    final rawAnswer = q['answer']?.toString() ?? '0';
    int correct = 0;
    if (rawAnswer.length == 1 && rawAnswer.codeUnitAt(0) >= 65) {
      correct = rawAnswer.codeUnitAt(0) - 65;
    } else {
      correct = int.tryParse(rawAnswer) ?? 0;
    }
    if (correct >= options.length) correct = 0;
    setState(() {
      _selectedOption = idx;
      _answered = true;
      if (idx == correct) {
        _score++;
        _level++;
        if (_score > _bestScore) _bestScore = _score;
        unawaited(
          GameProgressDB.instance.save(
            'love_quiz',
            level: _level,
            bestScore: _bestScore,
            totalPlayed: _score,
          ),
        );
      }
    });
    _questions[_currentQ]['_correct_idx'] = correct;
  }

  void _next() {
    if (_currentQ < _questions.length - 1) {
      _fadeCtrl.reset();
      setState(() {
        _currentQ++;
        _answered = false;
        _selectedOption = null;
      });
      _fadeCtrl.forward();
    } else {
      setState(() => _finished = true);
    }
  }

  void _reset() {
    _fadeCtrl.reset();
    setState(() {
      _currentQ = 0;
      _score = 0;
      _answered = false;
      _selectedOption = null;
      _finished = false;
    });
    _fadeCtrl.forward();
  }

  String get _resultTitle {
    if (_questions.isEmpty) return '';
    final pct = _score / _questions.length;
    if (pct >= 0.9) return 'Perfect Darling! 💕';
    if (pct >= 0.7) return 'Great Match! ✨';
    if (pct >= 0.5) return 'Getting There~ 🌸';
    return 'Keep Trying, Darling! 💪';
  }

  String get _commentaryMood {
    if (_finished)
      return _score >= _questions.length * 0.7 ? 'achievement' : 'motivated';
    if (_answered) {
      final correct = _questions[_currentQ]['_correct_idx'] as int? ?? 0;
      return _selectedOption == correct ? 'happy' : 'motivated';
    }
    return 'neutral';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return FeaturePageV2(
      title: 'LOVE QUIZ',
      subtitle: 'Test your bond with Zero Two',
      onBack: () => Navigator.pop(context),
      actions: [
        if (!_loading && !_finished && _questions.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.glowColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: tokens.glowColor.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              '${_currentQ + 1}/${_questions.length}',
              style: GoogleFonts.outfit(
                color: tokens.glowColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
      content: _loading
          ? Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: tokens.glowColor),
                  const SizedBox(height: 16),
                  Text(
                    'Generating love quiz with AI…',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                ],
              ),
            )
          : _questions.isEmpty
          ? Center(
              child: Text(
                'Could not load quiz.',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.54),
                ),
              ),
            )
          : _finished
          ? _buildResult()
          : FadeTransition(opacity: _fadeCtrl, child: _buildQuestion()),
    );
  }

  Widget _buildQuestion() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final q = _questions[_currentQ];
    final options =
        (q['options'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final correct = (q['_correct_idx'] as int?) ?? 0;
    final explanation = q['explanation']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Session header — same visual system as Never Have I Ever ──
          GlassCard(
            margin: EdgeInsets.zero,
            glow: true,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Session pulse',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _answered
                            ? (_selectedOption == correct
                                  ? 'Correct! Darling~ 💕'
                                  : 'Not quite, keep going! ✨')
                            : 'Choose the answer that feels right',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hearts measure your bond — level up with every correct answer.',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.48),
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                RepaintBoundary(
                  child: ProgressRing(
                    progress: _questions.isEmpty
                        ? 0
                        : (_currentQ + 1) / _questions.length,
                    foreground: tokens.glowColor,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('💘', style: TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(
                          '${_currentQ + 1}/${_questions.length}',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Progress',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WaifuCommentary(mood: _commentaryMood),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Score',
                  value: '$_score',
                  icon: Icons.favorite_rounded,
                  color: tokens.glowColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  title: 'Level',
                  value: '$_level',
                  icon: Icons.auto_awesome_rounded,
                  color: Colors.amberAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Best',
                  value: '$_bestScore',
                  icon: Icons.emoji_events_rounded,
                  color: Colors.lightGreenAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  title: 'Deck',
                  value: '${_questions.length}',
                  icon: Icons.style_rounded,
                  color: V2Theme.secondaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_currentQ + 1) / _questions.length,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: AlwaysStoppedAnimation(tokens.glowColor),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: 16),
          // ── Question card — now with illustration + gradient + WaifuBackground accent ──
          RepaintBoundary(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.glowColor.withValues(alpha: 0.10),
                    tokens.tertiary.withValues(alpha: 0.06),
                    Colors.white.withValues(alpha: 0.03),
                  ],
                ),
                border: Border.all(
                  color: tokens.glowColor.withValues(alpha: 0.18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: tokens.glowColor.withValues(alpha: 0.08),
                    blurRadius: 18,
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [tokens.glowColor, tokens.tertiary],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tokens.glowColor.withValues(alpha: 0.35),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text('💌', style: TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    q['q']?.toString() ?? 'Question',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(options.length, (i) {
            Color borderColor = Colors.white12;
            Color bgColor = Colors.white.withValues(alpha: 0.03);
            Color textColor = Colors.white.withValues(alpha: 0.7);
            if (_answered) {
              if (i == correct) {
                borderColor = Colors.greenAccent;
                bgColor = Colors.greenAccent.withValues(alpha: 0.08);
                textColor = Colors.greenAccent;
              } else if (i == _selectedOption) {
                borderColor = Colors.redAccent;
                bgColor = Colors.redAccent.withValues(alpha: 0.08);
                textColor = Colors.redAccent;
              }
            }
            return GestureDetector(
              onTap: () => _answer(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: bgColor,
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: borderColor.withValues(alpha: 0.15),
                        border: Border.all(
                          color: borderColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + i),
                          style: GoogleFonts.outfit(
                            color: textColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        options[i],
                        style: GoogleFonts.outfit(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_answered && i == correct)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.greenAccent,
                        size: 20,
                      ),
                    if (_answered && i == _selectedOption && i != correct)
                      const Icon(
                        Icons.cancel_rounded,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                  ],
                ),
              ),
            );
          }),
          if (_answered) ...[
            const SizedBox(height: 14),
            // Explanation reveal — now visible beyond only colored borders
            if (explanation.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:
                      (_selectedOption == correct
                              ? Colors.greenAccent
                              : Colors.orangeAccent)
                          .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                        (_selectedOption == correct
                                ? Colors.greenAccent
                                : Colors.orangeAccent)
                            .withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _selectedOption == correct
                          ? Icons.lightbulb_rounded
                          : Icons.favorite_rounded,
                      color: _selectedOption == correct
                          ? Colors.greenAccent
                          : Colors.orangeAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        explanation,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _next,
                icon: Icon(
                  _currentQ < _questions.length - 1
                      ? Icons.arrow_forward_rounded
                      : Icons.emoji_events_rounded,
                  size: 18,
                ),
                label: Text(
                  _currentQ < _questions.length - 1
                      ? 'Next Question →'
                      : 'See Results ✨',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.glowColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResult() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RepaintBoundary(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      _score >= _questions.length * 0.7
                          ? tokens.glowColor
                          : Colors.orangeAccent,
                      tokens.tertiary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.35),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _score >= _questions.length * 0.7 ? '💖' : '💪',
                    style: const TextStyle(fontSize: 44),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _resultTitle,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            GlassCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _resultStat(
                    'Score',
                    '$_score/${_questions.length}',
                    tokens.glowColor,
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: Colors.white.withValues(alpha: 0.08),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  _resultStat('Hearts', '$_score 💕', Colors.greenAccent),
                  Container(
                    width: 1,
                    height: 36,
                    color: Colors.white.withValues(alpha: 0.08),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  _resultStat('Level', '$_level', Colors.amberAccent),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You got $_score hearts from Zero Two~ She’s watching how well you know her.',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.56),
                fontSize: 12.5,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white.withValues(alpha: 0.8),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Back',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _reset,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.glowColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      'Try Again',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
