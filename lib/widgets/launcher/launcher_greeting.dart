import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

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
    final pcc =
        WaifuProfiles.currentPetName[0].toUpperCase() +
        WaifuProfiles.currentPetName.substring(1);
    if (hour >= 5 && hour < 12) return 'Rise and shine, $pcc ♡';
    if (hour >= 12 && hour < 17) return 'Missed me, $pcc?';
    if (hour >= 17 && hour < 21) return 'Welcome home, $pcc ♡';
    return 'Still awake, $pcc?';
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
                  _greetingIconColor.withValues(alpha: 0.6),
                ],
              ).createShader(bounds),
              child: Icon(_greetingIcon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    AppPalette.cFFE8E0FF,
                    LauncherColors.accent,
                    LauncherColors.secondary,
                  ],
                ).createShader(bounds),
                child: Text(
                  '$greeting, ${userName.isNotEmpty ? userName : WaifuProfiles.currentPetName[0].toUpperCase() + WaifuProfiles.currentPetName.substring(1)}',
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
