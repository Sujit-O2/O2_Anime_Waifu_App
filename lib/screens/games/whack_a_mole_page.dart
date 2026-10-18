import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class WhackAMolePage extends StatefulWidget {
  const WhackAMolePage({super.key});
  @override
  State<WhackAMolePage> createState() => _WhackAMolePageState();
}

class _WhackAMolePageState extends State<WhackAMolePage>
    with TickerProviderStateMixin {
  int _score = 0;
  int _lives = 3;
  int _level = 1;
  int _combo = 0;
  int _maxCombo = 0;
  bool _playing = false;
  int _activeMole = -1;
  Timer? _moleTimer;
  Timer? _gameTimer;
  int _timeLeft = 30;
  late AnimationController _hitCtrl;
  late AnimationController _moleSpringCtrl;
  late Animation<double> _moleSpring;
  late AnimationController _comboFireCtrl;
  late Animation<double> _comboFire;

  @override
  void initState() {
    super.initState();
    _hitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _moleSpringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _moleSpring = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _moleSpringCtrl, curve: Curves.elasticOut),
    );
    _comboFireCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _comboFire = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _comboFireCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _moleTimer?.cancel();
    _gameTimer?.cancel();
    _hitCtrl.dispose();
    _moleSpringCtrl.dispose();
    _comboFireCtrl.dispose();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _score = 0;
      _lives = 3;
      _level = 1;
      _combo = 0;
      _maxCombo = 0;
      _playing = true;
      _timeLeft = 30;
      _activeMole = -1;
    });
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _endGame();
      }
    });
    _spawnMole();
  }

  void _spawnMole() {
    if (!_playing) return;
    _moleTimer?.cancel();
    final speed = max(300, 800 - _level * 50);

    _moleTimer = Timer.periodic(Duration(milliseconds: speed), (t) {
      if (!mounted || !_playing) {
        t.cancel();
        return;
      }
      setState(() {
        _activeMole = Random().nextInt(9);
      });
      Future.delayed(Duration(milliseconds: speed), () {
        if (mounted && _playing) setState(() => _activeMole = -1);
      });
    });
  }

  void _whackMole(int index) {
    if (!_playing) return;

    if (_activeMole == index) {
      HapticFeedback.mediumImpact();
      _hitCtrl.forward(from: 0);
      _moleSpringCtrl.forward(from: 0);
      setState(() {
        _combo++;
        _maxCombo = _maxCombo < _combo ? _combo : _maxCombo;
        final multiplier = (_combo ~/ 3) + 1;
        _score += 10 * multiplier;
        _level = 1 + _score ~/ 50;
        _activeMole = -1;
      });
      _spawnMole();
    } else {
      HapticFeedback.lightImpact();
      setState(() {
        _combo = 0;
        _lives--;
        if (_lives <= 0) _endGame();
      });
    }
  }

  void _endGame() {
    _playing = false;
    _moleTimer?.cancel();
    _gameTimer?.cancel();
    setState(() => _activeMole = -1);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          '🎮 Game Over',
          style: GoogleFonts.outfit(
            color: Theme.of(context).colorScheme.error,
            fontSize: 22,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _resultRow('Score', '$_score', const Color(0xFF4CAF50)),
            _resultRow('Max Combo', '$_maxCombo', const Color(0xFFFFD700)),
            _resultRow('Level', '$_level', const Color(0xFF2196F3)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startGame();
            },
            child: const Text(
              'Play Again',
              style: TextStyle(color: Color(0xFFFFD700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String l, String v, Color c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l,
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7)),
        ),
        Text(
          v,
          style: GoogleFonts.outfit(color: c, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF1B0D0D),
              tokens.panel,
              const Color(0xFF0D1B0D),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHUD(tokens, theme),
              const SizedBox(height: 8),
              _buildLivesBar(tokens),
              Expanded(child: _buildGrid(tokens, theme)),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHUD(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.touch_app, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Whack-a-Mole',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          _hudItem(
            '⏱',
            '$_timeLeft',
            _timeLeft <= 10 ? tokens.glowColor : tokens.onSurface,
          ),
          const SizedBox(width: 12),
          _hudItem('🏆', '$_score', const Color(0xFFFFD700)),
          const SizedBox(width: 12),
          _buildComboHUD(),
        ],
      ),
    );
  }

  Widget _buildComboHUD() {
    return AnimatedBuilder(
      animation: _comboFire,
      builder: (_, child) {
        final isFire = _combo >= 5;
        return Column(
          children: [
            Text('🔥', style: TextStyle(fontSize: isFire ? 22 : 18)),
            isFire
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFFF6D00,
                          ).withValues(alpha: _comboFire.value * 0.5),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Text(
                      '$_combo',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFFFF6D00),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : Text(
                    '$_combo',
                    style: GoogleFonts.outfit(
                      color: const Color(0xFFFF6D00),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ],
        );
      },
    );
  }

  Widget _hudItem(String emoji, String value, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        Text(
          value,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildLivesBar(AppDesignTokens tokens) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(
          3,
          (i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Icon(
              i < _lives ? Icons.favorite : Icons.favorite_border,
              color: i < _lives ? tokens.glowColor : tokens.textMuted,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(AppDesignTokens tokens, ThemeData theme) {
    if (!_playing) {
      return Center(
        child: GlassCard(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🐹', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 12),
              Text(
                'Whack-a-Mole',
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap the moles before they hide!',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              PremiumButton(
                text: 'Start Game',
                icon: Icons.play_arrow,
                onPressed: _startGame,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 9,
        itemBuilder: (_, i) => _buildHole(i, tokens, theme),
      ),
    );
  }

  Widget _buildHole(int index, AppDesignTokens tokens, ThemeData theme) {
    final active = _activeMole == index;

    return GestureDetector(
      onTap: () => _whackMole(index),
      child: AnimatedBuilder(
        animation: _moleSpring,
        builder: (_, child) {
          final squash = active ? 1.0 + (1.0 - _moleSpring.value) * 0.1 : 1.0;
          final stretch = active ? 1.0 + (1.0 - _moleSpring.value) * 0.15 : 1.0;
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()..scale(squash, stretch),
            child: child,
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? [
                      const Color(0xFF4CAF50).withValues(alpha: 0.3),
                      const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    ]
                  : [tokens.panelElevated, tokens.panelMuted],
            ),
            border: Border.all(
              color: active ? const Color(0xFF4CAF50) : tokens.outline,
              width: active ? 2 : 1,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            transitionBuilder: (child, animation) {
              if (child.key == const ValueKey('mole')) {
                return AnimatedBuilder(
                  animation: _moleSpring,
                  builder: (_, _) => Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..translate(0.0, (1.0 - _moleSpring.value) * 30)
                      ..scale(_moleSpring.value, _moleSpring.value),
                    child: child,
                  ),
                );
              }
              return child;
            },
            child: active
                ? const Text(
                    '🐹',
                    key: ValueKey('mole'),
                    style: TextStyle(fontSize: 48),
                  )
                : Icon(
                    Icons.circle_outlined,
                    color: tokens.textMuted,
                    size: 32,
                    key: const ValueKey('hole'),
                  ),
          ),
        ),
      ),
    );
  }
}
