/// AM2 — Vector-style empty state (replaces tiny 48px icons).
///
/// A composed illustration: layered gradient orb + line-art arcs + a large
/// glyph, with title/subtitle and optional retry action. Screens should use
/// this instead of `Icon(..., size: 48)` placeholders.
library;

import 'package:anime_waifu/core/theme/o2_design_system.dart';
import 'package:flutter/material.dart';

class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color accent;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.accent = O2Colors.cyan,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: subtitle == null ? title : '$title. $subtitle',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(O2Spacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 148,
                height: 148,
                child: CustomPaint(
                  painter: _OrbitPainter(accent),
                  child: Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.28),
                            accent.withValues(alpha: 0.08),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(icon, color: accent, size: O2Dimensions.iconXl),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: O2Spacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: O2Typography.section(color: O2Colors.textPrimary),
              ),
              if (subtitle case final sub?) ...[
                const SizedBox(height: O2Spacing.xs),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: O2Typography.caption(color: O2Colors.textSecondary),
                ),
              ],
              if (actionLabel case final label? when onAction != null) ...[
                const SizedBox(height: O2Spacing.md),
                OutlinedButton(
                  style: O2Buttons.secondary(Theme.of(context).colorScheme),
                  onPressed: onAction,
                  child: Text(label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  final Color accent;
  _OrbitPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 3; i++) {
      final r = 52.0 + i * 12.0;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = accent.withValues(alpha: 0.16 - i * 0.04)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    // Sparkle dots on the outer orbit.
    final dot = Paint()..color = accent.withValues(alpha: 0.7);
    canvas.drawCircle(c + const Offset(58, -18), 3, dot);
    canvas.drawCircle(c + const Offset(-52, 30), 2.2, dot);
    canvas.drawCircle(c + const Offset(20, 64), 2.6, dot);
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.accent != accent;
}
