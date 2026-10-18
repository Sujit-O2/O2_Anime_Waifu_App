import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// Top bar extracted verbatim from `O2LauncherHome._buildTopBar`.
///
/// BEAST frosted glass pill: customize affordance (left), Orbitron time with
/// blinking colon, muted date, battery pill (right), notification badge.
/// All state is passed via constructor params; no logic changes.
class LauncherTopBar extends StatelessWidget {
  final DateTime now;
  final BatteryInfo batteryInfo;
  final int notificationCount;
  final AnimationController colonController;
  final VoidCallback onCustomize;
  final VoidCallback onOpenNotifications;

  const LauncherTopBar({
    super.key,
    required this.now,
    required this.batteryInfo,
    required this.notificationCount,
    required this.colonController,
    required this.onCustomize,
    required this.onOpenNotifications,
  });

  // Mirrors `_O2LauncherHomeState.getHorizontalPadding` (380 breakpoint).
  static const double _narrowBreakpoint = 380.0;
  static const double _hPadNarrow = 16.0;
  static const double _hPadWide = 20.0;
  static double _hPad(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _narrowBreakpoint
      ? _hPadNarrow
      : _hPadWide;

  @override
  Widget build(BuildContext context) {
    final hourStr = now.hour.toString().padLeft(2, '0');
    final minStr = now.minute.toString().padLeft(2, '0');
    final dateStr = '${now.day}/${now.month}/${now.year}';
    final hPad = _hPad(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            // Customize icon — LEFT side
            Tooltip(
              message:
                  'Hold & drag any section to rearrange. Tap to customize.',
              waitDuration: const Duration(milliseconds: 600),
              child: GestureDetector(
                onTap: onCustomize,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        LauncherColors.secondary.withValues(alpha: 0.14),
                        LauncherColors.accent.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 0.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: LauncherColors.secondary,
                    size: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Orbitron time with blinking colon
            AnimatedBuilder(
              animation: colonController,
              builder: (_, _) {
                final colonOpacity = 0.35 + colonController.value * 0.65;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hourStr,
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      ':',
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: colonOpacity),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      minStr,
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(width: 8),
            Text(
              dateStr,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            // Battery — far RIGHT side
            if (batteryInfo.level >= 0) ...[
              _FrostedPill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 14,
                      child: CustomPaint(
                        painter: _BatteryPainter(
                          level: batteryInfo.level / 100,
                          isCharging: batteryInfo.isCharging,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${batteryInfo.level}%',
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
            // Notification badge
            if (notificationCount > 0) ...[
              GestureDetector(
                onTap: onOpenNotifications,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        LauncherColors.accent,
                        LauncherColors.accentSoft,
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: LauncherColors.accent.withValues(alpha: 0.45),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      notificationCount > 9 ? '9+' : '$notificationCount',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FrostedPill extends StatelessWidget {
  final Widget child;
  const _FrostedPill({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.5,
        ),
      ),
      child: child,
    );
  }
}

class _BatteryPainter extends CustomPainter {
  final double level;
  final bool isCharging;
  _BatteryPainter({required this.level, required this.isCharging});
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
  bool shouldRepaint(_BatteryPainter old) =>
      old.level != level || old.isCharging != isCharging;
}
