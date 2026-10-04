import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/screens/games/game_common.dart';

class TapReactionPage extends StatefulWidget {
  const TapReactionPage({super.key});
  @override
  State<TapReactionPage> createState() => _TapReactionState();
}

class _TapReactionState extends State<TapReactionPage> {
  int _level = 1;
  int _lives = 3;
  int _score = 0;
  int _bestScore = 0;
  int _totalPlayed = 0;
  int _round = 0;
  static const int _roundsPerLevel = 5;

  int get _windowMs => max(300, 1200 - (_level - 1) * 80);

  bool _waiting = true;
  bool _targetVisible = false;
  bool _tooEarly = false;
  bool _missed = false;
  bool _gameOver = false;
  DateTime? _shownAt;
  int? _lastReactionMs;
  Timer? _waitTimer;
  Timer? _hideTimer;
  late final String _bgAsset;

  @override
  void initState() {
    super.initState();
    _bgAsset = randomO2GameBackground();
    _loadDB();
    GameSoundsService.instance.playBackgroundMusic(
      'sounds/game_reaction_bgm.ogg',
    );
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('tap_reaction');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
      _totalPlayed = (rec['totalPlayed'] as int?) ?? 0;
    });
  }

  Future<void> _saveDB() async {
    _totalPlayed++;
    if (_score > _bestScore) _bestScore = _score;
    await GameProgressDB.instance.save(
      'tap_reaction',
      level: _level,
      bestScore: _bestScore,
      totalPlayed: _totalPlayed,
    );
  }

  void _startRound() {
    _waitTimer?.cancel();
    _hideTimer?.cancel();
    setState(() {
      _waiting = true;
      _targetVisible = false;
      _tooEarly = false;
      _missed = false;
      _lastReactionMs = null;
    });
    final delay = 1000 + Random().nextInt(2000);
    _waitTimer = Timer(Duration(milliseconds: delay), () {
      if (!mounted) return;
      setState(() {
        _targetVisible = true;
        _waiting = false;
        _shownAt = DateTime.now();
      });
      _hideTimer = Timer(Duration(milliseconds: _windowMs), () {
        if (!mounted || !_targetVisible) return;
        setState(() {
          _targetVisible = false;
          _missed = true;
          _lives--;
        });
        if (_lives <= 0) {
          _saveDB();
          setState(() => _gameOver = true);
        }
      });
    });
  }

  void _onTap() {
    if (_gameOver) return;
    if (_waiting) {
      _waitTimer?.cancel();
      setState(() {
        _tooEarly = true;
        _lives--;
      });
      if (_lives <= 0) {
        _saveDB();
        setState(() => _gameOver = true);
        return;
      }
      Future.delayed(const Duration(milliseconds: 800), _startRound);
      return;
    }
    if (!_targetVisible) return;
    _hideTimer?.cancel();
    final ms = DateTime.now().difference(_shownAt!).inMilliseconds;
    final pts = max(10, 200 - ms ~/ 5 + _level * 5);
    _score += pts;
    _lastReactionMs = ms;
    _round++;
    setState(() {
      _targetVisible = false;
    });
    if (_round >= _roundsPerLevel) {
      _level++;
      _round = 0;
      _saveDB();
      Future.delayed(const Duration(milliseconds: 600), _startRound);
    } else {
      Future.delayed(const Duration(milliseconds: 400), _startRound);
    }
  }

  void _restart() {
    _waitTimer?.cancel();
    _hideTimer?.cancel();
    setState(() {
      _level = 1;
      _lives = 3;
      _score = 0;
      _round = 0;
      _gameOver = false;
      _targetVisible = false;
      _waiting = true;
      _tooEarly = false;
      _missed = false;
      _lastReactionMs = null;
    });
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    _hideTimer?.cancel();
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
          'Tap Reaction — $_score pts',
          style: GoogleFonts.outfit(
            color: Colors.orangeAccent,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Stack(
        children: [
          GameBackdrop(
            asset: _bgAsset,
            glowColor: Colors.orangeAccent,
            surfaceTint: const Color(0xFF120A00),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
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
                        color: Colors.orangeAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'LVL $_level  •  ${_windowMs}ms',
                        style: GoogleFonts.outfit(
                          color: Colors.orangeAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '🏆 $_bestScore',
                      style: GoogleFonts.outfit(
                        color: Colors.amberAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _gameOver
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Game Over!',
                              style: GoogleFonts.outfit(
                                color: Colors.redAccent,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Score: $_score',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orangeAccent,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 36,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _restart,
                              child: Text(
                                'Play Again',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : GestureDetector(
                        onTap: _onTap,
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!_targetVisible &&
                                  _waiting &&
                                  !_tooEarly &&
                                  !_missed)
                                Text(
                                  'Get ready…',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (_tooEarly)
                                Text(
                                  'Too early! 😬',
                                  style: GoogleFonts.outfit(
                                    color: Colors.redAccent,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (_missed)
                                Text(
                                  'Too slow! 🐢',
                                  style: GoogleFonts.outfit(
                                    color: Colors.redAccent,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (_lastReactionMs != null &&
                                  !_tooEarly &&
                                  !_missed)
                                Text(
                                  '${_lastReactionMs}ms ⚡',
                                  style: GoogleFonts.outfit(
                                    color: Colors.greenAccent,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              const SizedBox(height: 40),
                              AnimatedScale(
                                scale: _targetVisible ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 150),
                                child: GestureDetector(
                                  onTap: _onTap,
                                  child: Container(
                                    width: 140,
                                    height: 140,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const RadialGradient(
                                        colors: [
                                          Colors.orangeAccent,
                                          Colors.deepOrange,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.orangeAccent.withValues(
                                            alpha: 0.6,
                                          ),
                                          blurRadius: 40,
                                          spreadRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'TAP!',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 40),
                              if (!_targetVisible &&
                                  _waiting &&
                                  !_tooEarly &&
                                  !_missed)
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orangeAccent,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 36,
                                      vertical: 14,
                                    ),
                                  ),
                                  onPressed: _startRound,
                                  child: Text(
                                    'Start Round',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              Text(
                                'Round ${_round + 1} / $_roundsPerLevel',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.54),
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
        ],
      ),
    );
  }
}
