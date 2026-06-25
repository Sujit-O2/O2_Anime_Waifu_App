import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AgeCalculator extends StatefulWidget {
  const AgeCalculator({super.key});

  @override
  State<AgeCalculator> createState() => _AgeCalculatorState();
}

class _AgeCalculatorState extends State<AgeCalculator> {
  DateTime _birthDate = DateTime(2000, 1, 1);
  int _years = 0;
  int _months = 0;
  int _days = 0;
  int _totalDays = 0;
  int _totalHours = 0;
  int _totalMinutes = 0;
  String _zodiac = '';
  String _dayOfWeek = '';

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  void _calculate() {
    final now = DateTime.now();
    int years = now.year - _birthDate.year;
    int months = now.month - _birthDate.month;
    int days = now.day - _birthDate.day;

    if (days < 0) {
      months--;
      days += DateTime(now.year, now.month, 0).day;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    final totalDays = now.difference(_birthDate).inDays;
    final totalHours = now.difference(_birthDate).inHours;
    final totalMinutes = now.difference(_birthDate).inMinutes;

    setState(() {
      _years = years;
      _months = months;
      _days = days;
      _totalDays = totalDays;
      _totalHours = totalHours;
      _totalMinutes = totalMinutes;
      _zodiac = _getZodiac(_birthDate);
      _dayOfWeek = _getDayOfWeek(_birthDate);
    });
  }

  String _getZodiac(DateTime date) {
    final day = date.day;
    final month = date.month;
    if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) return 'Aquarius';
    if ((month == 2 && day >= 19) || (month == 3 && day <= 20)) return 'Pisces';
    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) return 'Aries';
    if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) return 'Taurus';
    if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) return 'Gemini';
    if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) return 'Cancer';
    if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) return 'Leo';
    if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) return 'Virgo';
    if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) return 'Libra';
    if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) return 'Scorpio';
    if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) return 'Sagittarius';
    return 'Capricorn';
  }

  String _getDayOfWeek(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFAA00FF).withValues(alpha: 0.06),
              const Color(0xFF00D1FF).withValues(alpha: 0.03),
            ],
          ),
          border: Border.all(color: const Color(0xFFAA00FF).withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cake_rounded,
                  color: const Color(0xFFAA00FF).withValues(alpha: 0.6), size: 16),
                const SizedBox(width: 8),
                Text(
                  'AGE CALCULATOR',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: const Color(0xFFAA00FF).withValues(alpha: 0.7),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Date picker
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _birthDate,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.dark(
                          primary: Color(0xFFAA00FF),
                          surface: Color(0xFF1A0033),
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  setState(() => _birthDate = picked);
                  _calculate();
                }
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withValues(alpha: 0.04),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                      color: const Color(0xFFAA00FF).withValues(alpha: 0.6), size: 18),
                    const SizedBox(width: 10),
                    Text(
                      '${_birthDate.day}/${_birthDate.month}/${_birthDate.year} ($_dayOfWeek)',
                      style: GoogleFonts.outfit(
                        fontSize: 14, color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.edit_rounded,
                      color: Colors.white.withValues(alpha: 0.3), size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Age display
            Center(
              child: Text(
                '$_years years, $_months months, $_days days',
                style: GoogleFonts.outfit(
                  fontSize: 16, fontWeight: FontWeight.w600,
                  color: const Color(0xFFAA00FF),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Stats
            _StatRow(label: 'Total Days', value: '$_totalDays',
              color: const Color(0xFF00D1FF)),
            const SizedBox(height: 6),
            _StatRow(label: 'Total Hours', value: '$_totalHours',
              color: const Color(0xFF4CAF50)),
            const SizedBox(height: 6),
            _StatRow(label: 'Total Minutes', value: '$_totalMinutes',
              color: const Color(0xFFFF9800)),
            const SizedBox(height: 6),
            _StatRow(label: 'Zodiac', value: _zodiac,
              color: const Color(0xFFFF0057)),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.outfit(
          fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
        Text(value, style: GoogleFonts.orbitron(
          fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}
