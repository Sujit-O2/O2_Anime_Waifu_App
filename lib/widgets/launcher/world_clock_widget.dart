import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// WorldClockWidget — Shows time in multiple time zones with premium glass UI.
class WorldClockWidget extends StatefulWidget {
  const WorldClockWidget({super.key});

  @override
  State<WorldClockWidget> createState() => _WorldClockWidgetState();
}

class _WorldClockWidgetState extends State<WorldClockWidget> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  // IANA timezone names → correct DST-aware time via the `timezone` package.
  // 'local' and 'utc' are handled specially below.
  late final List<_ClockZone> _zones;

  @override
  void initState() {
    super.initState();
    _zones = const [
      _ClockZone('Local', 'local', '🏠'),
      _ClockZone('Tokyo', 'Asia/Tokyo', '🇯🇵'),
      _ClockZone('New York', 'America/New_York', '🗽'),
      _ClockZone('London', 'Europe/London', '🇬🇧'),
      _ClockZone('UTC', 'utc', '🌐'),
    ];
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime _timeInZone(String zoneId) {
    if (zoneId == 'local') return _now;
    if (zoneId == 'utc') return _now.toUtc();
    try {
      return tz.TZDateTime.now(tz.getLocation(zoneId));
    } catch (_) {
      // tz DB not initialised or unknown zone — fall back to UTC.
      return _now.toUtc();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.public_rounded,
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'WORLD CLOCK',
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
          ...(_zones.map((zone) {
            final displayTime = _timeInZone(zone.zoneId);
            final timeStr =
                '${displayTime.hour.toString().padLeft(2, '0')}:${displayTime.minute.toString().padLeft(2, '0')}';
            final isNoon = displayTime.hour >= 12;
            final dotColor = isNoon
                ? LauncherColors.gold
                : const Color(0xFF3B82F6);

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                      boxShadow: [
                        BoxShadow(
                          color: dotColor.withValues(alpha: 0.4),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${zone.emoji} ${zone.name}',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Text(
                    timeStr,
                    style: GoogleFonts.orbitron(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          })),
        ],
      ),
    );
  }
}

class _ClockZone {
  final String name;
  final String zoneId; // IANA name, or 'local' / 'utc'
  final String emoji;
  const _ClockZone(this.name, this.zoneId, this.emoji);
}
