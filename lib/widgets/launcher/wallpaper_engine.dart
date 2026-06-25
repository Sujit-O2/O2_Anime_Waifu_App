import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// WallpaperEngine — Manages dynamic/animated wallpapers for the O2 Launcher.
///
/// Supports: static images, gradient wallpapers, particle effects, and blur.
/// Replaces traditional Android wallpapers with AI-driven visual effects.
class WallpaperEngine extends StatefulWidget {
  final Widget child;
  final WallpaperStyle style;
  final Color primaryColor;
  final Color secondaryColor;
  final bool enableParticles;
  final bool enableBlur;
  final double blurIntensity;

  const WallpaperEngine({
    super.key,
    required this.child,
    this.style = WallpaperStyle.gradient,
    this.primaryColor = const Color(0xFF0A0015),
    this.secondaryColor = const Color(0xFF1A0040),
    this.enableParticles = true,
    this.enableBlur = false,
    this.blurIntensity = 2.0,
  });

  @override
  State<WallpaperEngine> createState() => _WallpaperEngineState();
}

enum WallpaperStyle {
  gradient,
  particles,
  wave,
  cosmic,
  aurora,
  minimal,
}

class _WallpaperEngineState extends State<WallpaperEngine>
    with TickerProviderStateMixin {
  late final AnimationController _particleController;
  late final AnimationController _waveController;
  final List<Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    _particleController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _waveController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat(reverse: true);

    if (widget.enableParticles) {
      _generateParticles();
    }
  }

  void _generateParticles() {
    _particles.clear();
    final random = DateTime.now().millisecondsSinceEpoch;
    for (int i = 0; i < 40; i++) {
      _particles.add(Particle(
        x: ((random + i * 137) % 100) / 100,
        y: ((random + i * 251) % 100) / 100,
        size: 1.0 + ((random + i * 73) % 30) / 10.0,
        speed: 0.2 + ((random + i * 53) % 10) / 20.0,
        opacity: 0.1 + ((random + i * 97) % 40) / 100.0,
      ));
    }
  }

  @override
  void dispose() {
    _particleController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background layer
        _buildBackground(),

        // Particle overlay
        if (widget.enableParticles) _buildParticles(),

        // Wave overlay
        if (widget.style == WallpaperStyle.wave) _buildWave(),

        // Blur overlay
        if (widget.enableBlur)
          BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.blurIntensity,
              sigmaY: widget.blurIntensity,
            ),
            child: Container(color: Colors.transparent),
          ),

        // Content
        widget.child,
      ],
    );
  }

  Widget _buildBackground() {
    switch (widget.style) {
      case WallpaperStyle.gradient:
        return _buildGradient();
      case WallpaperStyle.cosmic:
        return _buildCosmic();
      case WallpaperStyle.aurora:
        return _buildAurora();
      case WallpaperStyle.minimal:
        return _buildMinimal();
      default:
        return _buildGradient();
    }
  }

  Widget _buildGradient() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.primaryColor,
            widget.secondaryColor,
            widget.primaryColor.withValues(alpha: 0.8),
          ],
        ),
      ),
    );
  }

  Widget _buildCosmic() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(
                0.3 * _waveController.value - 0.15,
                0.2 * _waveController.value - 0.1,
              ),
              radius: 1.8,
              colors: [
                widget.primaryColor,
                widget.secondaryColor.withValues(alpha: 0.6),
                const Color(0xFF05000A),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAurora() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, _) {
        final t = _waveController.value;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + t * 2, -1),
              end: Alignment(1 - t * 2, 1),
              colors: [
                widget.primaryColor,
                const Color(0xFF00FF88).withValues(alpha: 0.08),
                widget.secondaryColor,
                const Color(0xFFFF2D6F).withValues(alpha: 0.06),
                widget.primaryColor,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMinimal() {
    return Container(
      color: widget.primaryColor,
    );
  }

  Widget _buildParticles() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        final t = _particleController.value;

        return CustomPaint(
          size: size,
          painter: _ParticlePainter(
            particles: _particles,
            progress: t,
            color: Colors.white,
          ),
        );
      },
    );
  }

  Widget _buildWave() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, _) {
        return CustomPaint(
          size: Size(
            MediaQuery.of(context).size.width,
            MediaQuery.of(context).size.height * 0.3,
          ),
          painter: _WavePainter(
            progress: _waveController.value,
            color: widget.secondaryColor.withValues(alpha: 0.15),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Particle & Wave Models
// ═══════════════════════════════════════════════════════════════════════════

class Particle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double opacity;

  const Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

class _ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double progress;
  final Color color;

  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint = Paint()
        ..color = color.withValues(alpha: p.opacity * (0.5 + 0.5 * (progress * 2 - 1).abs()))
        ..style = PaintingStyle.fill;

      final x = p.x * size.width;
      final yOffset = (p.y + progress * p.speed) % 1.0;
      final y = yOffset * size.height;

      canvas.drawCircle(Offset(x, y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _WavePainter extends CustomPainter {
  final double progress;
  final Color color;

  _WavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);

    for (double x = 0; x <= size.width; x += 1) {
      final y = size.height * 0.5 +
          (size.height * 0.3) * _sin((x / size.width * 2 * 3.14159) + (progress * 3.14159));
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  double _sin(double x) {
    // Approximate sin for smooth wave
    return x - (x * x * x) / 6 + (x * x * x * x * x) / 120;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
