import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/frosted_pill.dart';
import 'package:anime_waifu/widgets/launcher/battery_painter.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class LauncherTopBar extends StatelessWidget {
  final DateTime now;
  final AnimationController colonController;
  final BatteryInfo batteryInfo;
  final int notificationCount;
  final VoidCallback? onOpenNotifications;

  const LauncherTopBar({
    super.key,
    required this.now,
    required this.colonController,
    required this.batteryInfo,
    required this.notificationCount,
    this.onOpenNotifications,
  });

  // TODO(#102) Consolidate responsive padding — extracted to helper.
  // Previously duplicated as `MediaQuery.sizeOf(context).width < 380 ? 16 : 20`.
  static const double _narrowBreakpoint = 380.0;
  static const double _padNarrow = 16.0;
  static const double _padWide = 20.0;
  static double _getHPad(BuildContext c) =>
      MediaQuery.sizeOf(c).width < _narrowBreakpoint ? _padNarrow : _padWide;

  @override
  Widget build(BuildContext context) {
    final hourStr = now.hour.toString().padLeft(2, '0');
    final minStr = now.minute.toString().padLeft(2, '0');
    final dateStr = '${now.day}/${now.month}/${now.year}';
    final hPad = _getHPad(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            // Clock
            AnimatedBuilder(
              animation: colonController,
              builder: (_, _) {
                final colonOpacity = 0.4 + colonController.value * 0.6;
                return RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$hourStr:',
                        style: GoogleFonts.orbitron(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      TextSpan(
                        text: minStr,
                        style: GoogleFonts.orbitron(
                          color: Colors.white.withValues(
                            alpha: colonOpacity * 0.9,
                          ),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            Text(
              dateStr,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),

            const Spacer(),

            // Battery
            if (batteryInfo.level >= 0)
              FrostedPill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 14,
                      child: CustomPaint(
                        painter: BatteryPainter(
                          level: batteryInfo.level / 100,
                          isCharging: batteryInfo.isCharging,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${batteryInfo.level}%',
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            // Notification badge
            if (notificationCount > 0) ...[
              const SizedBox(width: 8),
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
                        color: LauncherColors.accent.withValues(alpha: 0.5),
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
