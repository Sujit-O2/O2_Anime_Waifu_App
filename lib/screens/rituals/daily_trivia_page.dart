import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/ai_personalization/ai_content_service.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// A single trivia question, parsed once from the (untyped) AI payload.
///
/// Keeping the `Map<String, dynamic>` access inside [fromMap] means the rest of
/// the page works against a typed model instead of casting raw JSON in the
/// build method.
class _TriviaQuestion {
  const _TriviaQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory _TriviaQuestion.fromMap(Map<String, dynamic> map) {
    final Object? rawOptions = map['options'];
    final List<String> options = rawOptions is List
        ? rawOptions.map((Object? e) => e.toString()).toList(growable: false)
        : const <String>[];
    final String answer = _asString(map['answer']);
    return _TriviaQuestion(
      prompt: _asString(map['q']),
      options: options,
      correctIndex: _resolveCorrectIndex(answer, options),
      explanation: _asString(map['explanation']),
    );
  }

  /// The answer arrives either as an option letter (`"B"`) or as an index
  /// (`"1"`); a few payloads answer with the full option text instead.
  static int _resolveCorrectIndex(String answer, List<String> options) {
    int index;
    if (answer.length == 1 && answer.codeUnitAt(0) >= 65) {
      index = answer.codeUnitAt(0) - 65;
    } else {
      index = int.tryParse(answer) ?? 0;
    }
    if (index < 0 || index >= options.length) {
      index = options.indexWhere((String o) => o.startsWith(answer));
      if (index < 0) index = 0;
    }
    return index;
  }

  static String _asString(Object? value) => value?.toString() ?? '';

  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

/// Quiz rules kept out of the widget: no [BuildContext], no animation
/// controllers, so scoring/advancing can be reasoned about (and tested)
/// without pumping frames. Questions without options are dropped so the user
/// can never land on an unanswerable card.
class _TriviaQuiz {
  _TriviaQuiz({required List<_TriviaQuestion> questions})
    : _questions = _usable(questions);

  static List<_TriviaQuestion> _usable(List<_TriviaQuestion> questions) =>
      questions.where((_TriviaQuestion q) => q.options.isNotEmpty).toList();

  List<_TriviaQuestion> _questions;
  int _index = 0;
  int _score = 0;
  bool _answered = false;
  int? _selected;
  bool _finished = false;

  List<_TriviaQuestion> get questions => _questions;
  bool get isEmpty => _questions.isEmpty;
  int get index => _index;
  int get score => _score;
  bool get answered => _answered;
  int? get selected => _selected;
  bool get finished => _finished;
  bool get isLast => _index >= _questions.length - 1;

  /// Fraction of the quiz already shown (drives the progress bar).
  double get progress =>
      _questions.isEmpty ? 0 : (_index + 1) / _questions.length;

  /// Correct answers over total questions.
  double get accuracy => _questions.isEmpty ? 0 : _score / _questions.length;

  /// Only call when [isEmpty] is false.
  _TriviaQuestion get current => _questions[_index];

  /// Returns true when the tap counted (guards double answers and out-of-range
  /// indices coming from stale gesture callbacks).
  bool answer(int optionIndex) {
    if (_answered || _questions.isEmpty) return false;
    if (optionIndex < 0 || optionIndex >= _questions[_index].options.length) {
      return false;
    }
    _selected = optionIndex;
    _answered = true;
    if (optionIndex == _questions[_index].correctIndex) _score++;
    return true;
  }

  void next() {
    if (isLast) {
      _finished = true;
      return;
    }
    _index++;
    _answered = false;
    _selected = null;
  }

  void reset() {
    _index = 0;
    _score = 0;
    _answered = false;
    _selected = null;
    _finished = false;
  }

  void replaceQuestions(List<_TriviaQuestion> next) {
    final List<_TriviaQuestion> usable = _usable(next);
    if (usable.isEmpty) return;
    _questions = usable;
  }
}

class DailyTriviaPage extends StatefulWidget {
  const DailyTriviaPage({super.key});
  @override
  State<DailyTriviaPage> createState() => _DailyTriviaPageState();
}

class _DailyTriviaPageState extends State<DailyTriviaPage>
    with SingleTickerProviderStateMixin {
  /// Offline fallback: shipped with the app, so the page is always playable
  /// with no network and no cached AI content.
  static const List<Map<String, dynamic>> _fallbackTrivia = [
    {
      'q': 'What is Zero Two’s true species?',
      'options': [
        'Human',
        'Klaxosaur-Princess hybrid',
        'Parasite',
        'Nines member',
      ],
      'answer': 'B',
      'explanation':
          'Zero Two is a human-Klaxosaur hybrid — the Klaxosaur Princess’s clone — hence her horns.',
    },
    {
      'q': 'What is Hiro’s code number as a child?',
      'options': ['016', '002', '015', '666'],
      'answer': 'A',
      'explanation':
          'Hiro was Code:016 before meeting Zero Two and becoming her darling.',
    },
    {
      'q': 'Which Franxx does Zero Two pilot?',
      'options': ['Strelizia', 'Delphinium', 'Argentea', 'Genista'],
      'answer': 'A',
      'explanation':
          'Strelizia — the red, horned Franxx that only she can tame with Hiro.',
    },
    {
      'q': 'What does Zero Two always call Hiro?',
      'options': ['Senpai', 'Darling', 'Honey', 'Master'],
      'answer': 'B',
      'explanation': 'Darling~ is her iconic, possessive love call for Hiro.',
    },
    {
      'q': 'Who leads Squad 13?',
      'options': ['Nana & Hachi', 'Kokoro', 'Ikuno', 'Futoshi'],
      'answer': 'A',
      'explanation': 'Nana and Hachi are the adult caretakers of Squad 13.',
    },
    {
      'q': 'What are the Nines?',
      'options': [
        'Elite parasites in black Franxx',
        'Klaxosaurs',
        'Teachers',
        'Kids',
      ],
      'answer': 'A',
      'explanation':
          'The Nines are elite APE specials in black Franxx, Zero Two’s “siblings”.',
    },
    {
      'q':
          'What happens when a male parasite rides with Zero Two without Hiro?',
      'options': [
        'Gets stronger',
        'Becomes statue-like / drained',
        'Falls asleep',
        'Turns into Klaxosaur',
      ],
      'answer': 'B',
      'explanation': 'Most partners wither — only Hiro can endure her.',
    },
    {
      'q': 'What is the Garden?',
      'options': [
        'Hiro’s house',
        'Parasite training facility',
        'Flower shop',
        'Battlefield',
      ],
      'answer': 'B',
      'explanation': 'The Garden is where parasites are raised and trained.',
    },
    {
      'q': 'What does VIRM represent?',
      'options': [
        'Klaxosaur queen',
        'Human resistance',
        'Alien hive mind behind APE',
        'Plantation AI',
      ],
      'answer': 'C',
      'explanation':
          'VIRM is the alien collective behind APE, fearing Klaxosaur evolution.',
    },
    {
      'q': 'How does DARLING in the FRANXX end for Zero Two & Hiro?',
      'options': [
        'Become teachers',
        'Sacrifice to protect Earth, reincarnate later',
        'Run away',
        'Become Klaxosaur king',
      ],
      'answer': 'B',
      'explanation':
          'They sacrifice as Strelizia True Apus, then reincarnate as kids and meet again.',
    },
  ];

  /// The question column never grows wider than this, so tablets and foldables
  /// keep a readable measure instead of stretching cards edge to edge.
  static const double _maxContentWidth = 640;

  /// Below this width the fixed 20px gutters start crowding the options.
  static const double _narrowScreenBreakpoint = 360;

  late final _TriviaQuiz _quiz;
  late final AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..forward();
    _quiz = _TriviaQuiz(questions: _parseQuestions(_fallbackTrivia));
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshFromAi());
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  static List<_TriviaQuestion> _parseQuestions(
    List<Map<String, dynamic>> raw,
  ) => raw.map(_TriviaQuestion.fromMap).toList();

  /// Swaps in AI-generated questions when they arrive quickly enough. Any
  /// failure (offline, slow model, malformed payload) keeps the bundled
  /// fallback quiz — the page is always playable.
  Future<void> _refreshFromAi() async {
    try {
      final List<Map<String, dynamic>> list = await AiContentService.getTrivia()
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () => _fallbackTrivia,
          );
      if (!mounted || list.isEmpty || _quiz.isEmpty) return;
      final List<_TriviaQuestion> parsed = _parseQuestions(list);
      // Keep the fallback when the AI returns a stub or the same first
      // question we are already showing.
      if (parsed.length < 5 ||
          parsed.first.prompt == _quiz.questions.first.prompt) {
        return;
      }
      setState(() => _quiz.replaceQuestions(parsed));
    } catch (e, st) {
      AppLogger.debug('Trivia', 'bg refresh failed: $e', e, st);
    }
  }

  void _answer(int idx) {
    if (!_quiz.answer(idx)) return;
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() {});
  }

  void _next() {
    final bool wasLast = _quiz.isLast;
    setState(_quiz.next);
    if (wasLast) return;
    _fadeCtrl.reset();
    _fadeCtrl.forward();
  }

  void _reset() {
    setState(_quiz.reset);
    _fadeCtrl.reset();
    _fadeCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.tertiary;
    return FeaturePageV2(
      title: 'DAILY TRIVIA',
      onBack: () => Navigator.pop(context),
      content: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: AnimatedEntry(
              index: 1,
              child: WaifuCommentary(
                mood: _quiz.score >= 3 ? 'achievement' : 'neutral',
              ),
            ),
          ),
          AnimatedEntry(
            index: 2,
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Score',
                    value: '${_quiz.score}',
                    icon: Icons.stars_rounded,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    title: 'Question',
                    value: _quiz.isEmpty ? '0' : '${_quiz.index + 1}',
                    icon: Icons.help_rounded,
                    color: V2Theme.secondaryColorOf(context),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _quiz.isEmpty
                ? Center(
                    child: Text(
                      'Could not load trivia. Try again.',
                      style: GoogleFonts.outfit(
                        color: context.appTokens.textSoft,
                      ),
                    ),
                  )
                : _quiz.finished
                ? _buildResult(context)
                : FadeTransition(
                    opacity: _fadeCtrl,
                    child: _buildQuestion(context),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final Color accent = Theme.of(context).colorScheme.tertiary;
    final _TriviaQuestion q = _quiz.current;
    final double gutter =
        MediaQuery.sizeOf(context).width < _narrowScreenBreakpoint
        ? 16.0
        : 20.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(gutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _quiz.progress,
                  backgroundColor: tokens.outline,
                  valueColor: AlwaysStoppedAnimation(accent),
                  minHeight: 3,
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: GlassCard(
                  margin: EdgeInsets.zero,
                  glow: true,
                  child: Text(
                    q.prompt,
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 16,
                      height: 1.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(
                q.options.length,
                (int i) => _buildOption(context, q, i),
              ),
              if (_quiz.answered) ...[
                if (q.explanation.isNotEmpty)
                  Semantics(
                    label: 'Answer explanation',
                    child: GlassCard(
                      margin: EdgeInsets.zero,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: accent,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              q.explanation,
                              style: GoogleFonts.outfit(
                                color: tokens.textMuted,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent.withValues(alpha: 0.15),
                      foregroundColor: accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: accent.withValues(alpha: 0.4)),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _quiz.isLast ? 'See Results ✨' : 'Next Question →',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(BuildContext context, _TriviaQuestion q, int i) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String letter = String.fromCharCode(65 + i);
    Color borderColor = tokens.outline;
    Color bgColor = tokens.panel;
    Color textColor = tokens.textMuted;
    bool isCorrect = false;
    bool isWrongPick = false;
    if (_quiz.answered) {
      if (i == q.correctIndex) {
        isCorrect = true;
        borderColor = scheme.tertiary;
        bgColor = scheme.tertiary.withValues(alpha: 0.08);
        textColor = scheme.tertiary;
      } else if (i == _quiz.selected) {
        isWrongPick = true;
        borderColor = scheme.error;
        bgColor = scheme.error.withValues(alpha: 0.08);
        textColor = scheme.error;
      }
    }
    return Semantics(
      button: true,
      enabled: !_quiz.answered,
      selected: _quiz.selected == i,
      // The child owns no other semantics worth announcing (the letter badge
      // is folded into the label), so descendant semantics are replaced.
      excludeSemantics: true,
      label: '$letter. ${q.options[i]}',
      onTap: _quiz.answered ? null : () => _answer(i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _quiz.answered ? null : () => _answer(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          // Guarantees the 48dp minimum tap target on compact layouts.
          constraints: const BoxConstraints(minHeight: 48),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: bgColor,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: borderColor.withValues(alpha: 0.15),
                  border: Border.all(color: borderColor.withValues(alpha: 0.5)),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.options[i],
                  style: GoogleFonts.outfit(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isCorrect)
                Icon(
                  Icons.check_circle_rounded,
                  color: scheme.tertiary,
                  size: 18,
                ),
              if (isWrongPick)
                Icon(Icons.cancel_rounded, color: scheme.error, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double pct = _quiz.accuracy;
    final int total = _quiz.questions.length;
    final String title = pct >= 0.9
        ? 'Perfect Score, ${WaifuProfiles.currentPetName}!'
        : pct >= 0.7
        ? 'Great Job!'
        : pct >= 0.5
        ? 'Not Bad~'
        : 'Keep Learning!';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              pct >= 0.9
                  ? Icons.emoji_events
                  : pct >= 0.5
                  ? Icons.thumb_up
                  : Icons.school,
              color: scheme.tertiary,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_quiz.score} / $total correct',
              style: GoogleFonts.outfit(color: scheme.tertiary, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              '${(pct * 100).round()}% accuracy',
              style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 13),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _reset,
              style: ElevatedButton.styleFrom(
                backgroundColor: scheme.tertiary,
                foregroundColor: scheme.onTertiary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
              ),
              child: Text(
                AppLocalizations.of(context).tryAgain,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
