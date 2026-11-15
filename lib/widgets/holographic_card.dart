import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/config/app_themes.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// HOLOGRAPHIC CARD WIDGET
///
/// A reusable card with animated holographic gradient border and shimmer
/// effect. Tilts in 3D when touched for a premium, futuristic look.
///
/// Usage:
///   HolographicCard(
///     child: YourWidget(),
///   )
/// ═══════════════════════════════════════════════════════════════════════════

class HolographicCard extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsets padding;
  final List<Color>? holoColors;
  final bool interactive; // 3D tilt on touch

  const HolographicCard({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.all(20),
    this.holoColors,
    this.interactive = true,
  });

  @override
  State<HolographicCard> createState() => _HolographicCardState();
}

class _HolographicCardState extends State<HolographicCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holoCtrl;
  double _tiltX = 0;
  double _tiltY = 0;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _holoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _holoCtrl.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!widget.interactive) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final size = box.size;
    final pos = d.localPosition;
    setState(() {
      _touching = true;
      _tiltY = ((pos.dx / size.width) - 0.5) * 0.15;
      _tiltX = -((pos.dy / size.height) - 0.5) * 0.15;
    });
  }

  void _onPanEnd(DragEndDetails _) => _resetTilt();

  void _resetTilt() {
    setState(() {
      _touching = false;
      _tiltX = 0;
      _tiltY = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>();
    final colors =
        widget.holoColors ??
        [
          tokens?.glowColor ?? AppPalette.cFFFF0080,
          tokens?.tertiary ?? AppPalette.cFF00FFFF,
          AppPalette.cFF8000FF,
          tokens?.glowColor ?? AppPalette.cFFFF0080,
        ];
    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onPanCancel: () => _resetTilt(),
      child: AnimatedContainer(
        duration: Duration(milliseconds: _touching ? 50 : 400),
        curve: _touching ? Curves.linear : Curves.easeOutBack,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateX(_tiltX)
          ..rotateY(_tiltY)
          ..scale(_touching ? 1.02 : 1.0),
        child: AnimatedBuilder(
          animation: _holoCtrl,
          builder: (BuildContext _, Widget? child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                gradient: LinearGradient(
                  begin: Alignment(
                    math.cos(_holoCtrl.value * 2 * math.pi),
                    math.sin(_holoCtrl.value * 2 * math.pi),
                  ),
                  end: Alignment(
                    math.cos((_holoCtrl.value + 0.5) * 2 * math.pi),
                    math.sin((_holoCtrl.value + 0.5) * 2 * math.pi),
                  ),
                  colors: colors,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withValues(
                      alpha: 0.15 + _holoCtrl.value * 0.1,
                    ),
                    blurRadius: 24,
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    widget.borderRadius - 1.5,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      LauncherColors.surfaceDark.withValues(alpha: 0.95),
                      LauncherColors.surface.withValues(alpha: 0.98),
                    ],
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    widget.borderRadius - 1.5,
                  ),
                  child: Stack(
                    children: [
                      // Holographic shimmer overlay
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _holoCtrl,
                            builder: (_, Widget? _) => CustomPaint(
                              painter: _HoloShimmerPainter(
                                progress: _holoCtrl.value,
                                colors: colors,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Content
                      Padding(padding: widget.padding, child: widget.child),
                    ],
                  ),
                ),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Painter for the subtle rainbow shimmer sweep across the card.
class _HoloShimmerPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  _HoloShimmerPainter({required this.progress, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final dx = progress * size.width * 2 - size.width * 0.5;

    final rect = Rect.fromLTWH(
      dx - size.width * 0.3,
      -size.height * 0.2,
      size.width * 0.6,
      size.height * 1.4,
    );
    final gradient = ui.Gradient.linear(
      Offset(rect.left, 0),
      Offset(rect.right, 0),
      [
        Colors.transparent,
        colors[0].withValues(alpha: 0.04),
        colors[1].withValues(alpha: 0.06),
        colors[2].withValues(alpha: 0.04),
        Colors.transparent,
      ],
      [0.0, 0.3, 0.5, 0.7, 1.0],
    );

    final paint = Paint()..shader = gradient;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(_HoloShimmerPainter old) => old.progress != progress;
}
