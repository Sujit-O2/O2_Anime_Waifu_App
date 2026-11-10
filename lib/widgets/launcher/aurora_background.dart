import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

/// Animated aurora background with floating gradient blobs
/// and scroll-reactive ambient particles.
///
/// Place behind content in a Stack for ambient visual depth.
class AuroraBackground extends StatefulWidget {
  final Widget child;

  /// Current scroll offset — particles react to this velocity.
  final double scrollOffset;

  const AuroraBackground({
    super.key,
    required this.child,
    this.scrollOffset = 0,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _prevOffset = 0;
  double _scrollVelocity = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();
  }

  @override
  void didUpdateWidget(AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scrollVelocity = widget.scrollOffset - _prevOffset;
    _prevOffset = widget.scrollOffset;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _AuroraPainter(
            progress: _controller.value,
            scrollVelocity: _scrollVelocity,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double progress;
  final double scrollVelocity;

  _AuroraPainter({required this.progress, this.scrollVelocity = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final random = math.Random(42);

    // ── Base Gradient ───────────────────────────────────────────────
    // Rich deep-violet → black vertical wash so the screen reads as a
    // premium dark surface rather than a flat fill.
    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppPalette.cFF150024, // top — violet haze
            AppPalette.cFF0A0012, // mid — deep plum
            AppPalette.cFF030007, // bottom — near black
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(bgRect),
    );

    // ── Gradient Blobs ──────────────────────────────────────────────

    // Blob 1 — pink/magenta, slow orbit
    _drawBlob(
      canvas,
      center: Offset(
        w * 0.5 + math.sin(progress * 2 * math.pi) * w * 0.2,
        h * 0.15 + math.cos(progress * 2 * math.pi) * h * 0.05,
      ),
      radius: w * 0.38,
      color: LauncherColors.accent,
      opacity: 0.13,
    );

    // Blob 2 — purple, medium orbit
    _drawBlob(
      canvas,
      center: Offset(
        w * 0.3 + math.cos(progress * 1.5 * math.pi) * w * 0.15,
        h * 0.25 + math.sin(progress * 1.5 * math.pi) * h * 0.08,
      ),
      radius: w * 0.33,
      color: LauncherColors.secondary,
      opacity: 0.10,
    );

    // Blob 3 — cyan, fast orbit
    _drawBlob(
      canvas,
      center: Offset(
        w * 0.7 + math.sin(progress * 2.5 * math.pi) * w * 0.12,
        h * 0.2 + math.cos(progress * 2.5 * math.pi) * h * 0.06,
      ),
      radius: w * 0.27,
      color: LauncherColors.cyan,
      opacity: 0.08,
    );

    // Blob 4 — deep purple, slow drift
    _drawBlob(
      canvas,
      center: Offset(
        w * 0.5 + math.cos(progress * 0.8 * math.pi) * w * 0.25,
        h * 0.1 + math.sin(progress * 0.8 * math.pi) * h * 0.04,
      ),
      radius: w * 0.42,
      color: LauncherColors.secondaryDeep,
      opacity: 0.10,
    );

    // Blob 5 — magenta low-glow anchoring the bottom of the screen
    _drawBlob(
      canvas,
      center: Offset(
        w * 0.5 + math.sin(progress * 1.2 * math.pi) * w * 0.18,
        h * 0.85 + math.cos(progress * 1.2 * math.pi) * h * 0.04,
      ),
      radius: w * 0.5,
      color: AppPalette.cFFD6266E,
      opacity: 0.06,
    );

    // ── Scroll-Reactive Ambient Particles ───────────────────────────
    //
    // 20 tiny particles drift across the screen. When the user scrolls,
    // particles accelerate in the scroll direction and spread apart.
    // When still, they drift slowly upward like ambient dust.

    final velocity = scrollVelocity.clamp(-300.0, 300.0);
    final speedFactor = 1.0 + (velocity.abs() / 200.0);
    final driftX = velocity * 0.15; // horizontal drift from vertical scroll

    final particleColors = [
      LauncherColors.accent,
      LauncherColors.secondary,
      LauncherColors.cyan,
      AppPalette.cFFEC4899,
      LauncherColors.gold,
    ];

    for (int i = 0; i < 20; i++) {
      final seed = i * 0.137;
      final baseX = (random.nextDouble() * w);
      final baseY = (random.nextDouble() * h);

      // Particles orbit slowly, accelerated by scroll
      final px =
          baseX +
          math.sin((progress * speedFactor * 2 * math.pi) + seed * 6) *
              w *
              0.12 +
          driftX * math.sin(seed * 3);
      final py =
          baseY +
          math.cos((progress * speedFactor * 1.5 * math.pi) + seed * 4) *
              h *
              0.08 -
          velocity * 0.05 * math.cos(seed * 2); // react to scroll direction

      final particleSize = 1.0 + (i % 3).toDouble();
      final alpha = 0.08 + speedFactor * 0.02 + (i % 2) * 0.03;

      final paint = Paint()
        ..shader =
            RadialGradient(
              colors: [
                particleColors[i % particleColors.length].withValues(
                  alpha: alpha,
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(px, py), radius: particleSize * 3),
            );

      canvas.drawCircle(Offset(px, py), particleSize * 3, paint);
    }
  }

  void _drawBlob(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double opacity,
  }) {
    final paint = Paint()
      // No MaskFilter here on purpose: the radial gradient already gives a soft
      // falloff, and a per-frame blur on 5 large blobs every frame is costly.
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: opacity * 0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.progress != progress || old.scrollVelocity != scrollVelocity;
}
