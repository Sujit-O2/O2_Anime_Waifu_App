import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WorldClock extends StatefulWidget {
  const WorldClock({super.key});

  @override
  State<WorldClock> createState() => _WorldClockState();
}

class _WorldClockState extends State<WorldClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  static const _cities = [
    _CityTime(name: 'New York', offset: -5, abbr: 'EST'),
    _CityTime(name: 'London', offset: 0, abbr: 'GMT'),
    _CityTime(name: 'Tokyo', offset: 9, abbr: 'JST'),
    _CityTime(name: 'Sydney', offset: 11, abbr: 'AEDT'),
    _CityTime(name: 'Dubai', offset: 4, abbr: 'GST'),
    _CityTime(name: 'Mumbai', offset: 5.5, abbr: 'IST'),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  DateTime _cityTime(double offset) {
    final utc = _now.toUtc();
    return utc.add(Duration(hours: offset.toInt(), minutes: (offset % 1 * 60).toInt()));
  }

  String _formatTime(DateTime time) {
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final m = time.minute.toString().padLeft(2, '0');
    final ampm = time.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  bool _isDaytime(DateTime time) => time.hour >= 6 && time.hour < 18;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.public_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'WORLD CLOCK',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              children: _cities.map((city) {
                final time = _cityTime(city.offset);
                final isDay = _isDaytime(time);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                        color: isDay
                            ? const Color(0xFFFF9800).withValues(alpha: 0.6)
                            : const Color(0xFFAA00FF).withValues(alpha: 0.6),
                        size: 16,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          city.name,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                      Text(
                        city.abbr,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _formatTime(time),
                        style: GoogleFonts.orbitron(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDay
                              ? const Color(0xFFFF9800)
                              : const Color(0xFFAA00FF),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityTime {
  final String name;
  final double offset;
  final String abbr;

  const _CityTime({
    required this.name,
    required this.offset,
    required this.abbr,
  });
}
