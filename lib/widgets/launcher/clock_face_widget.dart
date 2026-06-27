import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ClockFaceWidget — Analog clock with animated second hand and dual timezone.
///
/// Premium glass card with real-time animated clock face and second timezone.
class ClockFaceWidget extends StatefulWidget {
  const ClockFaceWidget({super.key});

  @override
  State<ClockFaceWidget> createState() => _ClockFaceWidgetState();
}

class _ClockFaceWidgetState extends State<ClockFaceWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _secondController;
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _secondController = AnimationController(
      duration: const Duration(seconds: 60),
      vsync: this,
    )..repeat();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _secondController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localHour = _now.hour;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF3B82F6).withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.04),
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
          Row(
            children: [
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.watch_rounded,
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'CLOCK',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Analog clock face
          Center(
            child: AnimatedBuilder(
              animation: _secondController,
              builder: (context, _) {
                return CustomPaint(
                  size: const Size(100, 100),
                  painter: _ClockPainter(
                    hour: _now.hour,
                    minute: _now.minute,
                    second: _now.second,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Dual timezone display
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _timezonePill(
                label: 'LOCAL',
                time: '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}',
                color: const Color(0xFF3B82F6),
                active: true,
              ),
              _timezonePill(
                label: 'UTC+7',
                time: '${localHour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}',
                color: const Color(0xFF8B5CF6),
                active: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timezonePill({
    required String label,
    required String time,
    required Color color,
    required bool active,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? color.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: color.withValues(alpha: 0.6),
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            time,
            style: GoogleFonts.orbitron(
              color: active ? color.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final int hour;
  final int minute;
  final int second;

  _ClockPainter({required this.hour, required this.minute, required this.second});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Clock face background
    final facePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.06),
          Colors.white.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, facePaint);

    // Clock border
    final borderPaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, borderPaint);

    // Hour markers
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final isMain = i % 3 == 0;
      final outerR = radius - (isMain ? 10 : 6);
      final innerR = radius - (isMain ? 16 : 11);
      final markerPaint = Paint()
        ..color = isMain
            ? Colors.white.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = isMain ? 2 : 1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx + outerR * math.cos(angle), center.dy + outerR * math.sin(angle)),
        Offset(center.dx + innerR * math.cos(angle), center.dy + innerR * math.sin(angle)),
        markerPaint,
      );
    }

    // Hour hand
    final hourAngle = ((hour % 12) + minute / 60) * 30 - 90;
    final hourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final hourLength = radius * 0.5;
    canvas.drawLine(
      center,
      Offset(
        center.dx + hourLength * math.cos(hourAngle * math.pi / 180),
        center.dy + hourLength * math.sin(hourAngle * math.pi / 180),
      ),
      hourPaint,
    );

    // Minute hand
    final minuteAngle = (minute + second / 60) * 6 - 90;
    final minutePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final minuteLength = radius * 0.7;
    canvas.drawLine(
      center,
      Offset(
        center.dx + minuteLength * math.cos(minuteAngle * math.pi / 180),
        center.dy + minuteLength * math.sin(minuteAngle * math.pi / 180),
      ),
      minutePaint,
    );

    // Second hand
    final secondAngle = second * 6 - 90;
    final secondPaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final secondLength = radius * 0.8;
    canvas.drawLine(
      center,
      Offset(
        center.dx + secondLength * math.cos(secondAngle * math.pi / 180),
        center.dy + secondLength * math.sin(secondAngle * math.pi / 180),
      ),
      secondPaint,
    );

    // Center dot
    final centerPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF3B82F6),
          const Color(0xFF3B82F6).withValues(alpha: 0.3),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 3));
    canvas.drawCircle(center, 3, centerPaint);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => true;
}
