import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'launcher_widget_spacing.dart';

/// SystemStatsWidget — RAM + Storage usage with animated circular progress rings.
///
/// Shows real system memory/ storage data with premium glass UI and animated tips.
class SystemStatsWidget extends StatefulWidget {
  const SystemStatsWidget({super.key});

  @override
  State<SystemStatsWidget> createState() => _SystemStatsWidgetState();
}

class _SystemStatsWidgetState extends State<SystemStatsWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  double _ramUsed = 0.0;
  double _storageUsed = 0.0;
  String _ramLabel = '--';
  String _storageLabel = '--';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..forward();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        bridge.getRamInfo(),
        bridge.getStorageInfo(),
      ]);
      if (mounted) {
        final ram = results[0];
        final storage = results[1];

        final ramTotal = (ram['totalMb'] as num?)?.toDouble() ?? 0.0;
        final ramAvail = (ram['availableMb'] as num?)?.toDouble() ?? 0.0;
        final ramMb = ramTotal > 0 ? (ramTotal - ramAvail).round() : 0;
        final ramPct = ramTotal > 0 ? (ramMb / ramTotal) : 0.0;

        final storageTotal = (storage['totalGb'] as num?)?.toDouble() ?? 0.0;
        final storageGb = (storage['usedGb'] as num?)?.toDouble() ?? 0.0;
        final storageAvail = storageTotal > 0 ? (storageTotal - storageGb) : 0.0;
        final storagePct = storageTotal > 0 ? (storageGb / storageTotal) : 0.0;

        setState(() {
          _ramUsed = ramPct;
          _storageUsed = storagePct;

          final ramTotalGb = (ramTotal / 1024).toStringAsFixed(1);
          final ramFreeGb = (ramAvail / 1024).toStringAsFixed(1);

          _ramLabel = ramTotal > 0
              ? '$ramFreeGb GB Free / $ramTotalGb GB'
              : 'N/A';

          _storageLabel = storageTotal > 0
              ? '${storageAvail.toStringAsFixed(1)} GB Free / ${storageTotal.toStringAsFixed(1)} GB'
              : 'N/A';
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _ramUsed = 0.0;
        _storageUsed = 0.0;
        _ramLabel = 'N/A';
        _storageLabel = 'N/A';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.green,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const GlassCardHeader(
              title: 'SYSTEM',
              icon: Icons.speed_rounded,
              accentColor: Color(0xFF10B981),
            ),
            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

            // Animated rings
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(_controller.value);
                  return SizedBox(
                    width: 96,
                    height: 96,
                    child: CustomPaint(
                      painter: _SystemRingsPainter(
                        ramProgress: _ramUsed * t,
                        storageProgress: _storageUsed * t,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.small),

            // Stat rows
            _statRow('RAM', _ramUsed, _ramLabel, LauncherColors.secondary),
            const SizedBox(height: LauncherWidgetSpacing.tiny),
            _statRow('Storage', _storageUsed, _storageLabel, LauncherColors.cyan),
          ],
        ),
      ),
    );
  }

  Widget _statRow(String label, double value, String displayValue, Color color) {
    final pct = '${(value * 100).toInt()}%';
    return Row(
      children: [
        Container(
          width: LauncherWidgetSpacing.tiny + 4, // 8px dot
          height: LauncherWidgetSpacing.tiny + 4,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        const SizedBox(width: LauncherWidgetSpacing.small - 2),
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: LauncherWidgetSpacing.fontSmall,
          ),
        ),
        const SizedBox(width: LauncherWidgetSpacing.small),
        // Flexible keeps the trailing stats inside the card boundary.
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pct,
                style: GoogleFonts.orbitron(
                  color: color.withValues(alpha: 0.9),
                  fontSize: LauncherWidgetSpacing.fontSmall,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                displayValue,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: LauncherWidgetSpacing.fontTiny,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SystemRingsPainter extends CustomPainter {
  final double ramProgress;
  final double storageProgress;

  const _SystemRingsPainter({
    required this.ramProgress,
    required this.storageProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 7.0;

    // RAM ring (outer)
    _drawRing(canvas, center, 42, strokeWidth, ramProgress,
        LauncherColors.secondary);
    // Storage ring (inner)
    _drawRing(canvas, center, 32, strokeWidth, storageProgress,
        LauncherColors.cyan);

    // Center circle
    final iconPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5);
    canvas.drawCircle(center, 14, iconPaint);

    // Chip icon
    final chipPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 12, height: 10),
        const Radius.circular(2),
      ),
      chipPaint,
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
    // Background track
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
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

    // Glow at tip
    if (progress > 0.01) {
      final tipAngle = startAngle + sweepAngle;
      final tipX = center.dx + radius * math.cos(tipAngle);
      final tipY = center.dy + radius * math.sin(tipAngle);
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.6),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(tipX, tipY), radius: 8),
        );
      canvas.drawCircle(Offset(tipX, tipY), 8, glowPaint);
    }
  }

  @override
  bool shouldRepaint(_SystemRingsPainter old) =>
      old.ramProgress != ramProgress ||
      old.storageProgress != storageProgress;
}
