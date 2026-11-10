import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter/rendering.dart';

class Particle {
  double x, y, vx, vy, radius, speed, theta;
  double opacity;
  final ParticleType type;

  static final _random = math.Random();

  Particle(Size size, this.type)
    : x = _random.nextDouble() * size.width,
      y = _random.nextDouble() * size.height,
      vx = 0,
      vy = 0,
      radius = _random.nextDouble() * 2.5 + 0.5,
      speed = _random.nextDouble() * 0.4 + 0.1,
      theta = _random.nextDouble() * 2 * math.pi,
      opacity = _random.nextDouble() * 0.5 + 0.1;

  void update(Size size, Offset? interactionPoint) {
    theta += 0.002;

    // Natural movement
    double targetVx = math.cos(theta) * speed;
    double targetVy = math.sin(theta) * speed;

    // Type-specific physics
    switch (type) {
      case ParticleType.snow:
        targetVy = speed * 1.5; // Falling
        targetVx = math.cos(theta) * speed * 0.5; // Swaying
        break;
      case ParticleType.rain:
        targetVy = 8.0; // Fast falling
        targetVx = 0.5; // Wind
        break;
      case ParticleType.embers:
        targetVy = -speed * 2.0; // Rising
        targetVx = math.cos(theta) * speed * 0.8; // Swaying
        opacity =
            0.35 + 0.25 * (0.5 + 0.5 * math.sin(theta * 4.0)); // Flickering
        break;
      case ParticleType.stars:
        targetVx = 0;
        targetVy = 0; // Fixed
        opacity = 0.2 + 0.6 * (0.5 + 0.5 * math.sin(theta * 5)); // Twinkling
        break;
      case ParticleType.bubbles:
        targetVy = -speed * 1.2;
        targetVx = math.cos(theta * 2) * speed * 0.3;
        break;
      default:
        break;
    }

    // Interaction physics (Repulsion)
    if (interactionPoint != null) {
      double dx = x - interactionPoint.dx;
      double dy = y - interactionPoint.dy;
      double distSq = dx * dx + dy * dy;
      double dist = math.sqrt(distSq);

      if (dist < 100) {
        double force = (100 - dist) / 100;
        vx += (dx / dist) * force * 2.5;
        vy += (dy / dist) * force * 2.5;
      }
    }

    // Velocity smoothing / Friction
    vx = lerpDouble(vx, targetVx, 0.05) ?? vx;
    vy = lerpDouble(vy, targetVy, 0.05) ?? vy;

    x += vx;
    y += vy;

    if (x < 0) x = size.width;
    if (x > size.width) x = 0;
    if (y < 0) y = size.height;
    if (y > size.height) y = 0;
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double animationValue;
  final Color themeColor;
  final ParticleType type;

  static Path? _sakuraPathCache;

  ParticlePainter(
    this.particles,
    this.animationValue,
    this.themeColor,
    this.type,
  );

  void _drawSakura(Canvas canvas, double x, double y, double r, Paint paint) {
    if (_sakuraPathCache == null) {
      final path = Path();
      path.moveTo(0, -1.5);
      path.cubicTo(1.2, -1.5, 1, 1, 0, 2);
      path.cubicTo(-1, 1, -1.2, -1.5, 0, -1.5);
      path.close();
      _sakuraPathCache = path;
    }
    final cached = _sakuraPathCache;
    if (cached != null) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(r);
      canvas.drawPath(cached, paint);
      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var p in particles) {
      paint.color = themeColor.withValues(alpha: p.opacity);

      switch (type) {
        case ParticleType.circles:
          canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
          break;
        case ParticleType.squares:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(p.x, p.y),
              width: p.radius * 2,
              height: p.radius * 2,
            ),
            paint,
          );
          break;
        case ParticleType.lines:
          canvas.drawLine(
            Offset(p.x, p.y),
            Offset(p.x + p.radius * 2, p.y + p.radius * 2),
            paint..strokeWidth = 1.0,
          );
          break;
        case ParticleType.sakura:
          _drawSakura(canvas, p.x, p.y, p.radius, paint);
          break;
        case ParticleType.embers:
          final r = p.radius;
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(p.x, p.y),
              width: r * 1.5,
              height: r * 1.5,
            ),
            paint,
          );
          break;
        case ParticleType.bubbles:
          canvas.drawCircle(
            Offset(p.x, p.y),
            p.radius,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5,
          );
          break;
        case ParticleType.leaves:
          final r = p.radius;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(p.x, p.y),
              width: r * 2.5,
              height: r * 1.2,
            ),
            paint,
          );
          break;
        case ParticleType.snow:
          canvas.drawCircle(Offset(p.x, p.y), p.radius * 0.8, paint);
          break;
        case ParticleType.stars:
          final r = p.radius * (0.8 + 0.4 * math.sin(animationValue * 10));
          canvas.drawCircle(Offset(p.x, p.y), r, paint);
          break;
        case ParticleType.rain:
          canvas.drawLine(
            Offset(p.x, p.y),
            Offset(p.x, p.y + 10),
            paint..strokeWidth = 0.5,
          );
          break;
      }
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.themeColor != themeColor ||
        oldDelegate.type != type;
  }
}

class AnimatedBackground extends StatefulWidget {
  final ScrollController? controller;
  const AnimatedBackground({super.key, this.controller});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Particle> particles;
  Offset? interactionPoint;
  AppThemeMode? _lastMode;
  DateTime _lastFrameTime = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastInteractionUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  int _particleCountForTheme(AppThemeMode mode) {
    switch (AppThemes.getParticleType(mode)) {
      case ParticleType.rain:
        return 4; // Rain is CPU-heavy with line draws
      case ParticleType.snow:
        return 5;
      case ParticleType.stars:
        return 6; // Stars are cheap (static, just twinkling)
      case ParticleType.bubbles:
        return 5;
      default:
        return 7;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    widget.controller?.addListener(_onScroll);
    particles = [];
  }

  void _onScroll() {
    final ctrl = widget.controller;
    if (ctrl == null ||
        !ctrl.hasClients ||
        !ctrl.position.hasContentDimensions) {
      return;
    }
    final speed =
        ctrl.position.userScrollDirection ==
            ScrollDirection.reverse
        ? -1.2
        : 1.2;
    // Direct mutation without setState — the animation loop will pick it up
    for (var p in particles) {
      p.vy += speed * (p.radius / 2.0);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Consumer<ThemeProvider>(
          builder: (context, themeProv, _) {
            final mode = themeProv.mode;
            final pType = AppThemes.getParticleType(mode);
            if (_lastMode == null || _lastMode != mode || particles.isEmpty) {
              _lastMode = mode;
              final count = _particleCountForTheme(mode);
              particles = List.generate(
                count,
                (_) => Particle(
                  Size(constraints.maxWidth, constraints.maxHeight),
                  pType,
                ),
              );
            }
            final theme = AppThemes.getTheme(mode);
            final primary = theme.primaryColor;

            return GestureDetector(
              onPanUpdate: (details) {
                final now = DateTime.now();
                if (now.difference(_lastInteractionUpdate).inMilliseconds < 33)
                  return; // ~30fps
                _lastInteractionUpdate = now;
                setState(() => interactionPoint = details.localPosition);
              },
              onPanEnd: (_) => setState(() => interactionPoint = null),
              child: Stack(
                children: [
                  // LAYER 1: Deep cinematic gradient base OR Custom Image Pack (STATIC, OUTSIDE ANIMATION LOOP)
                  const Positioned.fill(
                    child: RepaintBoundary(child: _StaticBackgroundLayer()),
                  ),

                  // LAYER 2: Particles on top (ONLY layer that rebuilds 60fps)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          // Frame budget check: skip expensive update if behind
                          final now = DateTime.now();
                          final elapsed = now.difference(_lastFrameTime);
                          if (elapsed.inMilliseconds > 32) {
                            // ~30fps for particles
                            _lastFrameTime = now;
                            final size = Size(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            );
                            for (var p in particles) {
                              p.update(size, interactionPoint);
                            }
                          }

                          return CustomPaint(
                            painter: ParticlePainter(
                              particles,
                              _controller.value,
                              primary,
                              pType,
                            ),
                            size: Size.infinite,
                            isComplex: true,
                            willChange: true,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _StaticBackgroundLayer extends StatelessWidget {
  const _StaticBackgroundLayer();

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProv, _) {
        final mode = themeProv.mode;
        final gradientColors = AppThemes.getGradient(mode);
        final bgUrl = themeProv.customBackgroundUrl;
        if (bgUrl != null && bgUrl.isNotEmpty) {
          final screenSize = MediaQuery.sizeOf(context);
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final cacheW = (screenSize.width * dpr).toInt().clamp(1, 1920);
          final cacheH = (screenSize.height * dpr).toInt().clamp(1, 1920);
          return SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: bgUrl.startsWith('http')
                ? Image.network(
                    bgUrl,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.low,
                    cacheWidth: cacheW,
                    cacheHeight: cacheH,
                    errorBuilder: (_, _, _) => Container(
                      color: AppPalette.cFF0A0A1A,
                      child: const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white24,
                          size: 32,
                        ),
                      ),
                    ),
                  )
                : bgUrl.startsWith('assets/')
                ? Image.asset(
                    bgUrl,
                    fit: BoxFit.cover,
                    // AQ61: same screen-sized decode cap as the network
                    // branch — a full-res wallpaper is otherwise decoded
                    // at source resolution behind a full-bleed blur.
                    cacheWidth: cacheW,
                    cacheHeight: cacheH,
                  )
                : Image.network(
                    bgUrl,
                    fit: BoxFit.cover,
                    cacheWidth: cacheW,
                    cacheHeight: cacheH,
                    errorBuilder: (c, e, s) => Image.asset(
                      WaifuProfiles.current.sidebarBg,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.low,
                      cacheWidth: cacheW,
                      cacheHeight: cacheH,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
          );
        }

        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
          ),
        );
      },
    );
  }
}

// Removed _CrepuscularPainter to save CPU payload.
