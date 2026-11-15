import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';

/// Activity rings widget — Apple-Watch-style rings driven by REAL step data
/// from the device's hardware step-counter sensor.
///
///  • Steps    — real steps today (vs goal)
///  • Distance — derived from steps (≈0.762 m stride)
///  • Calories — derived from steps (≈0.04 kcal/step)
///
/// Falls back to an "enable steps" prompt when the sensor/permission is
/// unavailable, so it never shows fabricated numbers.
class ActivityRingsWidget extends StatefulWidget {
  const ActivityRingsWidget({super.key});

  @override
  State<ActivityRingsWidget> createState() => _ActivityRingsWidgetState();
}

class _ActivityRingsWidgetState extends State<ActivityRingsWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;

  static const String _baselineKey = 'steps_baseline';
  static const String _baselineDayKey = 'steps_baseline_day';

  // Daily goals
  static const int _stepGoal = 8000;
  static const double _distGoalKm = 6.0;
  static const double _calGoal = 400;

  int _steps = 0;
  bool _loading = true;
  bool _available = false;

  double get _distanceKm => _steps * 0.000762;
  double get _calories => _steps * 0.04;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      // Activity recognition is auto-granted pre-Android 10; request otherwise.
      final status = await PermissionRequestQueue.run(
        () => Permission.activityRecognition.request(),
      );
      if (!status.isGranted) {
        if (mounted) {
          setState(() {
            _available = false;
            _loading = false;
          });
        }
        return;
      }

      final raw = await AndroidBridge.instance.getStepCount();
      if (raw < 0) {
        if (mounted) {
          setState(() {
            _available = false;
            _loading = false;
          });
        }
        return;
      }

      // Maintain a per-day baseline (counter is cumulative since boot).
      final prefs = PrefsCache.instance;
      final now = DateTime.now();
      final today =
          DateTime(now.year, now.month, now.day).millisecondsSinceEpoch ~/
          86400000;
      final storedDay = prefs.getInt(_baselineDayKey) ?? -1;
      int baseline = prefs.getInt(_baselineKey) ?? raw;
      if (storedDay != today || baseline > raw) {
        // New day, or device rebooted (counter reset) → reset baseline.
        baseline = raw;
        await prefs.setInt(_baselineKey, baseline);
        await prefs.setInt(_baselineDayKey, today);
      }
      final stepsToday = (raw - baseline).clamp(0, 1000000);

      if (mounted) {
        setState(() {
          _steps = stepsToday;
          _available = true;
          _loading = false;
        });
        _controller.forward(from: 0);
      }
    } catch (e) {
      // Sensor / permission / channel failure → show the unavailable state
      // instead of throwing up through build.
      if (mounted) {
        setState(() {
          _available = false;
          _loading = false;
        });
      }
    }
  }

  String _fmtInt(num v) {
    final s = v.toInt().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          const GlassCardHeader(
            title: 'ACTIVITY',
            icon: Icons.directions_walk_rounded,
            accentColor: LauncherColors.accent,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (_loading)
            _buildLoading()
          else if (!_available)
            _buildUnavailable()
          else
            _buildRings(),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const SizedBox(
      height: 120,
      child: Center(
        child: SizedBox(
          width: LauncherWidgetSpacing.iconContainerMedium,
          height: LauncherWidgetSpacing.iconContainerMedium,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(AppPalette.c99FF2D6F),
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailable() {
    return SizedBox(
      height: 120,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.do_not_step_rounded,
              color: Colors.white.withValues(alpha: 0.35),
              size: LauncherWidgetSpacing.iconContainerLarge,
            ),
            const SizedBox(height: LauncherWidgetSpacing.small),
            Text(
              'Step tracking unavailable',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.50),
                fontSize: LauncherWidgetSpacing.fontMedium,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.tiny),
            Text(
              'No step sensor or permission denied',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.30),
                fontSize: LauncherWidgetSpacing.fontTiny,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRings() {
    final moveP = (_steps / _stepGoal).clamp(0.0, 1.0);
    final exerciseP = (_distanceKm / _distGoalKm).clamp(0.0, 1.0);
    final standP = (_calories / _calGoal).clamp(0.0, 1.0);

    return Column(
      children: [
        Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_controller.value);
              return SizedBox(
                width: 100,
                height: 100,
                child: CustomPaint(
                  painter: _ActivityRingsPainter(
                    moveProgress: moveP * t,
                    exerciseProgress: exerciseP * t,
                    standProgress: standP * t,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _fmtInt(_steps),
                          style: GoogleFonts.orbitron(
                            color: Colors.white.withValues(alpha: 0.90),
                            fontSize: LauncherWidgetSpacing.fontLarge,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'steps',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.40),
                            fontSize: LauncherWidgetSpacing.fontTiny - 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.itemSpacing),
        _ringLegend(
          'Steps',
          '${_fmtInt(_steps)} / ${_fmtInt(_stepGoal)}',
          LauncherColors.accent,
        ),
        const SizedBox(height: LauncherWidgetSpacing.small - 2),
        _ringLegend(
          'Distance',
          '${_distanceKm.toStringAsFixed(1)} km',
          LauncherColors.green,
        ),
        const SizedBox(height: LauncherWidgetSpacing.small - 2),
        _ringLegend(
          'Calories',
          '${_calories.toInt()} kcal',
          LauncherColors.cyan,
        ),
      ],
    );
  }

  Widget _ringLegend(String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: LauncherWidgetSpacing.small,
          height: LauncherWidgetSpacing.small,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.40), blurRadius: 4),
            ],
          ),
        ),
        const SizedBox(width: LauncherWidgetSpacing.small - 2),
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.50),
            fontSize: LauncherWidgetSpacing.fontSmall,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.orbitron(
            color: color.withValues(alpha: 0.80),
            fontSize: LauncherWidgetSpacing.fontSmall,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ActivityRingsPainter extends CustomPainter {
  final double moveProgress;
  final double exerciseProgress;
  final double standProgress;

  _ActivityRingsPainter({
    required this.moveProgress,
    required this.exerciseProgress,
    required this.standProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 8.0;

    _drawRing(
      canvas,
      center,
      42,
      strokeWidth,
      moveProgress,
      LauncherColors.accent,
    );
    _drawRing(
      canvas,
      center,
      32,
      strokeWidth,
      exerciseProgress,
      LauncherColors.green,
    );
    _drawRing(
      canvas,
      center,
      22,
      strokeWidth,
      standProgress,
      LauncherColors.cyan,
    );
  }

  void _drawRing(
    Canvas canvas,
    Offset center,
    double radius,
    double strokeWidth,
    double progress,
    Color color,
  ) {
    // Background ring
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);

    // Glow at the tip
    if (progress > 0.01) {
      final tipAngle = startAngle + sweepAngle;
      final tipX = center.dx + radius * math.cos(tipAngle);
      final tipY = center.dy + radius * math.sin(tipAngle);

      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.60), Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset(tipX, tipY), radius: 8));

      canvas.drawCircle(Offset(tipX, tipY), 8, glowPaint);
    }
  }

  @override
  bool shouldRepaint(_ActivityRingsPainter old) =>
      old.moveProgress != moveProgress ||
      old.exerciseProgress != exerciseProgress ||
      old.standProgress != standProgress;
}
