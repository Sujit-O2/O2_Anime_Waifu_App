import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class ConfettiPainter extends CustomPainter {
  final double progress;

  ConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final colors = [
      LauncherColors.accent,
      LauncherColors.secondary,
      LauncherColors.cyan,
      LauncherColors.gold,
      LauncherColors.green,
      LauncherColors.accentSoft,
      const Color(0xFFA855F7),
    ];

    for (int i = 0; i < 40; i++) {
      final startX = size.width * 0.5;
      final startY = size.height * 0.35;
      final angle = (i / 40) * 2 * math.pi + random.nextDouble() * 0.5;
      final velocity = 100 + random.nextDouble() * 200;
      final gravity = 300 * progress * progress;
      final t = progress;

      final x = startX + math.cos(angle) * velocity * t;
      final y = startY + math.sin(angle) * velocity * t * 0.6 + gravity;
      final rotation = t * (random.nextDouble() * 6 - 3);
      final opacity = (1.0 - t) * 0.9;

      if (opacity <= 0) continue;

      final color = colors[i % colors.length];
      final particleSize = 3.0 + random.nextDouble() * 4;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      if (i % 3 == 0) {
        // Rectangle confetti
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particleSize * 2,
              height: particleSize,
            ),
            const Radius.circular(1),
          ),
          paint,
        );
      } else if (i % 3 == 1) {
        // Circle confetti
        canvas.drawCircle(Offset.zero, particleSize / 2, paint);
      } else {
        // Triangle confetti
        final path = Path()
          ..moveTo(0, -particleSize / 2)
          ..lineTo(particleSize / 2, particleSize / 2)
          ..lineTo(-particleSize / 2, particleSize / 2)
          ..close();
        canvas.drawPath(path, paint);
      }

      // Glow effect
      if (i % 5 == 0) {
        final glowPaint = Paint()
          ..shader =
              RadialGradient(
                colors: [
                  color.withValues(alpha: opacity * 0.3),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromCircle(center: Offset.zero, radius: particleSize * 2),
              );
        canvas.drawCircle(Offset.zero, particleSize * 2, glowPaint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.progress != progress;
}
