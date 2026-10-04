import 'package:anime_waifu/utils/app_logger.dart';
// TODO(#74,#298) Launcher God Object extraction — this file was split from
// lib/screens/launcher/o2_launcher_home.dart (2800+ lines, #74).
// _buildBeastGreetingHero (280 lines) moved here to demonstrate incremental
// extraction. Future: split orb, search bar, today section, notifications
// into their own widget files (see _LauncherCustomizeSheet etc.).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// Premium glass hero greeting — previously `_O2LauncherHomeState._buildBeastGreetingHero`.
///
/// Extracted for #74 God class fix. Renders:
/// * Zero Two avatar + time-aware greeting ("Good morning/afternoon...")
/// * Waifu subtitle ("Rise and shine..." etc.)
/// * Two preview pills: today events count + weather/Zero Two OS.
///
/// Usage:
/// ```dart
/// LauncherGreetingHero(now: _now, userName: _userName, todayEvents: _todayEvents)
/// ```
class LauncherGreetingHero extends StatelessWidget {
  final DateTime now;
  final String userName;
  final List<CalendarEvent> todayEvents;

  const LauncherGreetingHero({
    super.key,
    required this.now,
    required this.userName,
    required this.todayEvents,
  });

  String _greeting(BuildContext context) {
    AppLocalizations? l10n;
    try {
      l10n = AppLocalizations.of(context);
    } catch (_, st) {
      l10n = null;
    }
    final hour = now.hour;
    if (l10n != null) {
      if (hour < 5) return l10n.greetingGoodNight;
      if (hour < 12) return l10n.greetingGoodMorning;
      if (hour < 17) return l10n.greetingGoodAfternoon;
      if (hour < 21) return l10n.greetingGoodEvening;
      return l10n.greetingGoodNight;
    }
    if (hour < 5) return 'Good night';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  String _waifuSubtitle(BuildContext context) {
    AppLocalizations? l10n;
    try {
      l10n = AppLocalizations.of(context);
    } catch (_, st) {
      l10n = null;
    }
    final hour = now.hour;
    if (l10n != null) {
      if (hour >= 5 && hour < 12) return l10n.waifuSubtitleMorning;
      if (hour >= 12 && hour < 17) return l10n.waifuSubtitleAfternoon;
      if (hour >= 17 && hour < 21) return l10n.waifuSubtitleEvening;
      return l10n.waifuSubtitleNight;
    }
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
    final profile = WaifuProfiles.current;
    final eventsCount = todayEvents.length;
    final hasEvents = eventsCount > 0;
    final nextEvent = hasEvents ? todayEvents.first : null;
    final nextTime = nextEvent != null
        ? '${nextEvent.start.hour.toString().padLeft(2, '0')}:${nextEvent.start.minute.toString().padLeft(2, '0')}'
        : null;
    final greeting = _greeting(context);
    final subtitle = _waifuSubtitle(context);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.09),
              Colors.white.withValues(alpha: 0.03),
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.10),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: profile.accentColor.withValues(alpha: 0.12),
              blurRadius: 24,
              spreadRadius: -10,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 20,
              spreadRadius: -10,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.18),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                profile.accentColor,
                                profile.accentColor.withValues(alpha: 0.55),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: profile.accentColor.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 16,
                                spreadRadius: -2,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(2),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: LauncherColors.darkSurface,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              WaifuProfiles.current.avatar,
                              cacheWidth: 300,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: LauncherColors.avatarFallback,
                                child: Icon(
                                  Icons.favorite_rounded,
                                  color: profile.accentColor.withValues(
                                    alpha: 0.9,
                                  ),
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _greetingIcon,
                                    color: _greetingIconColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ShaderMask(
                                      shaderCallback: (b) => LinearGradient(
                                        colors: [
                                          Colors.white,
                                          profile.accentColor,
                                          profile.accentColor.withValues(
                                            alpha: 0.65,
                                          ),
                                        ],
                                      ).createShader(b),
                                      child: Text(
                                        '$greeting, ${userName.isNotEmpty ? userName : WaifuProfiles.currentPetName[0].toUpperCase() + WaifuProfiles.currentPetName.substring(1)}',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.50),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: profile.accentColor.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.event_rounded,
                                    color: profile.accentColor,
                                    size: 14,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        hasEvents
                                            ? '$eventsCount today'
                                            : 'No events',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (hasEvents && nextEvent != null)
                                        Text(
                                          '${nextEvent.title} • $nextTime',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withValues(
                                              alpha: 0.38,
                                            ),
                                            fontSize: 10,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        )
                                      else
                                        Text(
                                          'All clear, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)} ♡',
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withValues(
                                              alpha: 0.38,
                                            ),
                                            fontSize: 10,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  profile.accentColor.withValues(alpha: 0.18),
                                  profile.accentColor.withValues(alpha: 0.06),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: profile.accentColor.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.wb_sunny_rounded,
                                    color: profile.accentColor,
                                    size: 14,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${profile.name} OS',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        hasEvents
                                            ? 'Tap for forecast'
                                            : 'Weather preview',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.38,
                                          ),
                                          fontSize: 10,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
