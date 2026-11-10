import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class SleepStoryPage extends StatefulWidget {
  const SleepStoryPage({super.key});
  @override
  State<SleepStoryPage> createState() => _SleepStoryPageState();
}

class _SleepStoryPageState extends State<SleepStoryPage>
    with SingleTickerProviderStateMixin {
  // V19 — no fixed step interval. Each step's display duration is derived
  // from its narration metadata (word count ≈ audio length at ~133wpm +
  // 4s breathing pause), scaled by the user-selected speech rate.
  // Per-story `stepSeconds` metadata (e.g. from TTS/audio duration)
  // overrides the estimate when present.
  static const double _kSecsPerWord = 0.45;
  static const int _kBasePauseSecs = 4;
  static const int _kMinStepSecs = 4;
  static const int _kMaxStepSecs = 15;
  double _speechRate = 1.0;
  bool _playing = false;
  int _currentStep = 0;
  Timer? _storyTimer;
  late AnimationController _breathCtrl;
  late AnimationController _starCtrl;

  static const _stories = [
    {
      'title': 'Ocean Waves',
      'emoji': '🌊',
      'color': 0xFF2196F3,
      'steps': [
        'Close your eyes and imagine standing on a warm, sandy beach...',
        'The gentle ocean breeze brushes against your skin...',
        'Waves softly crash against the shore, rhythmically...',
        'Each wave brings a sense of calm, washing away your worries...',
        'The sun is setting, painting the sky in soft oranges and pinks...',
        'You feel safe, peaceful, and deeply relaxed...',
        'Let the sound of the ocean carry you into a restful sleep...',
      ],
    },
    {
      'title': 'Forest Walk',
      'emoji': '🌲',
      'color': 0xFF4CAF50,
      'steps': [
        'You find yourself in a quiet, enchanted forest...',
        'Tall trees surround you, their leaves whispering softly...',
        'A gentle path of soft moss leads you deeper...',
        'Sunlight filters through the canopy, creating golden patterns...',
        'You hear a gentle stream nearby, flowing over smooth stones...',
        'The air smells of pine and fresh earth...',
        'With each breath, you feel more at peace... drift into sleep...',
      ],
    },
    {
      'title': 'Starry Night',
      'emoji': '✨',
      'color': 0xFF9C27B0,
      'steps': [
        'Lie back and look up at the vast, starry sky...',
        'Thousands of stars twinkle like tiny diamonds...',
        'A gentle night breeze rustles the grass around you...',
        'The moon casts a soft, silver glow over everything...',
        'Constellations tell ancient stories across the heavens...',
        'You feel weightless, floating among the stars...',
        'Let the cosmos cradle you into a peaceful sleep...',
      ],
    },
    {
      'title': 'Rainy Cabin',
      'emoji': '🌧️',
      'color': 0xFF607D8B,
      'steps': [
        'You are in a cozy cabin, warm blankets around you...',
        'Rain gently patters against the window...',
        'A soft fire crackles in the fireplace...',
        'The rhythmic rain creates a soothing melody...',
        'You feel perfectly safe and warm in this cozy space...',
        'The world outside fades away...',
        'Let the rain lull you into a deep, restful sleep...',
      ],
    },
  ];

  int _selectedStory = 0;
  String _currentText = '';

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _starCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _storyTimer?.cancel();
    _breathCtrl.dispose();
    _starCtrl.dispose();
    super.dispose();
  }

  void _startStory(int idx) {
    if (idx < 0 || idx >= _stories.length) return;
    final story = _stories[idx];
    final steps = story['steps'] is List ? (story['steps'] as List) : const [];
    setState(() {
      _selectedStory = idx;
      _currentStep = 0;
      _playing = true;
      _currentText = steps.isNotEmpty ? steps[0].toString() : '';
    });

    _storyTimer?.cancel();
    _scheduleNextStep();
  }

  /// V19 — dynamic per-step timing: explicit `stepSeconds` metadata wins,
  /// otherwise estimate from narration length (words × rate + pause).
  Duration _stepDurationFor(Map<String, dynamic> story, int step) {
    final meta = story['stepSeconds'];
    if (meta is List && step < meta.length && meta[step] is num) {
      final s = (meta[step] as num).toDouble() / _speechRate;
      return Duration(milliseconds: (s * 1000).clamp(2000, 30000).toInt());
    }
    final steps = story['steps'] is List ? (story['steps'] as List) : const [];
    if (step < 0 || step >= steps.length) {
      return const Duration(seconds: _kMinStepSecs);
    }
    final text = steps[step].toString();
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final secs = (_kBasePauseSecs + words * _kSecsPerWord) / _speechRate;
    return Duration(
      milliseconds: (secs * 1000)
          .clamp(_kMinStepSecs * 1000, _kMaxStepSecs * 1000)
          .toInt(),
    );
  }

  int _totalStorySecs(Map<dynamic, dynamic> story) {
    var total = 0;
    final steps = story['steps'] is List ? (story['steps'] as List) : const [];
    final storyMap = Map<String, dynamic>.from(story);
    for (var i = 0; i < steps.length; i++) {
      total += _stepDurationFor(storyMap, i).inSeconds;
    }
    return total;
  }

  void _scheduleNextStep() {
    if (_selectedStory < 0 || _selectedStory >= _stories.length) return;
    final story = _stories[_selectedStory];
    _storyTimer = Timer(_stepDurationFor(story, _currentStep), () {
      if (!mounted) return;
      final steps = story['steps'] is List ? (story['steps'] as List) : const [];
      if (_currentStep < steps.length - 1) {
        setState(() {
          _currentStep++;
          _currentText = steps[_currentStep].toString();
        });
        _scheduleNextStep();
      } else {
        setState(() => _playing = false);
      }
    });
  }

  void _cycleSpeed() {
    setState(() {
      _speechRate = _speechRate == 1.0
          ? 1.25
          : (_speechRate == 1.25 ? 0.75 : 1.0);
    });
    // Re-time the current step at the new rate.
    if (_playing) {
      _storyTimer?.cancel();
      _scheduleNextStep();
    }
  }

  void _stopStory() {
    _storyTimer?.cancel();
    setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final story = _stories[_selectedStory];
    final color = Color((story['color'] as num?)?.toInt() ?? 0xFF2196F3);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              tokens.panel,
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: _playing
              ? _buildPlayer(tokens, theme, story, color)
              : _buildLibrary(tokens, theme),
        ),
      ),
    );
  }

  Widget _buildLibrary(AppDesignTokens tokens, ThemeData theme) {
    return Stack(
      children: [
        _buildStarBackground(tokens),
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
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
                    Icons.nights_stay,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Sleep Stories',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Choose a story to help you relax',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _stories.length,
                itemBuilder: (_, i) {
                  final s = _stories[i];
                  final c = Color((s['color'] as num?)?.toInt() ?? 0xFF2196F3);
                  final storySteps = s['steps'] is List ? (s['steps'] as List) : const [];
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    glow: true,
                    glowColor: c,
                    onTap: () => _startStory(i),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              colors: [
                                c.withValues(alpha: 0.3),
                                c.withValues(alpha: 0.1),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              s['emoji']?.toString() ?? '🌙',
                              style: const TextStyle(fontSize: 32),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s['title']?.toString() ?? '',
                                style: GoogleFonts.outfit(
                                  color: tokens.onSurface,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${storySteps.length} steps • ~${_totalStorySecs(s)}s at ${_speechRate}x',
                                style: GoogleFonts.outfit(
                                  color: tokens.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.play_circle_outline, color: c, size: 32),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStarBackground(AppDesignTokens tokens) {
    return AnimatedBuilder(
      animation: _starCtrl,
      builder: (_, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _StarPainter(progress: _starCtrl.value),
        );
      },
    );
  }

  Widget _buildPlayer(
    AppDesignTokens tokens,
    ThemeData theme,
    Map<String, dynamic> story,
    Color color,
  ) {
    final steps = story['steps'] is List ? (story['steps'] as List) : const [];
    final progress = steps.isEmpty
        ? 0.0
        : ((_currentStep + 1) / steps.length).clamp(0.0, 1.0);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconButton(
                onPressed: _stopStory,
                icon: Icon(Icons.arrow_back, color: tokens.onSurface, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  story['title']?.toString() ?? '',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // V19 — narration speed scales dynamic step timing.
              GestureDetector(
                onTap: _cycleSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_speechRate}x',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: AnimatedBuilder(
              animation: _breathCtrl,
              builder: (_, _) {
                final scale = 1.0 + sin(_breathCtrl.value * pi * 2) * 0.15;
                final floatY = sin(_breathCtrl.value * pi * 2) * 8;
                return Transform.translate(
                  offset: Offset(0, floatY),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            color.withValues(alpha: 0.3),
                            color.withValues(alpha: 0.05),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(
                              alpha:
                                  0.2 *
                                  (1 + sin(_breathCtrl.value * pi * 2) * 0.5),
                            ),
                            blurRadius: 60,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          story['emoji']?.toString() ?? '',
                          style: const TextStyle(fontSize: 64),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 800),
            child: Text(
              _currentText,
              key: ValueKey(_currentStep),
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 18,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AnimatedBuilder(
            animation: _breathCtrl,
            builder: (_, _) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(
                        alpha: 0.15 + sin(_breathCtrl.value * pi * 2) * 0.08,
                      ),
                      blurRadius: 12 + sin(_breathCtrl.value * pi * 2) * 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: tokens.panelElevated,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.all(32),
          child: PremiumButton(
            text: 'Stop & Sleep',
            icon: Icons.stop,
            isSecondary: true,
            onPressed: _stopStory,
            width: double.infinity,
          ),
        ),
      ],
    );
  }
}

class _StarPainter extends CustomPainter {
  final double progress;
  _StarPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final random = Random(42);

    for (int i = 0; i < 40; i++) {
      final x = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final yOffset = sin((progress * 2 * pi) + i * 0.5) * 15;
      final y = baseY + yOffset;
      final starSize = 1.0 + random.nextDouble() * 2.0;
      final opacity = (0.2 + sin((progress * 2 * pi) + i) * 0.15).clamp(
        0.0,
        0.5,
      );

      paint.color = Colors.white.withValues(alpha: opacity);
      canvas.drawCircle(Offset(x, y), starSize, paint);
    }
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
