import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// ScreenTimeTrackerWidget — Daily usage with animated bar chart and app breakdown.
///
/// Shows 7-day usage bars and top app breakdown with premium glass UI.
class ScreenTimeTrackerWidget extends StatefulWidget {
  const ScreenTimeTrackerWidget({super.key});

  @override
  State<ScreenTimeTrackerWidget> createState() =>
      _ScreenTimeTrackerWidgetState();
}

class _ScreenTimeTrackerWidgetState extends State<ScreenTimeTrackerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Simulated 7-day data (hours per day)
  final List<double> _dailyHours = [3.2, 4.5, 2.8, 5.1, 3.9, 6.2, 4.1];
  final List<String> _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  // Top apps
  final List<_AppUsage> _topApps = [
    _AppUsage('YouTube', 1.8, const Color(0xFFEF4444), Icons.play_arrow_rounded),
    _AppUsage('Instagram', 1.2, const Color(0xFFE11D48), Icons.camera_alt_rounded),
    _AppUsage('Chrome', 0.9, const Color(0xFFF59E0B), Icons.language_rounded),
    _AppUsage('WhatsApp', 0.6, const Color(0xFF10B981), Icons.chat_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _todayHours => _dailyHours.last;
  double get _weeklyTotal => _dailyHours.reduce((a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFEC4899).withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEC4899).withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEC4899).withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.screen_lock_portrait_rounded,
                  color: const Color(0xFFEC4899).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'SCREEN TIME',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Text(
                '${_weeklyTotal.toStringAsFixed(1)}h',
                style: GoogleFonts.orbitron(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Today highlight
          Center(
            child: Text(
              '${_todayHours.toStringAsFixed(1)}h today',
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 7-day bar chart
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_controller.value);
              final maxH = _dailyHours.reduce(math.max);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final isToday = i == 6;
                  final height = (_dailyHours[i] / maxH) * 50 * t;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: height.clamp(0.0, 50),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: isToday
                                ? [
                                    const Color(0xFFEC4899),
                                    const Color(0xFF8B5CF6),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.15),
                                    Colors.white.withValues(alpha: 0.06),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: isToday
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFEC4899)
                                        .withValues(alpha: 0.3),
                                    blurRadius: 6,
                                    spreadRadius: -2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _dayLabels[i],
                        style: GoogleFonts.outfit(
                          color: isToday
                              ? const Color(0xFFEC4899).withValues(alpha: 0.8)
                              : Colors.white.withValues(alpha: 0.3),
                          fontSize: 9,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 14),

          // Top apps breakdown
          ..._topApps.map((app) {
            final fraction = app.hours / _todayHours;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(app.icon, color: app.color.withValues(alpha: 0.7), size: 12),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      app.name,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10,
                      ),
                    ),
                  ),
                  // Mini bar
                  Container(
                    width: 40,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: fraction.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: app.color.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${app.hours}h',
                    style: GoogleFonts.orbitron(
                      color: app.color.withValues(alpha: 0.7),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AppUsage {
  final String name;
  final double hours;
  final Color color;
  final IconData icon;
  const _AppUsage(this.name, this.hours, this.color, this.icon);
}
