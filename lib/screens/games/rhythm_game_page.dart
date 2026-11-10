import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart' hide GlassCard;
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class RhythmGamePage extends StatefulWidget {
  const RhythmGamePage({super.key});
  @override
  State<RhythmGamePage> createState() => _RhythmGamePageState();
}

class _RhythmGamePageState extends State<RhythmGamePage>
    with TickerProviderStateMixin {
  late AnimationController _noteCtrl;
  late AnimationController _comboGlowCtrl;
  late Animation<double> _comboGlow;
  late AnimationController _hitPulseCtrl;
  late Animation<double> _hitPulse;
  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _lives = 5;
  bool _playing = false;
  bool _gameOver = false;
  Timer? _spawnTimer;
  final List<_Note> _notes = [];
  final _rng = Random();
  int _level = 1;

  static const _lanes = 4;
  static const _laneIcons = [
    Icons.favorite,
    Icons.bolt,
    Icons.star,
    Icons.diamond,
  ];

  List<Color> _laneColors(BuildContext context) => [
    V2Theme.primaryColorOf(context),
    AppPalette.cFF2196F3,
    AppPalette.cFF4CAF50,
    AppPalette.cFFFFEB3B,
  ];

  @override
  void initState() {
    super.initState();
    _noteCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _comboGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _comboGlow = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _comboGlowCtrl, curve: Curves.easeInOut));
    _hitPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _hitPulse = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _hitPulseCtrl, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _comboGlowCtrl.dispose();
    _hitPulseCtrl.dispose();
    _spawnTimer?.cancel();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _score = 0;
      _combo = 0;
      _maxCombo = 0;
      _lives = 5;
      _playing = true;
      _gameOver = false;
      _notes.clear();
      _level = 1;
    });
    _spawnTimer?.cancel();
    _spawnTimer = Timer.periodic(
      const Duration(milliseconds: 800),
      (_) => _spawnNote(),
    );
  }

  void _spawnNote() {
    if (!_playing || _gameOver) return;
    final lane = _rng.nextInt(_lanes);
    final speed = max(1.0, 2.5 - _level * 0.15);
    setState(() {
      _notes.add(_Note(lane: lane, progress: 0, speed: speed));
    });
  }

  void _hitNote(int lane) {
    if (!_playing || _gameOver) return;
    HapticFeedback.mediumImpact();

    final hitZone = _notes
        .where((n) => n.lane == lane && n.progress > 0.7 && n.progress < 0.95)
        .toList();
    if (hitZone.isNotEmpty) {
      hitZone.sort((a, b) => b.progress.compareTo(a.progress));
      final hit = hitZone.first;
      setState(() {
        _notes.remove(hit);
        _combo++;
        _maxCombo = max(_maxCombo, _combo);
        final multiplier = (_combo ~/ 5) + 1;
        _score += 10 * multiplier;
        _level = 1 + _score ~/ 100;
      });
    } else {
      setState(() {
        _combo = 0;
        _lives--;
        if (_lives <= 0) _endGame();
      });
    }
  }

  void _endGame() {
    _playing = false;
    _gameOver = true;
    _spawnTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel],
          ),
        ),
        child: SafeArea(
          child: Builder(
            builder: (context) {
              final laneColors = _laneColors(context);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildHUD(tokens, theme, laneColors),
                  Expanded(child: _buildLaneArea(tokens, theme, laneColors)),
                  _buildHitZone(tokens, theme, laneColors),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHUD(
    AppDesignTokens tokens,
    ThemeData theme,
    List<Color> laneColors,
  ) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _hudItem('Score', '$_score', theme.colorScheme.primary, tokens),
          _hudItem(
            'Combo',
            '$_combo',
            AppPalette.cFFFFEB3B,
            tokens,
            glow: _combo >= 5,
          ),
          _hudItem('Level', '$_level', AppPalette.cFF4CAF50, tokens),
          _hudItem('Lives', '❤️' * _lives, theme.colorScheme.error, tokens),
        ],
      ),
    );
  }

  Widget _hudItem(
    String label,
    String value,
    Color color,
    AppDesignTokens tokens, {
    bool glow = false,
  }) {
    return AnimatedBuilder(
      animation: _comboGlow,
      builder: (_, child) => Column(
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          glow
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.3 * _comboGlow.value),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Text(
                    value,
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : Text(
                  value,
                  style: GoogleFonts.outfit(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildLaneArea(
    AppDesignTokens tokens,
    ThemeData theme,
    List<Color> laneColors,
  ) {
    if (_gameOver) {
      return Center(
        child: GlassCard(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.music_off, size: 48, color: tokens.textMuted),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).gameOverTitle,
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).scoreMaxCombo(_score, _maxCombo),
                style: GoogleFonts.outfit(
                  color: tokens.textSoft,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              PremiumButton(
                text: 'Play Again',
                icon: Icons.replay,
                onPressed: _startGame,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final laneWidth = constraints.maxWidth / _lanes;
        return GestureDetector(
          onTap: () {
            if (!_playing) _startGame();
          },
          child: Stack(
            children: [
              // Lane dividers
              ...List.generate(_lanes - 1, (i) {
                return Positioned(
                  left: laneWidth * (i + 1),
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 1,
                    color: tokens.outline.withValues(alpha: 0.3),
                  ),
                );
              }),
              // Notes
              ..._notes.map((note) {
                final x = laneWidth * note.lane + laneWidth / 2 - 20;
                final y = note.progress * constraints.maxHeight;
                return Positioned(
                  left: x,
                  top: y,
                  child: AnimatedBuilder(
                    animation: _noteCtrl,
                    builder: (_, _) {
                      note.progress += note.speed * 0.02;
                      if (note.progress > 1.0) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() {
                              _notes.remove(note);
                              _combo = 0;
                              _lives--;
                              if (_lives <= 0) _endGame();
                            });
                          }
                        });
                      }
                      return Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: laneColors[note.lane].withValues(alpha: 0.8),
                          boxShadow: [
                            BoxShadow(
                              color: laneColors[note.lane].withValues(
                                alpha: 0.4,
                              ),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          _laneIcons[note.lane],
                          color: Colors.white,
                          size: 20,
                        ),
                      );
                    },
                  ),
                );
              }),
              // Lane labels
              ...List.generate(_lanes, (i) {
                return Positioned(
                  left: laneWidth * i,
                  bottom: 8,
                  child: SizedBox(
                    width: laneWidth,
                    child: Center(
                      child: Icon(
                        _laneIcons[i],
                        color: laneColors[i].withValues(alpha: 0.4),
                        size: 24,
                      ),
                    ),
                  ),
                );
              }),
              if (!_playing)
                Center(
                  child: GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.music_note,
                          size: 48,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppLocalizations.of(context).rhythmArena,
                          style: GoogleFonts.outfit(
                            color: tokens.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppLocalizations.of(context).tapLanesToHit,
                          style: GoogleFonts.outfit(
                            color: tokens.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        PremiumButton(
                          text: 'Start',
                          icon: Icons.play_arrow,
                          onPressed: _startGame,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHitZone(
    AppDesignTokens tokens,
    ThemeData theme,
    List<Color> laneColors,
  ) {
    return AnimatedBuilder(
      animation: _hitPulse,
      builder: (_, _) => Row(
        children: List.generate(_lanes, (i) {
          return Expanded(
            child: GestureDetector(
              onTap: () {
                _hitPulseCtrl.forward(from: 0);
                _hitNote(i);
              },
              child: Transform.scale(
                scale: _hitPulse.value,
                child: Container(
                  height: 60,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        laneColors[i].withValues(alpha: 0.3),
                        laneColors[i].withValues(alpha: 0.1),
                      ],
                    ),
                    border: Border.all(
                      color: laneColors[i].withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: laneColors[i].withValues(alpha: 0.15),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Icon(_laneIcons[i], color: laneColors[i], size: 24),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Note {
  final int lane;
  double progress;
  final double speed;
  _Note({required this.lane, required this.progress, required this.speed});
}
