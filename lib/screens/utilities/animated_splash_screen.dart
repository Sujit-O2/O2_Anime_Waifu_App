import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anime_waifu/core/providers/auth_gate_provider.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/utilities/onboarding_copy.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// P42/T7 — branded boot splash that no longer taxes every launch for a fixed
/// 2.8s. The screen leaves as soon as *both* conditions hold:
///   * the auth gate published a resolved state ([readySignal]), and
///   * the minimum display floor has elapsed.
///
/// Tapping anywhere skips immediately, which also covers the case where the
/// gate never resolves (offline auth, a hung Firestore read).
class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({
    super.key,
    required this.nextScreen,
    this.readySignal,
    this.minimumDisplay = const Duration(milliseconds: 700),
  });

  final Widget nextScreen;

  /// Notifier flipped when the first-launch gate leaves `loading`. Defaults to
  /// the process-global [AuthGateBootSignal]; injectable so tests (or any
  /// caller that owns its own boot pipeline) can supply a different signal.
  final ValueListenable<bool>? readySignal;

  /// Floor that keeps the logo animation from flashing past.
  final Duration minimumDisplay;

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _particleCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textSlide;
  late List<_SplashParticle> _particles;
  final Random _rng = Random();

  ValueListenable<bool> get _signal =>
      widget.readySignal ?? AuthGateBootSignal.resolved;

  bool _gateReady = false;
  bool _floorElapsed = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _logoScale = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _textSlide = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _particles = List<_SplashParticle>.generate(
      30,
      (_) => _SplashParticle(
        angle: _rng.nextDouble() * 2 * pi,
        speed: 50 + _rng.nextDouble() * 150,
        size: 4 + _rng.nextDouble() * 8,
        color: <Color>[
          WaifuProfiles.current.accentColor,
          WaifuProfiles.current.accentColor.withValues(alpha: 0.6),
          WaifuProfiles.current.accentColor.withValues(alpha: 0.3),
          Colors.white,
          const Color(0xFF6C63FF),
        ][_rng.nextInt(5)],
      ),
    );

    _logoCtrl.forward();
    HapticGate.run(HapticFeedback.heavyImpact);
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        _particleCtrl.forward();
      }
      HapticGate.run(HapticFeedback.mediumImpact);
      SystemSound.play(SystemSoundType.click);
    });

    _signal.addListener(_onGateResolved);
    _gateReady = _signal.value;
    unawaited(
      Future<void>.delayed(widget.minimumDisplay, () {
        if (!mounted) return;
        setState(() => _floorElapsed = true);
        _advanceIfReady();
      }),
    );
  }

  void _onGateResolved() {
    if (!mounted) return;
    setState(() => _gateReady = true);
    _advanceIfReady();
  }

  /// Tap-to-skip: the user is never trapped behind a splash, even when the
  /// gate is still waiting on the network.
  void _skip() {
    HapticGate.run(HapticFeedback.lightImpact);
    _go();
  }

  void _advanceIfReady() {
    if (_gateReady && _floorElapsed) _go();
  }

  void _go() {
    if (_navigated || !mounted) return;
    _navigated = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    unawaited(
      Navigator.pushReplacement(
        context,
        PageRouteBuilder<void>(
          pageBuilder:
              (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
              ) => widget.nextScreen,
          transitionDuration: const Duration(milliseconds: 600),
          transitionsBuilder:
              (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                return FadeTransition(opacity: animation, child: child);
              },
        ),
      ).catchError((Object e, StackTrace st) {
        AppLogger.debug('Splash', 'Navigation error: $e', e, st);
      }),
    );
  }

  @override
  void dispose() {
    _signal.removeListener(_onGateResolved);
    _logoCtrl.dispose();
    _particleCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: Stack(
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.2,
                  colors: <Color>[
                    WaifuProfiles.current.accentColor.withValues(alpha: 0.18),
                    const Color(0xFF0A0A0F),
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _particleCtrl,
              builder: (_, _) => CustomPaint(
                size: MediaQuery.sizeOf(context),
                painter: _SplashParticlePainter(
                  particles: _particles,
                  progress: _particleCtrl.value,
                  center: Offset(
                    MediaQuery.sizeOf(context).width / 2,
                    MediaQuery.sizeOf(context).height / 2,
                  ),
                ),
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _logoCtrl,
                builder: (_, _) => Opacity(
                  opacity: _logoOpacity.value,
                  child: Transform.scale(
                    scale: _logoScale.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: WaifuProfiles.current.accentColor
                                    .withValues(alpha: 0.55),
                                blurRadius: 40,
                                spreadRadius: 8,
                              ),
                              BoxShadow(
                                color: const Color(
                                  0xFF00D1FF,
                                ).withValues(alpha: 0.25),
                                blurRadius: 60,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              WaifuProfiles.current.greetingGif,
                              cacheWidth: 300,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.low,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Transform.translate(
                          offset: Offset(0, _textSlide.value),
                          child: ShaderMask(
                            shaderCallback: (Rect bounds) => LinearGradient(
                              colors: [
                                WaifuProfiles.current.accentColor,
                                WaifuProfiles.current.accentColor.withValues(
                                  alpha: 0.5,
                                ),
                              ],
                            ).createShader(bounds),
                            child: const Text(
                              'O2-WAIFU',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Transform.translate(
                          offset: Offset(0, _textSlide.value),
                          child: Text(
                            'Neural Companion Framework',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Loading indicator at bottom
            Positioned(
              bottom: 60,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _logoCtrl,
                builder: (_, _) => Opacity(
                  opacity: (_logoCtrl.value * 1.5).clamp(0.0, 0.7),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: Image.asset(
                          WaifuProfiles.current.greetingGif,
                          cacheWidth: 300,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.low,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _gateReady ? 'READY' : 'INITIALIZING NEURAL CORE...',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 10,
                          letterSpacing: 2.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        OnboardingCopy.of(context).t('splash.tapToSkip'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.28),
                          fontSize: 11,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashParticle {
  const _SplashParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
}

class _SplashParticlePainter extends CustomPainter {
  _SplashParticlePainter({
    required this.particles,
    required this.progress,
    required this.center,
  });

  final List<_SplashParticle> particles;
  final double progress;
  final Offset center;

  @override
  void paint(Canvas canvas, Size size) {
    for (final _SplashParticle particle in particles) {
      final double dist = particle.speed * progress;
      final double x = center.dx + cos(particle.angle) * dist;
      final double y = center.dy + sin(particle.angle) * dist;
      final double opacity = (1.0 - progress).clamp(0.0, 1.0);
      final Paint paint = Paint()
        ..color = particle.color.withValues(alpha: opacity * 0.8)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(x, y),
        particle.size * (1 - progress * 0.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
