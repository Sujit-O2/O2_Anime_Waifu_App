import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class LifeCountdownPage extends StatefulWidget {
  const LifeCountdownPage({super.key});
  @override
  State<LifeCountdownPage> createState() => _LifeCountdownPageState();
}

class _LifeCountdownPageState extends State<LifeCountdownPage>
    with SingleTickerProviderStateMixin {
  DateTime _targetDate = DateTime.now().add(const Duration(days: 365));
  final String _eventName = 'My Goal';
  late AnimationController _pulseCtrl;
  late AnimationController _ringCtrl;
  late AnimationController _confettiCtrl;
  final List<_ConfettiParticle> _particles = [];
  final _rng = Random();
  int _prevSeconds = -1;

  static const _presets = [
    {'label': '1 Week', 'days': 7, 'emoji': '📅'},
    {'label': '1 Month', 'days': 30, 'emoji': '📆'},
    {'label': '3 Months', 'days': 90, 'emoji': '🗓️'},
    {'label': '6 Months', 'days': 182, 'emoji': '⏰'},
    {'label': '1 Year', 'days': 365, 'emoji': '🎯'},
    {'label': 'Custom', 'days': 0, 'emoji': '✏️'},
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _ringCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _setPreset(int days) {
    setState(() => _targetDate = DateTime.now().add(Duration(days: days)));
  }

  Future<void> _pickDate() async {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(
            context,
          ).colorScheme.copyWith(primary: tokens.glowColor),
        ),
        child: child!,
      ),
    );
    if (!mounted) return;
    if (picked != null) setState(() => _targetDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final diff = _targetDate.difference(now);
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;
    final seconds = diff.inSeconds % 60;

    final isZero = days <= 0 && hours <= 0 && minutes <= 0 && seconds <= 0;
    if (isZero && _prevSeconds > 0) {
      _launchCelebration();
    }
    _prevSeconds = diff.inSeconds;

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
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildHeader(tokens, theme),
                  const SizedBox(height: 16),
                  _buildTimerDisplay(
                    tokens,
                    theme,
                    days,
                    hours,
                    minutes,
                    seconds,
                  ),
                  const SizedBox(height: 20),
                  _buildPresets(tokens, theme),
                  const SizedBox(height: 20),
                  _buildCountdownCards(tokens, days, hours, minutes, seconds),
                ],
              ),
              if (_confettiCtrl.isAnimating)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _confettiCtrl,
                      builder: (_, _) => CustomPaint(
                        painter: _ConfettiPainter(
                          particles: _particles,
                          progress: _confettiCtrl.value,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _launchCelebration() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    _particles.clear();
    for (int i = 0; i < 60; i++) {
      _particles.add(
        _ConfettiParticle(
          x: _rng.nextDouble(),
          y: -0.1 - _rng.nextDouble() * 0.3,
          velocityX: (_rng.nextDouble() - 0.5) * 0.02,
          velocityY: 0.005 + _rng.nextDouble() * 0.01,
          rotation: _rng.nextDouble() * 2 * pi,
          rotationSpeed: (_rng.nextDouble() - 0.5) * 0.1,
          color: [
            tokens.glowColor,
            const Color(0xFFFFD700),
            const Color(0xFF4CAF50),
            const Color(0xFF2196F3),
            tokens.tertiary,
          ][_rng.nextInt(5)],
          size: 4.0 + _rng.nextDouble() * 6.0,
        ),
      );
    }
    _confettiCtrl.forward(from: 0).then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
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
            Icons.hourglass_bottom,
            color: theme.colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            'Life Countdown',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay(
    AppDesignTokens tokens,
    ThemeData theme,
    int d,
    int h,
    int m,
    int s,
  ) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _ringCtrl]),
      builder: (_, _) {
        final pulseValue = _pulseCtrl.value;
        final ringValue = _ringCtrl.value;
        final totalSeconds = d * 86400 + h * 3600 + m * 60 + s;
        const maxSeconds = 365 * 86400;
        final progress = (totalSeconds / maxSeconds).clamp(0.0, 1.0);

        return GlassCard(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          glow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _eventName,
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Transform.rotate(
                      angle: ringValue * 2 * pi,
                      child: CustomPaint(
                        painter: _RotatingRingPainter(
                          progress: progress,
                          color: theme.colorScheme.primary,
                          pulse: pulseValue,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _timeBlock('Days', d, theme.colorScheme.primary, tokens),
                      Text(
                        ':',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      _timeBlock('Hours', h, const Color(0xFFFFD700), tokens),
                      Text(
                        ':',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      _timeBlock('Min', m, const Color(0xFF4CAF50), tokens),
                      Text(
                        ':',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      _timeBlock('Sec', s, const Color(0xFF2196F3), tokens),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${_targetDate.day}/${_targetDate.month}/${_targetDate.year}',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _timeBlock(
    String label,
    int value,
    Color color,
    AppDesignTokens tokens,
  ) {
    return Column(
      children: [
        TweenAnimationBuilder<int>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => Text(
            v.toString().padLeft(2, '0'),
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildPresets(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _presets.length,
        itemBuilder: (_, i) {
          final p = _presets[i];
          return GestureDetector(
            onTap: p['days'] == 0
                ? _pickDate
                : () => _setPreset(p['days'] as int),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: tokens.panelElevated,
                border: Border.all(color: tokens.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    p['emoji'] as String,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    p['label'] as String,
                    style: GoogleFonts.outfit(
                      color: tokens.textSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCountdownCards(
    AppDesignTokens tokens,
    int d,
    int h,
    int m,
    int s,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.4,
          children: [
            _card(
              'Days Left',
              '$d',
              tokens.glowColor,
              Icons.calendar_today,
              tokens,
            ),
            _card(
              'Hours Left',
              '${d * 24 + h}',
              const Color(0xFFFFD700),
              Icons.access_time,
              tokens,
            ),
            _card(
              'Minutes',
              '${d * 1440 + h * 60 + m}',
              const Color(0xFF4CAF50),
              Icons.timer,
              tokens,
            ),
            _card(
              'Seconds',
              '${d * 86400 + h * 3600 + m * 60 + s}',
              const Color(0xFF2196F3),
              Icons.speed,
              tokens,
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    String label,
    String value,
    Color color,
    IconData icon,
    AppDesignTokens tokens,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RotatingRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double pulse;

  _RotatingRingPainter({
    required this.progress,
    required this.color,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, bgPaint);

    final sweepAngle = 2 * pi * progress;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -pi / 2,
        endAngle: -pi / 2 + sweepAngle,
        colors: [color, color.withValues(alpha: 0.3)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 + pulse * 2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      arcPaint,
    );

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.06 + pulse * 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius + 6, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _RotatingRingPainter old) =>
      old.progress != progress || old.pulse != pulse;
}

class _ConfettiParticle {
  double x, y;
  double velocityX, velocityY;
  double rotation, rotationSpeed;
  Color color;
  double size;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.velocityX,
    required this.velocityY,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.size,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final x = (p.x + p.velocityX * progress * 100) * size.width;
      final y = (p.y + p.velocityY * progress * 100) * size.height;
      final opacity = (1.0 - progress).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + p.rotationSpeed * progress * 100);

      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 0.6,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}
