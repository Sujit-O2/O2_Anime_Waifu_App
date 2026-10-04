import 'package:flutter/material.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class BatteryPainter extends CustomPainter {
  final double level;
  final bool isCharging;

  BatteryPainter({required this.level, required this.isCharging});

  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 2, size.width * 0.85, size.height - 4),
      const Radius.circular(2),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Tip
    final tipPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.88,
          size.height * 0.3,
          size.width * 0.1,
          size.height * 0.4,
        ),
        const Radius.circular(1),
      ),
      tipPaint,
    );

    // Fill
    final fillColor = level > 0.2
        ? (isCharging ? LauncherColors.green : Colors.greenAccent)
        : Colors.redAccent;
    final fillPaint = Paint()..color = fillColor;
    final fillWidth = (size.width * 0.82) * level.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1.5, 3.5, fillWidth, size.height - 7),
        const Radius.circular(1),
      ),
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(BatteryPainter old) =>
      old.level != level || old.isCharging != isCharging;
}
