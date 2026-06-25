import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LargeClock extends StatefulWidget {
  const LargeClock({super.key});

  @override
  State<LargeClock> createState() => _LargeClockState();
}

class _LargeClockState extends State<LargeClock> {
  late Timer _timer;
  String _hours = '';
  String _minutes = '';
  String _seconds = '';
  String _ampm = '';
  String _date = '';

  @override
  void initState() {
    super.initState();
    _update();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _update());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _update() {
    final now = DateTime.now();
    final h = now.hour;
    _ampm = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    _hours = h12.toString().padLeft(2, ' ');
    _minutes = now.minute.toString().padLeft(2, '0');
    _seconds = now.second.toString().padLeft(2, '0');

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    _date = '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Time
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _hours,
                style: GoogleFonts.outfit(
                  fontSize: 72,
                  fontWeight: FontWeight.w200,
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 1,
                ),
              ),
              Text(
                ':',
                style: GoogleFonts.outfit(
                  fontSize: 56,
                  fontWeight: FontWeight.w200,
                  color: Colors.white.withValues(alpha: 0.4),
                  height: 1,
                ),
              ),
              Text(
                _minutes,
                style: GoogleFonts.outfit(
                  fontSize: 72,
                  fontWeight: FontWeight.w200,
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 1,
                ),
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ampm,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFFF0057).withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    _seconds,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const Spacer(),

          // Date
          Text(
            _date,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
