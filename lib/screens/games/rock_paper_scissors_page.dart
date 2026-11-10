import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';

class RockPaperScissorsPage extends StatefulWidget {
  const RockPaperScissorsPage({super.key});

  @override
  State<RockPaperScissorsPage> createState() => _RockPaperScissorsPageState();
}

class _RockPaperScissorsPageState extends State<RockPaperScissorsPage>
    with TickerProviderStateMixin {
  static const List<String> _emojis = <String>['✊', '✋', '✌️'];
  static const Map<String, List<String>> _comments = <String, List<String>>{
    'win': <String>[
      'Lucky shot. You win this round.',
      'Nice play. You got me.',
      'Clean win. Respect.',
    ],
    'lose': <String>[
      'Too easy. Try again.',
      'I saw that coming.',
      'Nice try. My win.',
    ],
    'draw': <String>[
      'A tie. We think alike.',
      'Same move. Again?',
      'Matched. No winner.',
    ],
  };

  int _playerWins = 0;
  int _zeroWins = 0;
  int _draws = 0;
  int _level = 1;
  // Lives removed - each round is independent
  int _bestScore = 0;

  int? _playerChoice;
  int? _zeroChoice;
  String? _result;
  String? _comment;
  bool _revealing = false;

  late final AnimationController _bounceCtrl;
  late final Animation<double> _bounceAnim;
  late final AnimationController _pulseCtrl;

  String get _commentaryMood {
    if (_playerWins > _zeroWins) {
      return 'achievement';
    }
    if (_playerWins + _zeroWins + _draws > 0) {
      return 'motivated';
    }
    return 'neutral';
  }

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _bounceAnim = CurvedAnimation(
      parent: _bounceCtrl,
      curve: Curves.elasticOut,
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);

    _loadStats();
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final prefs = PrefsCache.instance;
    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _playerWins = prefs.getInt('rps_player_wins') ?? 0;
      _zeroWins = prefs.getInt('rps_zerotwo_wins') ?? 0;
      _draws = prefs.getInt('rps_draws') ?? 0;
    });
    final rec = await GameProgressDB.instance.load('rps');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
    });
  }

  Future<void> _saveStats() async {
    final prefs = PrefsCache.instance;
    await prefs.setInt('rps_player_wins', _playerWins);
    await prefs.setInt('rps_zerotwo_wins', _zeroWins);
    await prefs.setInt('rps_draws', _draws);
  }

  Future<void> _play(int choice) async {
    if (_revealing) {
      return;
    }
    setState(() {
      _playerChoice = choice;
      _zeroChoice = null;
      _result = null;
      _comment = null;
      _revealing = true;
    });

    _bounceCtrl.reset();

    // Dramatic pause for suspense
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final int zChoice = Random().nextInt(3);

    if (!mounted) return;
    setState(() {
      _zeroChoice = zChoice;
    });

    // Slight pause to process what 02 picked before displaying outcome
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final int diff = (choice - zChoice + 3) % 3;
    final String outcome = diff == 0
        ? 'draw'
        : diff == 1
        ? 'win'
        : 'lose';

    if (outcome == 'win') {
      _playerWins++;
    } else if (outcome == 'lose') {
      _zeroWins++;
    } else {
      _draws++;
    }
    await _saveStats();
    if (outcome == 'win') {
      _level++;
      final pts = _level * 10;
      if (pts > _bestScore) _bestScore = pts;
    } else if (outcome == 'lose') {
      // No lives system - just track score
    }
    unawaited(
      GameProgressDB.instance.save(
        'rps',
        level: _level,
        bestScore: _bestScore,
        totalPlayed: _playerWins + _zeroWins + _draws,
      ),
    );

    final List<String> choices = _comments[outcome] ?? _comments.values.first;
    final String comment = choices.isNotEmpty
        ? choices[Random().nextInt(choices.length)]
        : '';

    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _result = outcome;
      _comment = comment;
      _revealing = false;
    });
    _bounceCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final primary = V2Theme.primaryColorOf(context);
    return FeaturePageV2(
      title: 'ROCK PAPER SCISSORS',
      onBack: () => Navigator.pop(context),
      content: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          AnimatedEntry(
            index: 1,
            child: GlassCard(
              margin: EdgeInsets.zero,
              glow: true,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).matchStatus,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          switch (_result) {
                            final res? => _resultText(res, primary),
                            _ => 'Choose your move',
                          },
                          style: GoogleFonts.outfit(
                            color: _result == 'win'
                                ? Colors.greenAccent
                                : _result == 'lose'
                                ? primary
                                : Colors.amberAccent,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppLocalizations.of(context).selectElementChallenge(
                            WaifuProfiles.current.name,
                          ),
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.60),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ProgressRing(
                    progress:
                        (_playerWins + _zeroWins + _draws) /
                        12, // arbitrary display scaling
                    foreground: primary,
                    child: Icon(
                      Icons.sports_esports_rounded,
                      color: primary,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedEntry(
            index: 2,
            child: WaifuCommentary(mood: _commentaryMood),
          ),
          const SizedBox(height: 12),
          AnimatedEntry(index: 3, child: _buildArena(primary)),
          const SizedBox(height: 12),
          AnimatedEntry(
            index: 4,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'You',
                        value: '$_playerWins',
                        icon: Icons.person_rounded,
                        color: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        title: WaifuProfiles.current.name,
                        value: '$_zeroWins',
                        icon: Icons.favorite_rounded,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Draws',
                        value: '$_draws',
                        icon: Icons.remove_rounded,
                        color: Colors.amberAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        title: 'Round',
                        value: '${_playerWins + _zeroWins + _draws + 1}',
                        icon: Icons.timer_rounded,
                        color: V2Theme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_result != null)
            ScaleTransition(
              scale: _bounceAnim,
              child: GlassCard(
                margin: EdgeInsets.zero,
                child: Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _comment ?? '',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          AnimatedEntry(
            index: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List<Widget>.generate(
                3,
                (int i) => GestureDetector(
                  onTap: () => _play(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _playerChoice == i
                          ? primary.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.06),
                      border: Border.all(
                        color: _playerChoice == i
                            ? primary
                            : Colors.white.withValues(alpha: 0.24),
                      ),
                      boxShadow: _playerChoice == i
                          ? [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.3),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        _emojis[i],
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArena(Color primary) {
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppLocalizations.of(context).arenaTitle,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Player Choice
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppLocalizations.of(context).youStr,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_playerChoice case final playerChoice?)
                    ScaleTransition(
                      scale: !_revealing
                          ? _bounceAnim
                          : const AlwaysStoppedAnimation(1.0),
                      child: Text(
                        _emojis[playerChoice],
                        style: const TextStyle(fontSize: 48),
                      ),
                    )
                  else
                    Icon(
                      Icons.help_outline,
                      color: Colors.white.withValues(alpha: 0.24),
                      size: 48,
                    ),
                ],
              ),
              Text(
                AppLocalizations.of(context).vsStr,
                style: GoogleFonts.outfit(
                  color: primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                ),
              ),

              // 02 Choice
              Column(
                children: [
                  Text(
                    WaifuProfiles.current.name,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_zeroChoice case final zeroChoice?)
                    ScaleTransition(
                      scale: _bounceAnim,
                      child: Text(
                        _emojis[zeroChoice],
                        style: const TextStyle(fontSize: 48),
                      ),
                    )
                  else if (_revealing)
                    FadeTransition(
                      opacity: _pulseCtrl,
                      child: Icon(Icons.sync_rounded, color: primary, size: 48),
                    )
                  else
                    Icon(
                      Icons.help_outline,
                      color: Colors.white.withValues(alpha: 0.24),
                      size: 48,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _resultText(String result, Color primary) {
    switch (result) {
      case 'win':
        return 'You win';
      case 'lose':
        return '${WaifuProfiles.current.name} wins';
      default:
        return 'Draw';
    }
  }
}
