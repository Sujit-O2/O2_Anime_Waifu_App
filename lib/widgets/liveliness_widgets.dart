import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// EmotionBubbleTheme
///
/// Maps an emotion keyword detected in a message to a visual theme:
/// glow color, border accent, entrance animation curve, and subtle bg tint.
/// Used by _buildBubble to make every AI message feel emotionally unique.
/// ─────────────────────────────────────────────────────────────────────────────
class EmotionBubbleTheme {
  final Color glowColor;
  final Color borderColor;
  final Color bgTint;
  final Curve entranceCurve;
  final String emoji;

  const EmotionBubbleTheme({
    required this.glowColor,
    required this.borderColor,
    required this.bgTint,
    required this.entranceCurve,
    required this.emoji,
  });

  static EmotionBubbleTheme detect(String text, AppDesignTokens tokens) {
    final t = text.toLowerCase();
    if (_any(t, [
      'love',
      'adore',
      'cherish',
      'miss you',
      'i love',
      'heart',
      '❤',
      '💕',
      '💗',
      'kisses',
    ])) {
      return EmotionBubbleTheme(
        glowColor: tokens.glowColor,
        borderColor: AppPalette.cFFFF6EB4,
        bgTint: AppPalette.c18FF4FA8,
        entranceCurve: Curves.elasticOut,
        emoji: '💕',
      );
    }
    if (_any(t, [
      'haha',
      'lol',
      'funny',
      'laugh',
      'lmao',
      '😂',
      '🤣',
      'hilarious',
      'joke',
      'tease',
    ])) {
      return _amused;
    }
    if (_any(t, [
      'sad',
      'cry',
      'sorry',
      'hurt',
      'lonely',
      'miss',
      'broken',
      '😢',
      '😭',
      'depressed',
    ])) {
      return _sad;
    }
    if (_any(t, [
      'angry',
      'mad',
      'upset',
      'hate',
      'jealous',
      'possessive',
      '😠',
      '😤',
      'frustrated',
    ])) {
      return _angry;
    }
    if (_any(t, [
      'wow',
      'amazing',
      'excited',
      'yay',
      'incredible',
      '🎉',
      '✨',
      'awesome',
      'fantastic',
    ])) {
      return EmotionBubbleTheme(
        glowColor: tokens.tertiary,
        borderColor: AppPalette.cFFD070FF,
        bgTint: AppPalette.c14BB52FF,
        entranceCurve: Curves.easeOutBack,
        emoji: '✨',
      );
    }
    if (_any(t, [
      'shy',
      'blush',
      '>///<',
      'embarrassed',
      'flustered',
      'b-baka',
      'uwu',
    ])) {
      return _shy;
    }
    if (_any(t, [
      'thank',
      'grateful',
      'appreciate',
      'blessed',
      'thankful',
      '🙏',
      '💝',
      'kind',
      'sweet of you',
    ])) {
      return _grateful;
    }
    if (_any(t, [
      'night',
      'sleep',
      'tired',
      'dream',
      'rest',
      'sleepy',
      '🌙',
      '💤',
      'good night',
    ])) {
      return _sleepy;
    }
    if (_any(t, [
      'flirt',
      'darling',
      WaifuProfiles.currentPetName,
      'kiss',
      'wink',
      '😘',
      '😏',
      'naughty',
      'tease',
      'seduc',
    ])) {
      return EmotionBubbleTheme(
        glowColor: tokens.glowColor,
        borderColor: AppPalette.cFFFF69B4,
        bgTint: AppPalette.c18FF4FA8,
        entranceCurve: Curves.easeOutBack,
        emoji: '😘',
      );
    }
    if (_any(t, [
      'curious',
      'wonder',
      'hmm',
      'interesting',
      'what if',
      '🤔',
      'think',
      'ponder',
    ])) {
      return _curious;
    }
    return _neutral;
  }

  static bool _any(String t, List<String> kw) => kw.any((k) => t.contains(k));

  static const _amused = EmotionBubbleTheme(
    glowColor: AppPalette.cFFFFD700,
    borderColor: AppPalette.cFFFFE54C,
    bgTint: AppPalette.c14FFD700,
    entranceCurve: Curves.bounceOut,
    emoji: '😂',
  );
  static const _sad = EmotionBubbleTheme(
    glowColor: AppPalette.cFF79C0FF,
    borderColor: AppPalette.cFF56A6FF,
    bgTint: AppPalette.c1279C0FF,
    entranceCurve: Curves.easeInOutSine,
    emoji: '🥹',
  );
  static const _angry = EmotionBubbleTheme(
    glowColor: AppPalette.cFFFF6B35,
    borderColor: AppPalette.cFFFF4500,
    bgTint: AppPalette.c14FF6B35,
    entranceCurve: Curves.easeInBack,
    emoji: '😤',
  );
  static const _shy = EmotionBubbleTheme(
    glowColor: AppPalette.cFFFF9EB0,
    borderColor: AppPalette.cFFFFB6C1,
    bgTint: AppPalette.c12FF9EB0,
    entranceCurve: Curves.easeOutQuart,
    emoji: '🥺',
  );
  static const _grateful = EmotionBubbleTheme(
    glowColor: AppPalette.cFFFFD166,
    borderColor: AppPalette.cFFFFE08A,
    bgTint: AppPalette.c14FFD166,
    entranceCurve: Curves.easeOutQuart,
    emoji: '💝',
  );
  static const _sleepy = EmotionBubbleTheme(
    glowColor: AppPalette.cFF607D8B,
    borderColor: AppPalette.cFF78909C,
    bgTint: AppPalette.c10607D8B,
    entranceCurve: Curves.easeInOutQuad,
    emoji: '🌙',
  );
  static const _curious = EmotionBubbleTheme(
    glowColor: AppPalette.cFF7B68EE,
    borderColor: AppPalette.cFF9370DB,
    bgTint: AppPalette.c147B68EE,
    entranceCurve: Curves.easeOutQuart,
    emoji: '🤔',
  );
  static const _neutral = EmotionBubbleTheme(
    glowColor: AppPalette.c00000000,
    borderColor: AppPalette.c00000000,
    bgTint: AppPalette.c00000000,
    entranceCurve: Curves.easeOut,
    emoji: '',
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// EmotionBubbleWrapper
///
/// Wraps any chat bubble with emotion-driven entrance animation + glow.
/// Use for AI messages only.
/// ─────────────────────────────────────────────────────────────────────────────
class EmotionBubbleWrapper extends StatefulWidget {
  final Widget child;
  final EmotionBubbleTheme theme;
  final bool isAi;

  const EmotionBubbleWrapper({
    super.key,
    required this.child,
    required this.theme,
    this.isAi = true,
  });

  @override
  State<EmotionBubbleWrapper> createState() => _EmotionBubbleWrapperState();
}

class _EmotionBubbleWrapperState extends State<EmotionBubbleWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _scaleAnim = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: widget.theme.entranceCurve),
    );
    _fadeAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(
      begin: widget.isAi ? const Offset(-0.08, 0) : const Offset(0.08, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasGlow = widget.isAi && widget.theme.glowColor.alpha > 0;
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: ScaleTransition(
          scale: _scaleAnim,
          alignment: widget.isAi ? Alignment.centerLeft : Alignment.centerRight,
          child: hasGlow
              ? Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: widget.theme.glowColor.withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: widget.child,
                )
              : widget.child,
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// MoodGradientBackground
///
/// Animated gradient that shifts color based on current WaifuMood.
/// Wrap the Scaffold body with this for live mood-driven backgrounds.
/// ─────────────────────────────────────────────────────────────────────────────
class MoodGradientBackground extends StatefulWidget {
  final String moodLabel;
  final Widget child;

  const MoodGradientBackground({
    super.key,
    required this.moodLabel,
    required this.child,
  });

  @override
  State<MoodGradientBackground> createState() => _MoodGradientBackgroundState();
}

class _MoodGradientBackgroundState extends State<MoodGradientBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  List<Color> _prevColors = [];
  List<Color> _nextColors = [];

  List<Color> _colorsForMood(String label, AppDesignTokens tokens) {
    final l = label.toLowerCase();
    if (l.contains('happy')) {
      return [AppPalette.cFF1A0A1E, AppPalette.cFF2D0A24, AppPalette.cFF1A0A1E];
    }
    if (l.contains('playful')) {
      return [AppPalette.cFF1A0D00, AppPalette.cFF2A1500, AppPalette.cFF0D0A00];
    }
    if (l.contains('clingy')) {
      return [AppPalette.cFF1E0015, AppPalette.cFF3A0030, AppPalette.cFF1A0015];
    }
    if (l.contains('jealous')) {
      return [AppPalette.cFF1A0800, AppPalette.cFF2A1000, AppPalette.cFF150600];
    }
    if (l.contains('cold')) {
      return [AppPalette.cFF001629, AppPalette.cFF00203D, AppPalette.cFF001020];
    }
    if (l.contains('guarded')) {
      return [AppPalette.cFF120020, AppPalette.cFF1E0035, AppPalette.cFF0E0018];
    }
    if (l.contains('sad')) {
      return [AppPalette.cFF080E1A, AppPalette.cFF0F1628, AppPalette.cFF060A14];
    }
    if (l.contains('sleepy')) {
      return [AppPalette.cFF050810, AppPalette.cFF0A0E1B, AppPalette.cFF040609];
    }
    if (l.contains('flirty') || l.contains('romantic')) {
      return [AppPalette.cFF1A0515, AppPalette.cFF2D0820, AppPalette.cFF1A0515];
    }
    if (l.contains('excited') || l.contains('energetic')) {
      return [AppPalette.cFF1A0A2E, AppPalette.cFF2D0F3E, tokens.panelMuted];
    }
    return [AppPalette.cFF0D0D19, AppPalette.cFF16161E, AppPalette.cFF0D0D19];
  }

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prevColors.isEmpty) {
      final tokens = context.appTokens;
      _prevColors = _colorsForMood(widget.moodLabel, tokens);
      _nextColors = _prevColors;
    }
  }

  @override
  void didUpdateWidget(MoodGradientBackground old) {
    super.didUpdateWidget(old);
    if (old.moodLabel != widget.moodLabel) {
      _prevColors = _currentColors;
      final tokens = context.appTokens;
      _nextColors = _colorsForMood(widget.moodLabel, tokens);
      _ctrl.forward(from: 0);
    }
  }

  List<Color> get _currentColors {
    final t = _anim.value;
    return List.generate(_prevColors.length, (i) {
      return Color.lerp(_prevColors[i], _nextColors[i], t) ?? _nextColors[i];
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (ctx, child) {
        final colors = _currentColors;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// ParticleOverlay
///
/// Floating heart/star particles that rise from the bottom on emotional messages.
/// Trigger with ParticleOverlayController.trigger(context, emotion).
/// ─────────────────────────────────────────────────────────────────────────────
class _Particle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double opacity;
  double rotation;
  double rotationSpeed;
  String emoji;
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.opacity,
    required this.rotation,
    required this.rotationSpeed,
    required this.emoji,
  });
}

class ParticleOverlay extends StatefulWidget {
  const ParticleOverlay({super.key});
  @override
  State<ParticleOverlay> createState() => ParticleOverlayState();
}

class ParticleOverlayState extends State<ParticleOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<_Particle> _particles = [];
  final _rand = math.Random();
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    // #220: the controller is only used as a frame ticker (its value is never
    // read), so a short 5s loop is enough — a 60s duration kept a very
    // long-lived animation registered with the scheduler.
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addListener(_tick);
  }

  void trigger(String emotion) {
    final emojis = _emojisFor(emotion);
    final numParticles = 5 + _rand.nextInt(4);
    setState(() {
      for (int i = 0; i < numParticles; i++) {
        _particles.add(
          _Particle(
            x: 0.15 + _rand.nextDouble() * 0.7,
            y: 1.05,
            vx: (_rand.nextDouble() - 0.5) * 0.003,
            vy: -(0.0018 + _rand.nextDouble() * 0.0025),
            size: 10 + _rand.nextDouble() * 7,
            opacity: 0.2 + _rand.nextDouble() * 0.2,
            rotation: _rand.nextDouble() * 6.28,
            rotationSpeed: (_rand.nextDouble() - 0.5) * 0.02,
            emoji: emojis[_rand.nextInt(emojis.length)],
          ),
        );
      }
    });
    // Start animation loop only when we have particles
    if (!_isAnimating) {
      _isAnimating = true;
      _ctrl.repeat();
    }
    HapticGate.run(HapticFeedback.lightImpact);
  }

  static List<String> _emojisFor(String emotion) {
    switch (emotion) {
      case 'love':
        return ['❤️', '💕', '💗', '💖', '✨'];
      case 'amused':
        return ['😂', '⭐', '✨', '🌟', '💫'];
      case 'excited':
        return ['🎉', '✨', '🌟', '💫', '🎊'];
      case 'sad':
        return ['🥹', '💙', '🌊', '💧', '🫶'];
      case 'love_sent':
        return ['💌', '💕', '❤️', '🌸', '💗'];
      case 'flirty':
        return ['😘', '💋', '💕', '💗', '✨'];
      case 'curious':
        return ['🔮', '✨', '💫', '🌟', '⭐'];
      case 'shy':
        return ['🌸', '💕', '🥺', '✨', '💗'];
      default:
        return ['✨', '💫', '⭐', '🌟', '💖'];
    }
  }

  void _tick() {
    if (_particles.isEmpty) {
      // Stop animation when idle — zero CPU cost
      if (_isAnimating) {
        _ctrl.stop();
        _isAnimating = false;
      }
      return;
    }
    setState(() {
      for (final p in _particles) {
        p.x += p.vx;
        p.y += p.vy;
        p.opacity -= 0.004;
        p.rotation += p.rotationSpeed;
        p.vy -= 0.00002; // gentle upward acceleration
        // Smooth sinusoidal sway instead of random noise
        p.vx += math.sin(p.y * 12) * 0.00002;
      }
      _particles.removeWhere((p) => p.opacity <= 0 || p.y < -0.1);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_particles.isEmpty) return const SizedBox.shrink();
    final size = MediaQuery.sizeOf(context);
    return RepaintBoundary(
      child: IgnorePointer(
        child: Stack(
          children: _particles.map((p) {
            // AQ70: each particle gets its own RepaintBoundary and a cached
            // TextStyle. Previously every particle rebuilt its TextStyle and
            // dirtied the shared overlay layer, so one moving emoji repainted
            // all of them.
            return Positioned(
              left: p.x * size.width - p.size / 2,
              top: p.y * size.height - p.size / 2,
              child: RepaintBoundary(
                child: Opacity(
                  opacity: p.opacity.clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: p.rotation,
                    child: Text(p.emoji, style: _styleFor(p.size)),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// Memoised emoji styles keyed by font size (AQ70).
  ///
  /// `TextStyle` equality is structural, so identical sizes share one instance
  /// and the [Text] element can skip relayout when only the transform changes.
  final Map<int, TextStyle> _styleCache = {};

  TextStyle _styleFor(double size) {
    final key = size.round();
    return _styleCache.putIfAbsent(key, () => TextStyle(fontSize: size));
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// EnhancedTypingIndicator
///
/// Replaces the basic 3-dot indicator with mood-aware animated expression.
/// Shows blushing avatar + variable-speed dots based on current mood.
/// ─────────────────────────────────────────────────────────────────────────────
class EnhancedTypingIndicator extends StatefulWidget {
  final String moodLabel;
  final VoidCallback? onStop;
  final ImageProvider? avatarProvider;
  final bool isStreaming;
  final String? caption;

  const EnhancedTypingIndicator({
    super.key,
    required this.moodLabel,
    this.onStop,
    this.avatarProvider,
    this.isStreaming = false,
    this.caption,
  });

  @override
  State<EnhancedTypingIndicator> createState() =>
      _EnhancedTypingIndicatorState();
}

class _EnhancedTypingIndicatorState extends State<EnhancedTypingIndicator>
    with SingleTickerProviderStateMixin {
  static const _maxCaptionChars = 48;

  late final AnimationController _dotCtrl;
  late final List<Animation<double>> _dotAnims;

  static int _speedMs(String mood) {
    final l = mood.toLowerCase();
    if (l.contains('excited') || l.contains('playful')) return 220;
    if (l.contains('happy')) return 300;
    if (l.contains('sad') || l.contains('sleepy')) return 600;
    if (l.contains('cold') || l.contains('guarded')) return 500;
    return 380;
  }

  Color _dotColor(String mood, AppDesignTokens tokens) {
    final l = mood.toLowerCase();
    if (l.contains('jealous')) return AppPalette.cFFFF6B35;
    if (l.contains('cold')) return AppPalette.cFF79C0FF;
    if (l.contains('sad')) return AppPalette.cFF79C0FF;
    if (l.contains('guarded')) return tokens.tertiary;
    if (l.contains('clingy')) return tokens.glowColor;
    if (l.contains('playful')) return AppPalette.cFFFFD700;
    return tokens.glowColor;
  }

  static String _moodText(String mood) {
    final l = mood.toLowerCase();
    if (l.contains('sad')) return 'thinking slowly...';
    if (l.contains('sleepy')) return 'yawning...';
    if (l.contains('excited')) return 'typing fast!!';
    if (l.contains('jealous')) return 'hmph...';
    if (l.contains('cold')) return '...';
    if (l.contains('playful')) return 'teehee~';
    if (l.contains('clingy')) return 'thinking of you~';
    return 'typing...';
  }

  @override
  void initState() {
    super.initState();
    _dotCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _speedMs(widget.moodLabel) * 3),
    );
    _dotAnims = List.generate(3, (i) {
      final start = i * 0.2;
      final end = (start + 0.6).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.35, end: 1.0).animate(
        CurvedAnimation(
          parent: _dotCtrl,
          curve: Interval(start, end, curve: Curves.easeInOutSine),
        ),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final tickersEnabled = TickerMode.of(context);
    if (reduceMotion || !tickersEnabled) {
      _dotCtrl.stop();
    } else if (!_dotCtrl.isAnimating) {
      _dotCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(EnhancedTypingIndicator old) {
    super.didUpdateWidget(old);
    if (old.moodLabel != widget.moodLabel) {
      _dotCtrl.duration = Duration(
        milliseconds: _speedMs(widget.moodLabel) * 3,
      );
    }
  }

  @override
  void dispose() {
    _dotCtrl.dispose();
    super.dispose();
  }

  String get _captionText {
    final raw = widget.caption;
    if (raw != null && raw.trim().isNotEmpty) {
      final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (text.length > _maxCaptionChars) {
        return '${text.substring(0, _maxCaptionChars)}…';
      }
      return text;
    }
    if (widget.isStreaming) return 'writing response...';
    return _moodText(widget.moodLabel);
  }

  Widget _buildAvatar(Color dotColor, bool reduceMotion) {
    final provider = widget.avatarProvider;
    if (provider == null) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: dotColor.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.82, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        width: 26,
        height: 26,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: dotColor.withValues(alpha: 0.35), width: 1),
        ),
        child: Image(
          image: provider,
          width: 26,
          height: 26,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.low,
          errorBuilder: (_, _, _) => Icon(
            Icons.favorite,
            size: 14,
            color: dotColor.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final dotColor = _dotColor(widget.moodLabel, tokens);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final captionText = _captionText;
    return RepaintBoundary(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dotColor.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAvatar(dotColor, reduceMotion),
              const SizedBox(width: 8),
              ...List.generate(
                3,
                (i) => AnimatedBuilder(
                  animation: _dotAnims[i],
                  builder: (_, _) => Opacity(
                    opacity: reduceMotion ? 0.7 : _dotAnims[i].value,
                    child: Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    captionText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.white54,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
              if (widget.onStop != null) ...[
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: 'Stop generating reply',
                  child: GestureDetector(
                    onTap: () {
                      HapticGate.run(HapticFeedback.selectionClick);
                      widget.onStop!.call();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: dotColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: dotColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.stop_rounded, size: 10, color: dotColor),
                          const SizedBox(width: 4),
                          Text(
                            'STOP',
                            style: GoogleFonts.outfit(
                              color: dotColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// AnimatedStreakBadge
///
/// Shows the current daily streak count. Animates on increment.
///
/// #219: renamed from `StreakBadge` to avoid clashing with the static
/// `StreakBadge` in `premium_ui_kit.dart`.
/// ─────────────────────────────────────────────────────────────────────────────
class AnimatedStreakBadge extends StatefulWidget {
  final int streak;
  const AnimatedStreakBadge({super.key, required this.streak});
  @override
  State<AnimatedStreakBadge> createState() => _AnimatedStreakBadgeState();
}

class _AnimatedStreakBadgeState extends State<AnimatedStreakBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 60),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(AnimatedStreakBadge old) {
    super.didUpdateWidget(old);
    if (old.streak != widget.streak) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isHot = widget.streak >= 7;
    return ScaleTransition(
      scale: _scaleAnim,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isHot
                ? [AppPalette.cFFFF6B35, tokens.glowColor]
                : [AppPalette.cFFFF5252, AppPalette.cFFD50000],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (isHot ? tokens.glowColor : AppPalette.cFFFF5252)
                  .withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isHot ? '🔥' : '⚡', style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 4),
            Text(
              '${widget.streak}d',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// MessageReactionBar
///
/// Shows emoji reaction options on long-press of an AI message.
/// ─────────────────────────────────────────────────────────────────────────────
class MessageReactionBar extends StatefulWidget {
  final Function(String emoji) onReact;
  const MessageReactionBar({super.key, required this.onReact});

  static const _reactions = ['❤️', '😂', '😢', '✨', '🔥', '😤'];

  @override
  State<MessageReactionBar> createState() => _MessageReactionBarState();
}

class _MessageReactionBarState extends State<MessageReactionBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AppPalette.cFF1E1E2E,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(MessageReactionBar._reactions.length, (i) {
            final emoji = MessageReactionBar._reactions[i];
            // Staggered entrance: each emoji pops in 60ms apart
            final delay = i * 0.1;
            final progress = ((_ctrl.value - delay) / (1 - delay)).clamp(
              0.0,
              1.0,
            );
            final scale = Curves.elasticOut.transform(progress);
            return GestureDetector(
              onTap: () {
                HapticGate.run(HapticFeedback.mediumImpact);
                widget.onReact(emoji);
                if (!mounted) return;
                Navigator.pop(context);
              },
              child: Transform.scale(
                scale: scale,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 22)),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// ─────────────────────────────────────────────────────────────────────────────
/// ─────────────────────────────────────────────────────────────────────────────
/// EmotionStickerBar
///
/// Shows 3 contextual sticker-style emoji chips after detecting emotion.
/// ─────────────────────────────────────────────────────────────────────────────
class EmotionStickerBar extends StatefulWidget {
  final String emotion;
  final Function(String sticker) onSend;

  const EmotionStickerBar({
    super.key,
    required this.emotion,
    required this.onSend,
  });

  static List<String> stickersFor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'love':
        return ['💕 Sending love', '🥰 I love you too~', '💗 Awww~'];
      case 'sad':
        return ['🥺 It\'s okay...', '🤗 I\'m here for you', '💙 Don\'t cry~'];
      case 'amused':
        return ['😂 LOL!', '🤣 Stop it~', '😝 You\'re funny!'];
      case 'excited':
        return ['🎉 Yay!!', '✨ Amazing!!', '🔥 Let\'s go!!'];
      case 'angry':
        return ['😌 Calm down~', '🫂 I get it', '🙏 Sorry~'];
      case 'flirty':
        return [
          '😘 Kiss back~',
          '😏 Oh really?',
          '💋 ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~',
        ];
      case 'curious':
        return ['🤔 Tell me more', '💡 Interesting!', '🔍 Go on~'];
      case 'shy':
        return ['🥺 So cute~', '💕 Adorable!', '🫣 Don\'t hide~'];
      default:
        return ['💬 Tell me more', '🤔 Interesting!', '💕 Aww~'];
    }
  }

  @override
  State<EmotionStickerBar> createState() => _EmotionStickerBarState();
}

class _EmotionStickerBarState extends State<EmotionStickerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stickers = EmotionStickerBar.stickersFor(widget.emotion);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(stickers.length, (i) {
            final s = stickers[i];
            // Staggered slide-in from right
            final delay = i * 0.2;
            final progress = ((_ctrl.value - delay) / (1 - delay)).clamp(
              0.0,
              1.0,
            );
            final slide = Curves.easeOutCubic.transform(progress);
            final opacity = progress;
            return Transform.translate(
              offset: Offset(20 * (1 - slide), 0),
              child: Opacity(
                opacity: opacity,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _StickerChip(
                    label: s,
                    onTap: () {
                      HapticGate.run(HapticFeedback.lightImpact);
                      widget.onSend(s);
                    },
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Individual sticker chip with press-scale feedback
class _StickerChip extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _StickerChip({required this.label, required this.onTap});
  @override
  State<_StickerChip> createState() => _StickerChipState();
}

class _StickerChipState extends State<_StickerChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
