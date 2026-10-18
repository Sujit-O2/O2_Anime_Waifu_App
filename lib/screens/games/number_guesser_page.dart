import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/screens/games/game_common.dart';

class NumberGuesserPage extends StatefulWidget {
  const NumberGuesserPage({super.key});
  @override
  State<NumberGuesserPage> createState() => _NumberGuesserState();
}

class _NumberGuesserState extends State<NumberGuesserPage> {
  int _level = 1;
  int _lives = 3;
  int _score = 0;
  int _bestScore = 0;
  int _totalPlayed = 0;
  late int _secret;
  late int _maxNum;
  int _guessesLeft = 0;
  final _ctrl = TextEditingController();
  String _hint = '';
  bool _won = false;
  bool _gameOver = false;
  late final String _bgAsset;

  int get _maxGuesses => max(3, 8 - _level ~/ 2);

  @override
  void initState() {
    super.initState();
    _bgAsset = randomO2GameBackground();
    _loadDB();
    GameSoundsService.instance.playBackgroundMusic('sounds/game_brain_bgm.ogg');
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('number_guesser');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
      _totalPlayed = (rec['totalPlayed'] as int?) ?? 0;
    });
    _newRound();
  }

  void _newRound() {
    _maxNum = 50 + _level * 50;
    _secret = Random().nextInt(_maxNum) + 1;
    _guessesLeft = _maxGuesses;
    _hint = 'Guess a number between 1 and $_maxNum';
    _won = false;
    _gameOver = false;
    _ctrl.clear();
  }

  Future<void> _saveDB() async {
    _totalPlayed++;
    if (_score > _bestScore) _bestScore = _score;
    await GameProgressDB.instance.save(
      'number_guesser',
      level: _level,
      bestScore: _bestScore,
      totalPlayed: _totalPlayed,
    );
  }

  void _guess() {
    final n = int.tryParse(_ctrl.text.trim());
    if (n == null || n < 1 || n > _maxNum) {
      setState(() => _hint = 'Enter a number between 1 and $_maxNum!');
      return;
    }
    _ctrl.clear();
    _guessesLeft--;
    if (n == _secret) {
      final pts = (_guessesLeft + 1) * 10 + _level * 5;
      _score += pts;
      _level++;
      _won = true;
      _saveDB();
      setState(() => _hint = '🎉 Correct! +$pts pts');
    } else if (_guessesLeft <= 0) {
      _lives--;
      _gameOver = _lives <= 0;
      _saveDB();
      setState(
        () => _hint =
            '💔 It was $_secret. ${_gameOver ? "Game Over!" : "$_lives lives left."}',
      );
    } else {
      final diff = (n - _secret).abs();
      final temp = diff < 5
          ? '🔥 Burning hot!'
          : diff < 15
          ? '♨️ Warm'
          : diff < 30
          ? '❄️ Cold'
          : '🧊 Freezing!';
      setState(
        () => _hint = n < _secret
            ? '⬆️ Higher! $temp ($_guessesLeft guesses left)'
            : '⬇️ Lower! $temp ($_guessesLeft guesses left)',
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    GameSoundsService.instance.stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Number Guess — $_score pts',
          style: GoogleFonts.outfit(
            color: Colors.purpleAccent,
            fontWeight: FontWeight.w800,
          ) /* TODO(i18n) */,
        ),
      ),
      body: Stack(
        children: [
          GameBackdrop(
            asset: _bgAsset,
            glowColor: Colors.purpleAccent,
            surfaceTint: const Color(0xFF0D0818),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 3; i++)
                      Text(
                        i < _lives ? '❤️' : '🖤',
                        style: const TextStyle(fontSize: 18),
                      ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.purpleAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'LVL $_level  •  1–$_maxNum',
                        style: GoogleFonts.outfit(
                          color: Colors.purpleAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ) /* TODO(i18n) */,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '🏆 $_bestScore',
                      style: GoogleFonts.outfit(
                        color: Colors.amberAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ) /* TODO(i18n) */,
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.purpleAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '🎯 Guesses left: $_guessesLeft / $_maxGuesses',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(
                            alpha: 0.7,
                          ) /* TODO(i18n) */,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _hint,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                if (!_won && !_gameOver) ...[
                  TextField(
                    controller: _ctrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Your guess…',
                      hintStyle: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: Colors.purpleAccent,
                          width: 2,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _guess(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purpleAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _guess,
                      child: Text(
                        'GUESS',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1,
                        ) /* TODO(i18n) */,
                      ),
                    ),
                  ),
                ],
                if (_won || _gameOver) ...[
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purpleAccent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 36,
                        vertical: 14,
                      ),
                    ),
                    onPressed: () {
                      if (_gameOver)
                        setState(() {
                          _lives = 3;
                          _score = 0;
                          _level = 1;
                          _newRound();
                        });
                      else
                        setState(() => _newRound());
                    },
                    child: Text(
                      _gameOver ? 'New Game' : 'Next Level',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
