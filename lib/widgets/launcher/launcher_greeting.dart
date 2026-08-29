import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

class LauncherGreeting extends StatelessWidget {
  final String greeting;
  final String userName;
  final DateTime now;

  const LauncherGreeting({
    super.key,
    required this.greeting,
    required this.userName,
    required this.now,
  });

  String get _waifuSubtitle {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return 'Rise and shine, Darling ♡';
    if (hour >= 12 && hour < 17) return 'Missed me, Darling?';
    if (hour >= 17 && hour < 21) return 'Welcome home, Darling ♡';
    return 'Still awake, Darling?';
  }

  IconData get _greetingIcon {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return Icons.wb_sunny_rounded;
    if (hour >= 12 && hour < 17) return Icons.wb_sunny_outlined;
    if (hour >= 17 && hour < 21) return Icons.nights_stay_rounded;
    return Icons.bedtime_rounded;
  }

  Color get _greetingIconColor {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return LauncherColors.gold;
    if (hour >= 12 && hour < 17) return LauncherColors.orange;
    if (hour >= 17 && hour < 21) return LauncherColors.secondary;
    return LauncherColors.chipGray;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Time-aware greeting icon
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [
                  _greetingIconColor,
                  _greetingIconColor.withValues(alpha: 0.6)
                ],
              ).createShader(bounds),
              child: Icon(_greetingIcon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    Color(0xFFE8E0FF),
                    LauncherColors.accent,
                    LauncherColors.secondary
                  ],
                ).createShader(bounds),
                child: Text(
                  '$greeting, ${userName.isNotEmpty ? userName : 'Darling'}',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _waifuSubtitle,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 15,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
