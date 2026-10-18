import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';

class WordPuzzlePage extends StatefulWidget {
  const WordPuzzlePage({super.key});
  @override
  State<WordPuzzlePage> createState() => _WordPuzzlePageState();
}

class _WordItem {
  final String word, hint;
  const _WordItem(this.word, this.hint);
}

class _WordPuzzlePageState extends State<WordPuzzlePage>
    with SingleTickerProviderStateMixin {
  static const _wordList = [
    _WordItem('DARLING', 'What Zero Two always calls you'),
    _WordItem('STRELIZIA', 'Zero Two\'s FranXX name'),
    _WordItem('HIRO', 'Zero Two\'s pilot partner'),
    _WordItem('PLANTATION', 'Where the Parasites live'),
    _WordItem('KLAXOSAUR', 'The enemies they fight'),
    _WordItem('AFFECTION', 'Your connection score in this app'),
    _WordItem('PARASITE', 'What the children pilots are called'),
    _WordItem('FRANXX', 'The mechs they pilot'),
    _WordItem('ICHIGO', 'Squad 13 leader, Code 015'),
    _WordItem('GORO', 'Ichigo\'s loyal partner'),
    _WordItem('MITSURU', 'The cold one, Code 326 (later 326)'),
    _WordItem('KOKORO', 'The gentle one who loves flowers'),
    _WordItem('FUTOSHI', 'Kokoro\'s devoted partner'),
    _WordItem('NANA', 'The adults\' handler'),
    _WordItem('PAPA', 'Leader of APE, mysterious figure'),
    _WordItem('WAIFU', 'What this app is about'),
  ];

  late _WordItem _current;
  List<String> _guessedLetters = [];
  int _wrongGuesses = 0;
  static const _maxWrong = 6;
  String _message = '';
  bool _won = false;
  bool _lost = false;
  int _streak = 0;
  int _level = 1;
  int _bestScore = 0;
  int _bestStreak = 0;
  int _wins = 0;

  final _keyboard = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');

  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _restoreStats();
    _newWord();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _restoreStats() async {
    final prefs = PrefsCache.instance;
    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _bestStreak = prefs.getInt('word_puzzle_best_streak_v2') ?? 0;
      _wins = prefs.getInt('word_puzzle_wins_v2') ?? 0;
    });
    final rec = await GameProgressDB.instance.load('word_puzzle');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
    });
    await _saveStats();
  }

  Future<void> _saveStats() async {
    final prefs = PrefsCache.instance;
    await prefs.setInt('word_puzzle_best_streak_v2', _bestStreak);
    await prefs.setInt('word_puzzle_wins_v2', _wins);
  }

  String get _commentaryMood {
    if (_won || _streak >= 3) {
      return 'achievement';
    }
    if (_streak > 0) {
      return 'motivated';
    }
    return 'neutral';
  }

  void _newWord() {
    final rng = Random();
    _current = _wordList[rng.nextInt(_wordList.length)];
    setState(() {
      _guessedLetters = [];
      _wrongGuesses = 0;
      _message = '';
      _won = false;
      _lost = false;
    });
  }

  void _guess(String letter) {
    if (_guessedLetters.contains(letter) || _won || _lost) return;
    HapticFeedback.lightImpact();
    setState(() {
      _guessedLetters.add(letter);
      if (!_current.word.contains(letter)) {
        _wrongGuesses++;
        if (_wrongGuesses >= _maxWrong) {
          _lost = true;
          _streak = 0;
          unawaited(
            GameProgressDB.instance.save(
              'word_puzzle',
              level: _level,
              bestScore: _bestScore,
              totalPlayed: _wins,
            ),
          );
          _message = 'Oh no, Darling... The word was "${_current.word}" 😢';
        }
      } else {
        final allGuessed = _current.word
            .split('')
            .every((c) => _guessedLetters.contains(c));
        if (allGuessed) {
          _won = true;
          _streak++;
          _wins++;
          _level++;
          if (_wins > _bestScore) _bestScore = _wins;
          unawaited(
            GameProgressDB.instance.save(
              'word_puzzle',
              level: _level,
              bestScore: _bestScore,
              totalPlayed: _wins,
            ),
          );
          if (_streak > _bestStreak) {
            _bestStreak = _streak;
          }
          AffectionService.instance.addPoints(5 + _streak);
          _message = 'You got it, Darling! 🎉 +${5 + _streak} XP!';
          HapticFeedback.heavyImpact();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final word = _current.word
        .split('')
        .map((c) => _guessedLetters.contains(c) ? c : '_')
        .join(' ');
    final attemptsLeft = _maxWrong - _wrongGuesses;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'WORD PUZZLE',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '🔥 $_streak streak',
                style: GoogleFonts.outfit(
                  color: Colors.orangeAccent,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)),
        child: FadeTransition(
          opacity: _ctrl,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hint
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    '💡 Hint: ${_current.hint}',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _statCard('Wins', '$_wins', Colors.greenAccent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statCard(
                        'Best',
                        '$_bestStreak',
                        Colors.orangeAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statCard(
                        'Tries',
                        '$attemptsLeft',
                        Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                WaifuCommentary(mood: _commentaryMood),
                const SizedBox(height: 16),

                // Hangman visual
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white.withValues(alpha: 0.03),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _lost
                              ? '💀'
                              : _won
                              ? '🎉'
                              : '❤️' * attemptsLeft,
                          style: TextStyle(fontSize: _won || _lost ? 36 : 18),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$attemptsLeft / $_maxWrong tries',
                          style: GoogleFonts.outfit(
                            color: attemptsLeft <= 2
                                ? Colors.redAccent
                                : Colors.white.withValues(alpha: 0.38),
                            fontSize: 12,
                          ),
                        ),
                        if (_wrongGuesses > 0)
                          Text(
                            'Wrong: ${_guessedLetters.where((l) => !_current.word.contains(l)).join(", ")}',
                            style: GoogleFonts.outfit(
                              color: Colors.redAccent.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Word display
                Text(
                  word,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                  ),
                ),
                const SizedBox(height: 8),

                // Message
                if (_message.isNotEmpty)
                  Text(
                    _message,
                    style: GoogleFonts.outfit(
                      color: _won ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),

                const SizedBox(height: 16),

                // Next / Keyboard
                if (_won || _lost)
                  ElevatedButton(
                    onPressed: _newWord,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Next Word →',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 1.1,
                          ),
                      itemCount: _keyboard.length,
                      itemBuilder: (ctx, i) {
                        final l = _keyboard[i];
                        final guessed = _guessedLetters.contains(l);
                        final correct = guessed && _current.word.contains(l);
                        final wrong = guessed && !_current.word.contains(l);
                        return GestureDetector(
                          onTap: guessed ? null : () => _guess(l),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: correct
                                  ? Colors.greenAccent.withValues(alpha: 0.2)
                                  : wrong
                                  ? Colors.redAccent.withValues(alpha: 0.1)
                                  : Colors.white.withValues(alpha: 0.08),
                              border: Border.all(
                                color: correct
                                    ? Colors.greenAccent.withValues(alpha: 0.5)
                                    : wrong
                                    ? Colors.redAccent.withValues(alpha: 0.3)
                                    : Colors.white12,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                l,
                                style: GoogleFonts.outfit(
                                  color: guessed
                                      ? Colors.white.withValues(alpha: 0.24)
                                      : Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: color.withValues(alpha: 0.08),
      border: Border.all(color: color.withValues(alpha: 0.2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.38),
            fontSize: 10,
          ),
        ),
      ],
    ),
  );
}
