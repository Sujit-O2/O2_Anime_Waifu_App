import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class LoveCalculatorPage extends StatefulWidget {
  const LoveCalculatorPage({super.key});
  @override
  State<LoveCalculatorPage> createState() => _LoveCalculatorPageState();
}

class _LoveCalculatorPageState extends State<LoveCalculatorPage>
    with TickerProviderStateMixin {
  final _name1Ctrl = TextEditingController();
  final _name2Ctrl = TextEditingController();
  int? _percentage;
  String _resultText = '';
  bool _calculating = false;
  late AnimationController _animCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _particleCtrl;
  late AnimationController _typewriterCtrl;
  final List<_HeartParticle> _particles = [];
  final _random = Random();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _typewriterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void dispose() {
    _name1Ctrl.dispose();
    _name2Ctrl.dispose();
    _animCtrl.dispose();
    _glowCtrl.dispose();
    _particleCtrl.dispose();
    _typewriterCtrl.dispose();
    super.dispose();
  }

  void _spawnParticles() {
    _particles.clear();
    for (int i = 0; i < 15; i++) {
      _particles.add(
        _HeartParticle(
          x: _random.nextDouble(),
          y: _random.nextDouble(),
          size: 12.0 + _random.nextDouble() * 16.0,
          speed: 0.3 + _random.nextDouble() * 0.7,
          opacity: 0.4 + _random.nextDouble() * 0.6,
          delay: _random.nextDouble() * 0.5,
        ),
      );
    }
    _particleCtrl.forward(from: 0);
  }

  void _calculate() {
    if (_name1Ctrl.text.trim().isEmpty || _name2Ctrl.text.trim().isEmpty)
      return;
    HapticGate.run(HapticFeedback.heavyImpact);

    setState(() {
      _calculating = true;
      _percentage = null;
    });
    _animCtrl.reset();
    _typewriterCtrl.reset();

    Future.delayed(const Duration(milliseconds: 1500), () {
      final hash = (_name1Ctrl.text + _name2Ctrl.text).codeUnits.fold(
        0,
        (a, b) => a + b,
      );
      final pct = (hash % 101).clamp(10, 100);
      final msgs = pct > 80
          ? 'Soulmates! A perfect match! 💕'
          : pct > 60
          ? 'Great chemistry! 💜'
          : pct > 40
          ? 'There\'s potential! ✨'
          : 'Just friends? 🤔';
      setState(() {
        _percentage = pct;
        _resultText = msgs;
        _calculating = false;
      });
      _animCtrl.forward();
      _typewriterCtrl.forward();
      _spawnParticles();
    });
  }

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
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildHeader(tokens, theme),
                const SizedBox(height: 24),
                _buildInputFields(tokens, theme),
                const SizedBox(height: 20),
                PremiumButton(
                  text: _calculating ? 'Calculating...' : 'Calculate Love',
                  icon: _calculating ? null : Icons.favorite,
                  isLoading: _calculating,
                  onPressed: _calculate,
                  width: double.infinity,
                ),
                const SizedBox(height: 32),
                if (_percentage != null) _buildResult(tokens, theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      children: [
        Row(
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
            Icon(Icons.favorite, color: theme.colorScheme.primary, size: 24),
            const SizedBox(width: 8),
            Text(
              'Love Calculator',
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Test the chemistry between two names',
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildInputFields(AppDesignTokens tokens, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _nameField(
            'Name 1',
            _name1Ctrl,
            theme.colorScheme.primary,
            tokens,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              _buildPulsingEmoji(tokens),
              const SizedBox(height: 8),
              Text(
                'VS',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _nameField(
            'Name 2',
            _name2Ctrl,
            theme.colorScheme.secondary,
            tokens,
          ),
        ),
      ],
    );
  }

  Widget _buildPulsingEmoji(AppDesignTokens tokens) {
    return AnimatedBuilder(
      animation: _glowCtrl,
      builder: (_, _) {
        final glowSize = 28.0 + _glowCtrl.value * 8.0;
        return Container(
          width: glowSize + 12,
          height: glowSize + 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withValues(
                  alpha: 0.2 + _glowCtrl.value * 0.15,
                ),
                blurRadius: 16 + _glowCtrl.value * 8,
                spreadRadius: 4 + _glowCtrl.value * 3,
              ),
            ],
          ),
          child: Text(
            '💕',
            style: TextStyle(fontSize: 28 + _glowCtrl.value * 2),
          ),
        );
      },
    );
  }

  Widget _nameField(
    String label,
    TextEditingController ctrl,
    Color color,
    AppDesignTokens tokens,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11),
          ),
          TextField(
            controller: ctrl,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              hintText: 'Enter',
              hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
              border: InputBorder.none,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(AppDesignTokens tokens, ThemeData theme) {
    final color = _percentage! > 70
        ? theme.colorScheme.primary
        : _percentage! > 40
        ? const Color(0xFFFFEB3B)
        : const Color(0xFF2196F3);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (_particles.isNotEmpty) _buildParticles(color),
        AnimatedBuilder(
          animation: _animCtrl,
          builder: (_, _) {
            final scale = Curves.easeOutBack.transform(_animCtrl.value);
            return Transform.scale(
              scale: scale,
              child: GlassCard(
                glow: true,
                glowColor: color,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _glowCtrl,
                            builder: (_, _) => Container(
                              width: 140 + _glowCtrl.value * 8,
                              height: 140 + _glowCtrl.value * 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withValues(
                                      alpha: 0.15 + _glowCtrl.value * 0.1,
                                    ),
                                    blurRadius: 30 + _glowCtrl.value * 15,
                                    spreadRadius: 5 + _glowCtrl.value * 5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: CircularProgressIndicator(
                              value: _animCtrl.value,
                              strokeWidth: 8,
                              backgroundColor: tokens.panelMuted,
                              valueColor: AlwaysStoppedAnimation(color),
                            ),
                          ),
                          Text(
                            '$_percentage%',
                            style: GoogleFonts.outfit(
                              color: color,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildTypewriterText(tokens, color),
                    const SizedBox(height: 8),
                    Text(
                      '${_name1Ctrl.text} ❤️ ${_name2Ctrl.text}',
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTypewriterText(AppDesignTokens tokens, Color color) {
    return AnimatedBuilder(
      animation: _typewriterCtrl,
      builder: (_, child) {
        final visibleChars = (_resultText.length * _typewriterCtrl.value)
            .floor();
        final displayText = _resultText.substring(
          0,
          visibleChars.clamp(0, _resultText.length),
        );
        return Opacity(
          opacity: _typewriterCtrl.value,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - _typewriterCtrl.value)),
            child: Text(
              displayText,
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  Widget _buildParticles(Color color) {
    return AnimatedBuilder(
      animation: _particleCtrl,
      builder: (_, _) {
        return SizedBox(
          height: 300,
          child: Stack(
            children: _particles.map((p) {
              final progress = (_particleCtrl.value - p.delay).clamp(0.0, 1.0);
              final yOffset = -progress * p.speed * 300;
              final xOffset = sin(progress * pi * 2) * 30;
              final opacity = (1 - progress) * p.opacity;
              return Positioned(
                left: p.x * 300 + xOffset,
                top: 280 + yOffset,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: 0.5 + progress * 0.5,
                    child: Text(
                      '❤',
                      style: TextStyle(fontSize: p.size, color: color),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

class _HeartParticle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double opacity;
  final double delay;

  const _HeartParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
    required this.delay,
  });
}
