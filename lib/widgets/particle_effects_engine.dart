import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// UNIFIED PARTICLE EFFECTS ENGINE — v1.0
///
/// Drop-in particle overlay for any screen. Supports 10+ visual presets,
/// touch-reactive physics, and automatic performance scaling.
///
/// Usage:
///   ParticleEffects(
///     preset: ParticlePreset.sakura,
///     child: YourScreen(),
///   )
/// ═══════════════════════════════════════════════════════════════════════════

/// Available particle presets — each has unique visual style & physics.
enum ParticlePreset {
  sakura, // 🌸 Drifting cherry blossom petals
  fireflies, // ✨ Warm glowing fireflies at night
  snow, // ❄️ Gentle snowfall with drift
  embers, // 🔥 Rising fire embers / sparks
  neon, // 💜 Cyberpunk neon dots
  cosmic, // 🌌 Deep-space cosmic dust
  rain, // 🌧️ Soft rain streaks
  bubbles, // 🫧 Rising translucent bubbles
  petals, // 🌷 Rose petals falling
  starfield, // ⭐ Twinkling star field
}

/// Main widget — wraps any child with a particle overlay.
class ParticleEffects extends StatefulWidget {
  final Widget child;
  final ParticlePreset preset;
  final int? particleCount; // null = use preset default
  final Color? colorOverride; // null = use preset color
  final bool interactive; // touch-reactive? (default true)
  final bool performanceAware; // scale with battery? (default true)
  final double opacity; // overall opacity (0.0-1.0)

  const ParticleEffects({
    super.key,
    required this.child,
    this.preset = ParticlePreset.sakura,
    this.particleCount,
    this.colorOverride,
    this.interactive = true,
    this.performanceAware = true,
    this.opacity = 1.0,
  });

  @override
  State<ParticleEffects> createState() => _ParticleEffectsState();
}

class _ParticleEffectsState extends State<ParticleEffects>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Particle> _particles;
  Offset? _touchPoint;
  final _rng = math.Random();
  Size _lastSize = Size.zero;

  // Performance-aware particle count
  int _effectiveCount(ParticleConfig config) {
    final count = widget.particleCount;
    if (count != null) return count;
    if (widget.performanceAware) {
      final perf = AdaptivePerformanceEngine();
      return (config.defaultCount * (perf.particleCount / 40)).round().clamp(
        3,
        config.defaultCount,
      );
    }
    return config.defaultCount;
  }

  @override
  void initState() {
    super.initState();
    final config = _configs[widget.preset] ?? _configs.values.first;
    _particles = [];
    _ctrl =
        AnimationController(
            vsync: this,
            duration: Duration(milliseconds: config.frameDuration),
          )
          ..addListener(_tick)
          ..repeat();
  }

  @override
  void didUpdateWidget(ParticleEffects old) {
    super.didUpdateWidget(old);
    if (old.preset != widget.preset) {
      final config = _configs[widget.preset] ?? _configs.values.first;
      _regenerateParticles(config);
    }
  }

  void _regenerateParticles(ParticleConfig config) {
    final count = _effectiveCount(config);
    _particles = List.generate(count, (_) => _spawnParticle(config));
  }

  _Particle _spawnParticle(ParticleConfig config) {
    final w = _lastSize.width;
    final h = _lastSize.height;
    if (w <= 0 || h <= 0) {
      return _Particle.placeholder();
    }

    final x = _rng.nextDouble() * w;
    final y = config.startsAtTop
        ? -10.0 - _rng.nextDouble() * 40
        : _rng.nextDouble() * h;

    return _Particle(
      x: x,
      y: y,
      vx: 0,
      vy: 0,
      size:
          config.minSize +
          _rng.nextDouble() * (config.maxSize - config.minSize),
      opacity:
          config.minOpacity +
          _rng.nextDouble() * (config.maxOpacity - config.minOpacity),
      rotation: _rng.nextDouble() * math.pi * 2,
      rotationSpeed:
          (config.rotationSpeed * 0.5 +
          _rng.nextDouble() * config.rotationSpeed),
      life: 0.0,
      maxLife: config.lifetime + _rng.nextDouble() * config.lifetimeVariance,
      wobblePhase: _rng.nextDouble() * math.pi * 2,
      wobbleSpeed: config.wobbleSpeed,
      wobbleAmplitude: config.wobbleAmplitude,
      hue: _rng.nextDouble() * 360,
    );
  }

  void _tick() {
    if (_lastSize.width <= 0 || _lastSize.height <= 0) return;

    final config = _configs[widget.preset] ?? _configs.values.first;
    if (_particles.isEmpty) _regenerateParticles(config);

    final dt = config.speed;
    final w = _lastSize.width;
    final h = _lastSize.height;

    for (int i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      p.life += dt;

      // Wobble (sine-based drift)
      p.wobblePhase += p.wobbleSpeed * dt;
      final wobbleX = math.sin(p.wobblePhase) * p.wobbleAmplitude;

      // Apply type-specific velocity
      double tvx = config.baseVx + wobbleX;
      double tvy = config.baseVy;

      // Type-specific behaviors
      switch (widget.preset) {
        case ParticlePreset.sakura:
        case ParticlePreset.petals:
          tvy = config.baseVy + math.sin(p.wobblePhase * 0.7) * 0.3;
          tvx = wobbleX * 1.5;
          break;
        case ParticlePreset.fireflies:
          tvx = math.sin(p.wobblePhase * 1.3 + p.hue) * 0.8;
          tvy = math.cos(p.wobblePhase * 0.9 + p.hue) * 0.6;
          p.opacity =
              config.minOpacity +
              (config.maxOpacity - config.minOpacity) *
                  (0.5 + 0.5 * math.sin(p.life * 3.0 + p.hue));
          break;
        case ParticlePreset.snow:
          tvx = wobbleX * 0.5;
          tvy = config.baseVy + math.sin(p.wobblePhase * 0.5) * 0.2;
          break;
        case ParticlePreset.embers:
          tvy = config.baseVy - math.sin(p.life * 2) * 0.5;
          p.opacity =
              config.minOpacity +
              (config.maxOpacity - config.minOpacity) *
                  (0.5 + 0.5 * math.sin(p.life * 4.0));
          break;
        case ParticlePreset.neon:
          p.opacity =
              config.minOpacity +
              (config.maxOpacity - config.minOpacity) *
                  (0.5 + 0.5 * math.sin(p.life * 2.5 + p.hue));
          break;
        case ParticlePreset.cosmic:
          p.opacity =
              config.minOpacity +
              (config.maxOpacity - config.minOpacity) *
                  (0.5 + 0.5 * math.sin(p.life * 1.5 + p.hue));
          tvx *= 0.3;
          tvy *= 0.3;
          break;
        case ParticlePreset.starfield:
          tvx = 0;
          tvy = 0;
          p.opacity =
              config.minOpacity +
              (config.maxOpacity - config.minOpacity) *
                  (0.5 + 0.5 * math.sin(p.life * 2.0 + p.hue * 3));
          break;
        case ParticlePreset.rain:
          tvy = config.baseVy;
          tvx = config.baseVx + 0.5;
          break;
        case ParticlePreset.bubbles:
          tvy = config.baseVy + math.sin(p.wobblePhase) * 0.3;
          break;
      }

      // Touch interaction — repel particles from touch point
      final touch = _touchPoint;
      if (widget.interactive && touch != null) {
        final dx = p.x - touch.dx;
        final dy = p.y - touch.dy;
        final distSq = dx * dx + dy * dy;
        final dist = math.sqrt(distSq);
        if (dist < 120 && dist > 0.1) {
          final force = (120 - dist) / 120;
          tvx += (dx / dist) * force * 3.0;
          tvy += (dy / dist) * force * 3.0;
        }
      }

      // Smooth velocity towards target
      p.vx = _lerp(p.vx, tvx, 0.08);
      p.vy = _lerp(p.vy, tvy, 0.08);

      p.x += p.vx;
      p.y += p.vy;
      p.rotation += p.rotationSpeed * dt;

      // Respawn when off-screen or expired
      if (p.y > h + 30 ||
          p.y < -60 ||
          p.x < -40 ||
          p.x > w + 40 ||
          p.life > p.maxLife) {
        _particles[i] = _spawnParticle(config);
      }
    }

    // AnimatedBuilder already rebuilds CustomPaint on every _ctrl tick,
    // so no extra setState is needed here.
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        if (w > 0 && h > 0 && (_lastSize.width <= 0 || _lastSize.height <= 0)) {
          _lastSize = Size(w, h);
          final config = _configs[widget.preset] ?? _configs.values.first;
          _regenerateParticles(config);
        }

        final color =
            widget.colorOverride ?? _configs[widget.preset]?.defaultColor ?? AppPalette.cFFFF69B4;

        return Semantics(
          label: 'Particle effects: ${widget.preset.name}',
          container: true,
          child: GestureDetector(
            onPanUpdate: widget.interactive
                ? (d) => setState(() => _touchPoint = d.localPosition)
                : null,
            onPanEnd: widget.interactive
                ? (_) => setState(() => _touchPoint = null)
                : null,
            onTapUp: widget.interactive
                ? (d) => setState(() => _touchPoint = d.localPosition)
                : null,
            onTapCancel: widget.interactive
                ? () => setState(() => _touchPoint = null)
                : null,
            child: Stack(
              children: [
                widget.child,
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: widget.opacity,
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _ctrl,
                          builder: (_, _) => CustomPaint(
                            painter: _ParticleEffectsPainter(
                              particles: _particles,
                              color: color,
                              preset: widget.preset,
                              animValue: _ctrl.value,
                            ),
                            size: Size.infinite,
                            isComplex: true,
                            willChange: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PRESET CONFIGURATIONS
// ═══════════════════════════════════════════════════════════════════════════

class ParticleConfig {
  final int defaultCount;
  final Color defaultColor;
  final double baseVx;
  final double baseVy;
  final double minSize;
  final double maxSize;
  final double minOpacity;
  final double maxOpacity;
  final double speed;
  final double wobbleSpeed;
  final double wobbleAmplitude;
  final double rotationSpeed;
  final double lifetime;
  final double lifetimeVariance;
  final bool startsAtTop;
  final int frameDuration;

  const ParticleConfig({
    required this.defaultCount,
    required this.defaultColor,
    this.baseVx = 0,
    this.baseVy = 0.5,
    this.minSize = 2,
    this.maxSize = 6,
    this.minOpacity = 0.3,
    this.maxOpacity = 0.8,
    this.speed = 1.0,
    this.wobbleSpeed = 0.02,
    this.wobbleAmplitude = 0.5,
    this.rotationSpeed = 0.02,
    this.lifetime = 200,
    this.lifetimeVariance = 100,
    this.startsAtTop = true,
    this.frameDuration = 16,
  });
}

const Map<ParticlePreset, ParticleConfig> _configs = {
  ParticlePreset.sakura: ParticleConfig(
    defaultCount: 18,
    defaultColor: AppPalette.cFFFFB7C5,
    baseVy: 0.6,
    baseVx: 0.15,
    minSize: 8,
    maxSize: 16,
    minOpacity: 0.4,
    maxOpacity: 0.85,
    speed: 0.8,
    wobbleSpeed: 0.015,
    wobbleAmplitude: 1.2,
    rotationSpeed: 0.03,
    lifetime: 300,
    lifetimeVariance: 150,
    startsAtTop: true,
  ),
  ParticlePreset.fireflies: ParticleConfig(
    defaultCount: 20,
    defaultColor: AppPalette.cFFFFE082,
    baseVy: 0,
    baseVx: 0,
    minSize: 3,
    maxSize: 7,
    minOpacity: 0.2,
    maxOpacity: 1.0,
    speed: 0.6,
    wobbleSpeed: 0.025,
    wobbleAmplitude: 0.6,
    rotationSpeed: 0,
    lifetime: 400,
    lifetimeVariance: 200,
    startsAtTop: false,
  ),
  ParticlePreset.snow: ParticleConfig(
    defaultCount: 25,
    defaultColor: AppPalette.cFFE8EAF6,
    baseVy: 0.8,
    baseVx: 0.1,
    minSize: 2,
    maxSize: 5,
    minOpacity: 0.3,
    maxOpacity: 0.7,
    speed: 0.7,
    wobbleSpeed: 0.012,
    wobbleAmplitude: 0.8,
    rotationSpeed: 0,
    lifetime: 350,
    lifetimeVariance: 100,
    startsAtTop: true,
  ),
  ParticlePreset.embers: ParticleConfig(
    defaultCount: 22,
    defaultColor: AppPalette.cFFFF6F00,
    baseVy: -0.9,
    baseVx: 0.05,
    minSize: 1.5,
    maxSize: 4,
    minOpacity: 0.4,
    maxOpacity: 1.0,
    speed: 1.0,
    wobbleSpeed: 0.03,
    wobbleAmplitude: 1.0,
    rotationSpeed: 0,
    lifetime: 250,
    lifetimeVariance: 120,
    startsAtTop: false,
  ),
  ParticlePreset.neon: ParticleConfig(
    defaultCount: 30,
    defaultColor: AppPalette.cFFBB86FC,
    baseVy: 0.3,
    baseVx: 0.0,
    minSize: 2,
    maxSize: 5,
    minOpacity: 0.15,
    maxOpacity: 0.9,
    speed: 0.8,
    wobbleSpeed: 0.02,
    wobbleAmplitude: 0.4,
    rotationSpeed: 0,
    lifetime: 300,
    lifetimeVariance: 150,
    startsAtTop: true,
  ),
  ParticlePreset.cosmic: ParticleConfig(
    defaultCount: 35,
    defaultColor: AppPalette.cFF7C4DFF,
    baseVy: 0.05,
    baseVx: 0.0,
    minSize: 1,
    maxSize: 3,
    minOpacity: 0.1,
    maxOpacity: 0.6,
    speed: 0.5,
    wobbleSpeed: 0.008,
    wobbleAmplitude: 0.2,
    rotationSpeed: 0,
    lifetime: 500,
    lifetimeVariance: 200,
    startsAtTop: false,
  ),
  ParticlePreset.rain: ParticleConfig(
    defaultCount: 30,
    defaultColor: AppPalette.cFF81D4FA,
    baseVy: 3.5,
    baseVx: 0.5,
    minSize: 1,
    maxSize: 2,
    minOpacity: 0.15,
    maxOpacity: 0.45,
    speed: 1.5,
    wobbleSpeed: 0,
    wobbleAmplitude: 0,
    rotationSpeed: 0,
    lifetime: 120,
    lifetimeVariance: 40,
    startsAtTop: true,
  ),
  ParticlePreset.bubbles: ParticleConfig(
    defaultCount: 15,
    defaultColor: AppPalette.cFFB3E5FC,
    baseVy: -0.5,
    baseVx: 0.0,
    minSize: 4,
    maxSize: 12,
    minOpacity: 0.1,
    maxOpacity: 0.35,
    speed: 0.6,
    wobbleSpeed: 0.02,
    wobbleAmplitude: 0.6,
    rotationSpeed: 0,
    lifetime: 350,
    lifetimeVariance: 150,
    startsAtTop: false,
  ),
  ParticlePreset.petals: ParticleConfig(
    defaultCount: 20,
    defaultColor: AppPalette.cFFE91E63,
    baseVy: 0.7,
    baseVx: 0.2,
    minSize: 6,
    maxSize: 14,
    minOpacity: 0.35,
    maxOpacity: 0.8,
    speed: 0.9,
    wobbleSpeed: 0.018,
    wobbleAmplitude: 1.5,
    rotationSpeed: 0.04,
    lifetime: 280,
    lifetimeVariance: 120,
    startsAtTop: true,
  ),
  ParticlePreset.starfield: ParticleConfig(
    defaultCount: 40,
    defaultColor: Colors.white,
    baseVy: 0,
    baseVx: 0,
    minSize: 0.5,
    maxSize: 2.5,
    minOpacity: 0.15,
    maxOpacity: 0.85,
    speed: 0.4,
    wobbleSpeed: 0,
    wobbleAmplitude: 0,
    rotationSpeed: 0,
    lifetime: 600,
    lifetimeVariance: 300,
    startsAtTop: false,
  ),
};

// ═══════════════════════════════════════════════════════════════════════════
// PARTICLE DATA
// ═══════════════════════════════════════════════════════════════════════════

class _Particle {
  double x, y, vx, vy, size, opacity, rotation, rotationSpeed;
  double life, maxLife, wobblePhase, wobbleSpeed, wobbleAmplitude, hue;

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.opacity,
    required this.rotation,
    required this.rotationSpeed,
    required this.life,
    required this.maxLife,
    required this.wobblePhase,
    required this.wobbleSpeed,
    required this.wobbleAmplitude,
    required this.hue,
  });

  factory _Particle.placeholder() => _Particle(
    x: 0,
    y: 0,
    vx: 0,
    vy: 0,
    size: 1,
    opacity: 0,
    rotation: 0,
    rotationSpeed: 0,
    life: 0,
    maxLife: 1,
    wobblePhase: 0,
    wobbleSpeed: 0,
    wobbleAmplitude: 0,
    hue: 0,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTER
// ═══════════════════════════════════════════════════════════════════════════

class _ParticleEffectsPainter extends CustomPainter {
  final List<_Particle> particles;
  final Color color;
  final ParticlePreset preset;
  final double animValue;

  _ParticleEffectsPainter({
    required this.particles,
    required this.color,
    required this.preset,
    required this.animValue,
  });

  // #238: immutable, eagerly-built shapes. Previously these were nullable
  // mutable statics lazily filled inside paint() — shared mutable state across
  // every painter instance. The geometry never changes, so a `static final`
  // path is both cheaper than per-instance allocation and thread-safe.
  static final Path _sakuraPath = Path()
    ..moveTo(0, -1.5)
    ..cubicTo(1.2, -1.5, 1.0, 1.0, 0, 2.0)
    ..cubicTo(-1.0, 1.0, -1.2, -1.5, 0, -1.5)
    ..close();

  static final Path _petalPath = Path()
    ..moveTo(0, -2)
    ..cubicTo(1.5, -1, 1.5, 1, 0, 2)
    ..cubicTo(-1.5, 1, -1.5, -1, 0, -2)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      if (p.opacity <= 0.01) continue;

      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);

      switch (preset) {
        case ParticlePreset.sakura:
          _drawSakura(canvas, p);
          break;
        case ParticlePreset.petals:
          _drawPetal(canvas, p);
          break;
        case ParticlePreset.rain:
          _drawRain(canvas, p);
          break;
        case ParticlePreset.bubbles:
          _drawBubble(canvas, p);
          break;
        case ParticlePreset.starfield:
          _drawStar(canvas, p);
          break;
        case ParticlePreset.fireflies:
        case ParticlePreset.neon:
          _drawGlowDot(canvas, p);
          break;
        case ParticlePreset.snow:
          _drawSnow(canvas, p);
          break;
        case ParticlePreset.embers:
          _drawEmber(canvas, p);
          break;
        case ParticlePreset.cosmic:
          _drawCosmic(canvas, p);
          break;
      }

      canvas.restore();
    }
  }

  void _drawSakura(Canvas canvas, _Particle p) {
    final fadeOpacity = p.life < 30 ? (p.life / 30) : 1.0;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: p.opacity * fadeOpacity);
    canvas.save();
    canvas.scale(p.size * 0.7);
    canvas.drawPath(_sakuraPath, paint);
    canvas.restore();
  }

  void _drawPetal(Canvas canvas, _Particle p) {
    final fadeOpacity = p.life < 30 ? (p.life / 30) : 1.0;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: p.opacity * fadeOpacity);
    canvas.save();
    canvas.scale(p.size * 0.6);
    canvas.drawPath(_petalPath, paint);
    canvas.restore();
  }

  void _drawRain(Canvas canvas, _Particle p) {
    final paint = Paint()
      ..color = color.withValues(alpha: p.opacity)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 0), Offset(0, p.size * 8), paint);
  }

  void _drawBubble(Canvas canvas, _Particle p) {
    final paint = Paint()
      ..color = color.withValues(alpha: p.opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(Offset.zero, p.size, paint);
    paint
      ..color = Colors.white.withValues(alpha: p.opacity * 0.4)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(-p.size * 0.3, -p.size * 0.3),
      p.size * 0.2,
      paint,
    );
  }

  void _drawStar(Canvas canvas, _Particle p) {
    final paint = Paint();
    final twinkle = 0.5 + 0.5 * math.sin(p.life * 3.0 + p.hue * 5);
    final r = p.size * (0.6 + twinkle * 0.4);
    paint.color = color.withValues(alpha: p.opacity * (0.5 + twinkle * 0.5));
    canvas.drawCircle(Offset.zero, r, paint);
    paint.color = color.withValues(alpha: p.opacity * 0.15);
    canvas.drawCircle(Offset.zero, r * 3, paint);
  }

  void _drawGlowDot(Canvas canvas, _Particle p) {
    final paint = Paint();
    final glowRadius = p.size * 3;
    final gradient = ui.Gradient.radial(
      Offset.zero,
      glowRadius,
      [
        color.withValues(alpha: p.opacity * 0.6),
        color.withValues(alpha: p.opacity * 0.1),
        color.withValues(alpha: 0),
      ],
      [0.0, 0.4, 1.0],
    );
    paint
      ..shader = gradient
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, glowRadius, paint);
    paint
      ..shader = null
      ..color = Colors.white.withValues(alpha: p.opacity * 0.9);
    canvas.drawCircle(Offset.zero, p.size * 0.6, paint);
  }

  void _drawSnow(Canvas canvas, _Particle p) {
    final paint = Paint()..style = PaintingStyle.fill;
    paint.color = color.withValues(alpha: p.opacity);
    canvas.drawCircle(Offset.zero, p.size, paint);
    paint.color = color.withValues(alpha: p.opacity * 0.15);
    canvas.drawCircle(Offset.zero, p.size * 2.5, paint);
  }

  void _drawEmber(Canvas canvas, _Particle p) {
    final paint = Paint()..style = PaintingStyle.fill;
    final flicker = 0.6 + 0.4 * math.sin(p.life * 5 + p.hue);
    final lerpedColor = Color.lerp(
          AppPalette.cFFFF6F00,
          AppPalette.cFFFF3D00,
          flicker,
        ) ??
        AppPalette.cFFFF6F00;
    paint.color = lerpedColor.withValues(alpha: p.opacity * flicker);
    canvas.drawCircle(Offset.zero, p.size, paint);
    paint.color = AppPalette.cFFFFAB00.withValues(alpha: p.opacity * 0.2);
    canvas.drawCircle(Offset.zero, p.size * 3, paint);
  }

  void _drawCosmic(Canvas canvas, _Particle p) {
    final paint = Paint();
    final hueShift = (p.hue + animValue * 60) % 360;
    final c = HSLColor.fromAHSL(p.opacity, hueShift, 0.7, 0.7).toColor();
    paint.color = c;
    canvas.drawCircle(Offset.zero, p.size, paint);
    paint.color = c.withValues(alpha: p.opacity * 0.1);
    canvas.drawCircle(Offset.zero, p.size * 4, paint);
  }

  @override
  bool shouldRepaint(_ParticleEffectsPainter old) => true;
}
