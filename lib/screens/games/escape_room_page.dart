import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class EscapeRoomPage extends StatefulWidget {
  const EscapeRoomPage({super.key});
  @override
  State<EscapeRoomPage> createState() => _EscapeRoomPageState();
}

class _EscapeRoomPageState extends State<EscapeRoomPage>
    with TickerProviderStateMixin {
  int _timer = 300;
  int _hints = 3;
  int _score = 0;
  bool _escaped = false;
  Timer? _countdown;
  late AnimationController _glowCtrl;
  late AnimationController _shakeCtrl;
  late AnimationController _riddlePulseCtrl;
  late Animation<double> _riddlePulse;
  late AnimationController _timerBadgeCtrl;
  late Animation<double> _timerBadgeScale;
  late AnimationController _particleCtrl;
  late Animation<double> _particleAnim;

  final _riddles = [
    {
      'riddle':
          'I have cities, but no houses. I have mountains, but no trees. I have water, but no fish. What am I?',
      'hint': 'You might find me on a desk...',
      'answer': 'map',
      'emoji': '🗺️',
    },
    {
      'riddle': 'The more you take, the more you leave behind. What am I?',
      'hint': 'Look at the ground...',
      'answer': 'footsteps',
      'emoji': '👣',
    },
    {
      'riddle':
          'I speak without a mouth and hear without ears. I have no body, but I come alive when called. What am I?',
      'hint': 'When you call someone...',
      'answer': 'echo',
      'emoji': '🔊',
    },
    {
      'riddle':
          'What has keys but no locks, space but no room, and you can enter but can\'t go inside?',
      'hint': 'You\'re using one right now...',
      'answer': 'keyboard',
      'emoji': '⌨️',
    },
    {
      'riddle':
          'I am not alive, but I grow; I don\'t have lungs, but I need air; I don\'t have a mouth, but water kills me. What am I?',
      'hint': 'Blow on me gently...',
      'answer': 'fire',
      'emoji': '🔥',
    },
  ];

  final _answerCtrl = TextEditingController();
  int _currentRiddle = 0;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _riddlePulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _riddlePulse = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _riddlePulseCtrl, curve: Curves.easeInOut),
    );
    _timerBadgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
    _timerBadgeScale = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _timerBadgeCtrl, curve: Curves.easeInOut),
    );
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _particleAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _particleCtrl, curve: Curves.linear));
    _startTimer();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _glowCtrl.dispose();
    _shakeCtrl.dispose();
    _riddlePulseCtrl.dispose();
    _timerBadgeCtrl.dispose();
    _particleCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _countdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timer > 0 && !_escaped) {
        setState(() => _timer--);
      } else if (_timer <= 0) {
        _countdown?.cancel();
        _showGameOver();
      }
    });
  }

  void _checkAnswer() {
    final answer = _answerCtrl.text.trim().toLowerCase();
    final correct = _riddles[_currentRiddle]['answer'] as String;

    if (answer == correct) {
      HapticFeedback.heavyImpact();
      setState(() {
        _score += 100 + _timer;
        _currentRiddle++;
        _answerCtrl.clear();
      });

      if (_currentRiddle >= _riddles.length) {
        setState(() => _escaped = true);
        _countdown?.cancel();
        _showVictory();
      }
    } else {
      HapticFeedback.lightImpact();
      _shakeCtrl.forward(from: 0);
      _answerCtrl.clear();
    }
  }

  void _useHint() {
    if (_hints > 0) {
      HapticFeedback.mediumImpact();
      setState(() => _hints--);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '💡 ${_riddles[_currentRiddle]['hint']}',
            style: GoogleFonts.outfit(),
          ),
          backgroundColor: const Color(0xFFFFEB3B).withValues(alpha: 0.9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  void _showVictory() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          '🎉 Escaped!',
          style: GoogleFonts.outfit(
            color: const Color(0xFFFFD700),
            fontSize: 24,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Score: $_score',
              style: GoogleFonts.outfit(color: Colors.white, fontSize: 18),
            ),
            Text(
              'Time left: ${_timer}s',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            Text(
              'Hints remaining: $_hints',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetGame();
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

  void _showGameOver() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          '⏰ Time\'s Up!',
          style: GoogleFonts.outfit(
            color: context.appTokens.glowColor,
            fontSize: 24,
          ),
        ),
        content: Text(
          'Score: $_score',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetGame();
            },
            child: Text(
              'Try Again',
              style: TextStyle(color: context.appTokens.glowColor),
            ),
          ),
        ],
      ),
    );
  }

  void _resetGame() {
    setState(() {
      _timer = 300;
      _hints = 3;
      _score = 0;
      _escaped = false;
      _currentRiddle = 0;
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final mins = _timer ~/ 60;
    final secs = _timer % 60;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              tokens.panel,
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.5),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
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
                    const SizedBox(width: 8),
                    Icon(
                      Icons.lock_open,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Escape Room',
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    AnimatedBuilder(
                      animation: _timerBadgeScale,
                      builder: (_, child) {
                        final isCritical = _timer < 60;
                        return Transform.scale(
                          scale: isCritical ? _timerBadgeScale.value : 1.0,
                          child: child,
                        );
                      },
                      child: _badge(
                        '⏱ $mins:${secs.toString().padLeft(2, '0')}',
                        _timer < 60 ? tokens.glowColor : tokens.onSurface,
                        tokens,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _badge('💡 $_hints', const Color(0xFFFFEB3B), tokens),
                    const SizedBox(width: 8),
                    _badge('🏆 $_score', const Color(0xFF4CAF50), tokens),
                  ],
                ),
              ),

              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _currentRiddle / _riddles.length,
                    minHeight: 6,
                    backgroundColor: tokens.panelElevated,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD700)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Room ${_currentRiddle + 1}/${_riddles.length}',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),

              // Riddle display
              Expanded(
                child: Stack(
                  children: [
                    if (_timer < 60)
                      AnimatedBuilder(
                        animation: _particleAnim,
                        builder: (_, _) => CustomPaint(
                          painter: _ParticlePainter(
                            progress: _particleAnim.value,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    AnimatedBuilder(
                      animation: Listenable.merge([_shakeCtrl, _riddlePulse]),
                      builder: (_, child) {
                        final offset =
                            sin(_shakeCtrl.value * pi * 4) *
                            8 *
                            (1 - _shakeCtrl.value);
                        final isCritical = _timer < 60;
                        return Transform.translate(
                          offset: Offset(offset, 0),
                          child: Transform.scale(
                            scale: isCritical ? _riddlePulse.value : 1.0,
                            child: child,
                          ),
                        );
                      },
                      child: GlassCard(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        glow: true,
                        glowColor: _timer < 60
                            ? tokens.glowColor
                            : const Color(0xFFFFD700),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentRiddle < _riddles.length
                                  ? _riddles[_currentRiddle]['emoji'] as String
                                  : '🎉',
                              style: const TextStyle(fontSize: 64),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _currentRiddle < _riddles.length
                                  ? _riddles[_currentRiddle]['riddle'] as String
                                  : 'You escaped!',
                              style: GoogleFonts.outfit(
                                color: tokens.onSurface,
                                fontSize: 18,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Input area
              if (!_escaped && _currentRiddle < _riddles.length)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      GlassCard(
                        padding: const EdgeInsets.all(4),
                        child: TextField(
                          controller: _answerCtrl,
                          style: GoogleFonts.outfit(
                            color: tokens.onSurface,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Type your answer...',
                            hintStyle: GoogleFonts.outfit(
                              color: tokens.textMuted,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _checkAnswer(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PremiumButton(
                              text: 'Submit',
                              icon: Icons.check,
                              onPressed: _checkAnswer,
                            ),
                          ),
                          const SizedBox(width: 12),
                          PremiumButton(
                            text: 'Hint',
                            icon: Icons.lightbulb_outline,
                            isSecondary: true,
                            onPressed: _hints > 0 ? _useHint : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color, AppDesignTokens tokens) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: color.withValues(alpha: 0.15),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color color;
  _ParticlePainter({
    required this.progress,
    this.color = const Color(0xFF7C4DFF),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final rng = Random(42);
    for (int i = 0; i < 20; i++) {
      final x = (rng.nextDouble() * size.width);
      final baseY = rng.nextDouble() * size.height;
      final y = (baseY + progress * 100 + i * 30) % size.height;
      final radius = 1.5 + rng.nextDouble() * 2;
      final alpha = (0.2 + rng.nextDouble() * 0.3);
      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.progress != progress || old.color != color;
}
