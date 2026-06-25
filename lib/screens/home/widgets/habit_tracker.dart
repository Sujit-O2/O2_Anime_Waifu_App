import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HabitTracker extends StatefulWidget {
  const HabitTracker({super.key});

  @override
  State<HabitTracker> createState() => _HabitTrackerState();
}

class _HabitTrackerState extends State<HabitTracker> {
  Map<String, List<bool>> _habits = {};
  final _habitController = TextEditingController();

  static const _defaultHabits = [
    'Exercise',
    'Read',
    'Meditate',
    'Code',
    'Water 8 cups',
  ];

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  @override
  void dispose() {
    _habitController.dispose();
    super.dispose();
  }

  Future<void> _loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('habits_data');
    if (saved != null && saved.isNotEmpty) {
      // Parse simple format: "habit|1,0,1,1,0;"
      final map = <String, List<bool>>{};
      final entries = saved.split(';');
      for (final entry in entries) {
        if (entry.isEmpty) continue;
        final parts = entry.split('|');
        if (parts.length == 2) {
          map[parts[0]] = parts[1]
              .split(',')
              .map((e) => e == '1')
              .toList();
        }
      }
      if (mounted) setState(() => _habits = map);
    } else {
      // Default habits with random last 7 days
      final map = <String, List<bool>>{};
      for (final h in _defaultHabits) {
        map[h] = List.generate(7, (_) => false);
      }
      if (mounted) setState(() => _habits = map);
    }
  }

  Future<void> _saveHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final sb = StringBuffer();
    for (final entry in _habits.entries) {
      final values = entry.value.map((e) => e ? '1' : '0').join(',');
      sb.write('${entry.key}|$values;');
    }
    await prefs.setString('habits_data', sb.toString());
  }

  void _addHabit() {
    if (_habitController.text.trim().isEmpty) return;
    setState(() {
      _habits[_habitController.text.trim()] = List.generate(7, (_) => false);
      _habitController.clear();
    });
    _saveHabits();
  }

  void _toggleDay(String habit, int day) {
    setState(() => _habits[habit]![day] = !_habits[habit]![day]!);
    _saveHabits();
  }

  void _removeHabit(String habit) {
    setState(() => _habits.remove(habit));
    _saveHabits();
  }

  int _streak(String habit) {
    final days = _habits[habit] ?? [];
    int streak = 0;
    for (int i = days.length - 1; i >= 0; i--) {
      if (days[i]) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  String _dayLabel(int index) {
    final now = DateTime.now();
    final day = now.subtract(Duration(days: 6 - index));
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return labels[day.weekday - 1];
  }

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
                Icons.check_circle_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'HABITS',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              Text(
                '${_habits.values.where((d) => d.last).length}/${_habits.length} today',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Header row with day labels
          if (_habits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const SizedBox(width: 100),
                  ...List.generate(7, (i) => Expanded(
                    child: Center(
                      child: Text(
                        _dayLabel(i),
                        style: GoogleFonts.outfit(
                          fontSize: 9,
                          color: i == 6
                              ? const Color(0xFF00D1FF)
                              : Colors.white.withValues(alpha: 0.3),
                          fontWeight: i == 6 ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                  )),
                  const SizedBox(width: 30),
                ],
              ),
            ),
          // Habit rows
          ..._habits.entries.toList().asMap().entries.map((entry) {
            final habit = entry.value.value;
            final days = entry.value.value;
            final streak = _streak(habit);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: GestureDetector(
                      onLongPress: () => _removeHabit(habit),
                      child: Text(
                        habit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                  ...List.generate(7, (day) => Expanded(
                    child: GestureDetector(
                      onTap: () => _toggleDay(habit, day),
                      child: Center(
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: days[day]
                                ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.04),
                            border: Border.all(
                              color: days[day]
                                  ? const Color(0xFF4CAF50).withValues(alpha: 0.5)
                                  : Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: days[day]
                              ? const Icon(Icons.check_rounded,
                                  color: Color(0xFF4CAF50), size: 14)
                              : null,
                        ),
                      ),
                    ),
                  )),
                  SizedBox(
                    width: 30,
                    child: streak > 0
                        ? Text(
                            '$streak',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFFF9800),
                            ),
                          )
                        : const SizedBox(),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          // Add habit
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _habitController,
                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
                  decoration: InputDecoration(
                    hintText: 'New habit...',
                    hintStyle: GoogleFonts.outfit(
                      fontSize: 12, color: Colors.white24),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.04),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: (_) => _addHabit(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _addHabit,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                  ),
                  child: Icon(Icons.add_rounded,
                    color: const Color(0xFF4CAF50), size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
