import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// WorldClockWidget — Shows time in multiple time zones with premium glass UI.
class WorldClockWidget extends StatefulWidget {
  const WorldClockWidget({super.key});

  @override
  State<WorldClockWidget> createState() => _WorldClockWidgetState();
}

class _WorldClockWidgetState extends State<WorldClockWidget> {
  DateTime _now = DateTime.now();
  Timer? _timer;
  late final int _localOffset;

  late final List<_ClockZone> _zones;

  @override
  void initState() {
    super.initState();
    _localOffset = DateTime.now().timeZoneOffset.inHours;
    _zones = [
      _ClockZone('Local', _localOffset, '🏠'),
      const _ClockZone('Tokyo', 9, '🇯🇵'),
      const _ClockZone('New York', -5, '🗽'),
      const _ClockZone('London', 0, '🇬🇧'),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.05),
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
            final utc = _now.toUtc();
            final displayTime = utc.add(Duration(hours: zone.offset));
            final timeStr =
                '${displayTime.hour.toString().padLeft(2, '0')}:${displayTime.minute.toString().padLeft(2, '0')}';
            final isNoon = displayTime.hour >= 12;
            final dotColor = isNoon
                ? const Color(0xFFF59E0B)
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
  final int offset;
  final String emoji;
  const _ClockZone(this.name, this.offset, this.emoji);
}
