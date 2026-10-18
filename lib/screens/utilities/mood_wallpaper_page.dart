import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';

class MoodWallpaperPage extends StatefulWidget {
  const MoodWallpaperPage({super.key});
  @override
  State<MoodWallpaperPage> createState() => _MoodWallpaperPageState();
}

class _MoodWallpaperPageState extends State<MoodWallpaperPage>
    with TickerProviderStateMixin {
  late AnimationController _animCtrl;
  late AnimationController _particleCtrl;
  int _selectedMood = -1;
  String _selectedPattern = 'Gradient';
  final List<_FloatingEmoji> _emojis = [];
  final _rng = Random();

  static const _moods = [
    {
      'name': 'Happy',
      'emoji': '😊',
      'gradient': [0xFFFFD700, 0xFFFF6D00],
    },
    {
      'name': 'Calm',
      'emoji': '😌',
      'gradient': [0xFF2196F3, 0xFF00BCD4],
    },
    {
      'name': 'Energetic',
      'emoji': '🔥',
      'gradient': [0xFFFF0057, 0xFFFF6D00],
    },
    {
      'name': 'Romantic',
      'emoji': '💜',
      'gradient': [0xFFFF0057, 0xFFAA00FF],
    },
    {
      'name': 'Focused',
      'emoji': '🎯',
      'gradient': [0xFF4CAF50, 0xFF00BCD4],
    },
    {
      'name': 'Sleepy',
      'emoji': '😴',
      'gradient': [0xFF311B92, 0xFF1A0025],
    },
    {
      'name': 'Creative',
      'emoji': '🎨',
      'gradient': [0xFFAA00FF, 0xFFFF0057],
    },
    {
      'name': 'Nature',
      'emoji': '🌿',
      'gradient': [0xFF4CAF50, 0xFF8BC34A],
    },
  ];

  static const _patterns = ['Gradient', 'Dots', 'Waves', 'Mesh', 'Rings'];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  void _selectMood(int index) {
    setState(() {
      _selectedMood = index;
      _emojis.clear();
      for (int i = 0; i < 15; i++) {
        _emojis.add(
          _FloatingEmoji(
            emoji: (_moods[index]['emoji'] as String),
            x: _rng.nextDouble(),
            y: _rng.nextDouble(),
            speed: 0.2 + _rng.nextDouble() * 0.6,
            drift: (_rng.nextDouble() - 0.5) * 0.3,
            size: 14.0 + _rng.nextDouble() * 14.0,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final colors = _selectedMood >= 0
        ? (_moods[_selectedMood]['gradient'] as List)
              .map((c) => Color(c as int))
              .toList()
        : [tokens.panel, tokens.panelElevated];

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _selectedMood >= 0
                ? [
                    colors[0].withValues(alpha: 0.15),
                    tokens.panel,
                    colors[1].withValues(alpha: 0.10),
                  ]
                : [tokens.panelMuted, tokens.panel, tokens.panelMuted],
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
                  _buildPreview(tokens, colors),
                  const SizedBox(height: 12),
                  _buildMoodSelector(tokens, theme),
                  const SizedBox(height: 12),
                  _buildPatternSelector(tokens, theme),
                ],
              ),
              if (_selectedMood >= 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _particleCtrl,
                      builder: (_, _) => CustomPaint(
                        painter: _EmojiParticlePainter(
                          emojis: _emojis,
                          phase: _particleCtrl.value,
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
          Icon(Icons.wallpaper, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Mood Wallpaper',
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

  Widget _buildPreview(AppDesignTokens tokens, List<Color> colors) {
    return AnimatedBuilder(
      animation: _animCtrl,
      builder: (_, _) => Container(
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
            stops: [0.0, 0.5 + sin(_animCtrl.value * pi * 2) * 0.3, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: colors[0].withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: _buildPatternOverlay(tokens, colors),
      ),
    );
  }

  Widget _buildPatternOverlay(AppDesignTokens tokens, List<Color> colors) {
    if (_selectedPattern == 'Dots') {
      return CustomPaint(
        painter: _DotPainter(color: Colors.white.withValues(alpha: 0.15)),
        size: Size.infinite,
      );
    }
    if (_selectedPattern == 'Rings') {
      return AnimatedBuilder(
        animation: _animCtrl,
        builder: (_, _) => CustomPaint(
          painter: _RingPainter(
            color: Colors.white.withValues(alpha: 0.1),
            phase: _animCtrl.value,
          ),
          size: Size.infinite,
        ),
      );
    }
    return const SizedBox.expand();
  }

  Widget _buildMoodSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _moods.length,
        itemBuilder: (_, i) {
          final m = _moods[i];
          final selected = _selectedMood == i;
          final c = Color((m['gradient'] as List)[0] as int);
          return GestureDetector(
            onTap: () => _selectMood(i),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.0, end: selected ? 1.15 : 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 70,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: selected
                      ? LinearGradient(colors: [c, c.withValues(alpha: 0.5)])
                      : null,
                  color: selected ? null : tokens.panelElevated,
                  border: Border.all(color: selected ? c : tokens.outline),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: c.withValues(alpha: 0.3),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      m['emoji'] as String,
                      style: TextStyle(fontSize: selected ? 26 : 20),
                    ),
                    Text(
                      m['name'] as String,
                      style: GoogleFonts.outfit(
                        color: selected ? Colors.white : tokens.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPatternSelector(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _patterns.map((p) {
          final selected = _selectedPattern == p;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedPattern = p),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: selected
                      ? theme.colorScheme.primary.withValues(alpha: 0.2)
                      : tokens.panelElevated,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : tokens.outline,
                  ),
                ),
                child: Center(
                  child: Text(
                    p,
                    style: GoogleFonts.outfit(
                      color: selected
                          ? theme.colorScheme.primary
                          : tokens.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FloatingEmoji {
  final String emoji;
  final double x;
  final double y;
  final double speed;
  final double drift;
  final double size;

  _FloatingEmoji({
    required this.emoji,
    required this.x,
    required this.y,
    required this.speed,
    required this.drift,
    required this.size,
  });
}

class _EmojiParticlePainter extends CustomPainter {
  final List<_FloatingEmoji> emojis;
  final double phase;

  _EmojiParticlePainter({required this.emojis, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    for (final e in emojis) {
      final progress = (phase * e.speed) % 1.0;
      final x =
          e.x * size.width + sin(progress * pi * 2) * e.drift * size.width;
      final y = size.height - progress * size.height;
      final opacity = (1.0 - progress).clamp(0.0, 1.0);

      final textPainter = TextPainter(
        text: TextSpan(
          text: e.emoji,
          style: TextStyle(
            fontSize: e.size,
            color: Colors.white.withValues(alpha: opacity * 0.5),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, y - textPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmojiParticlePainter old) => old.phase != phase;
}

class _DotPainter extends CustomPainter {
  final Color color;
  _DotPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double x = 0; x < size.width; x += 30) {
      for (double y = 0; y < size.height; y += 30) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _RingPainter extends CustomPainter {
  final Color color;
  final double phase;
  _RingPainter({required this.color, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 1; i <= 5; i++) {
      final r = 30.0 + i * 25.0 + sin(phase * pi * 2 + i) * 10;
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.phase != phase;
}
