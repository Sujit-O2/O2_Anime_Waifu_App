import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';

/// HabitTrackerWidget — Daily checkmarks with streak counters.
///
/// Premium glass card showing daily habits with animated checkmarks and streaks.
class HabitTrackerWidget extends StatefulWidget {
  const HabitTrackerWidget({super.key});

  @override
  State<HabitTrackerWidget> createState() => _HabitTrackerWidgetState();
}

class _HabitTrackerWidgetState extends State<HabitTrackerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final Map<String, bool> _habits = {
    'Exercise': false,
    'Reading': false,
    'Meditate': false,
    'Hydrate': false,
    'Code': false,
  };
  final Map<String, int> _streaks = {};
  final Map<String, Color> _habitColors = {
    'Exercise': const Color(0xFFFF2D6F),
    'Reading': const Color(0xFF8B5CF6),
    'Meditate': const Color(0xFF06B6D4),
    'Hydrate': const Color(0xFF10B981),
    'Code': const Color(0xFFF59E0B),
  };
  final Map<String, IconData> _habitIcons = {
    'Exercise': Icons.fitness_center_rounded,
    'Reading': Icons.auto_stories_rounded,
    'Meditate': Icons.self_improvement_rounded,
    'Hydrate': Icons.water_drop_rounded,
    'Code': Icons.code_rounded,
  };

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
    _loadHabits();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadHabits() async {
    try {
      final saved = await LauncherMemoryService.instance.getPreference('habits_data');
      if (saved != null && mounted) {
        final parts = saved.split('|');
        String? datePart;
        for (final part in parts) {
          final kv = part.split(':');
          if (kv.length == 3 && _habits.containsKey(kv[0])) {
            _habits[kv[0]] = kv[1] == 'true';
            _streaks[kv[0]] = int.tryParse(kv[2]) ?? 0;
          } else if (kv.length == 1 && part.contains('-')) {
            datePart = part;
          } else if (kv.length == 2 && kv[0] == '_date') {
            datePart = kv[1];
          }
        }
        if (datePart != null && datePart != _todayKey()) {
          _streaks.clear();
          _habits.updateAll((_, __) => false);
        }
        setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _saveHabits() async {
    try {
      final data = _habits.entries.map((e) =>
        '${e.key}:${e.value}:${_streaks[e.key] ?? 0}'
      ).join('|');
      await LauncherMemoryService.instance.setPreference('habits_data', '$data|_date:$_todayKey()');
    } catch (_) {}
  }

  String _todayKey() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _toggleHabit(String habit) {
    HapticFeedback.lightImpact();
    setState(() {
      _habits[habit] = !(_habits[habit] ?? false);
      if (_habits[habit]!) {
        _streaks[habit] = (_streaks[habit] ?? 0) + 1;
      } else {
        _streaks[habit] = ((_streaks[habit] ?? 1) - 1).clamp(0, 999);
      }
    });
    _saveHabits();
  }

  int get _completedCount => _habits.values.where((v) => v).length;
  double get _completionRate => _completedCount / _habits.length;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF10B981).withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.04),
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
                width: 22, height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF10B981).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'HABITS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              // Completion counter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_completedCount/${_habits.length}',
                  style: GoogleFonts.orbitron(
                    color: const Color(0xFF10B981).withValues(alpha: 0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _completionRate,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: 12),

          // Habit items
          ..._habits.entries.map((entry) {
            final color = _habitColors[entry.key]!;
            final streak = _streaks[entry.key] ?? 0;
            final isDone = entry.value;

            return GestureDetector(
              onTap: () => _toggleHabit(entry.key),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        // Animated checkmark circle
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDone
                                ? color.withValues(alpha: 0.2)
                                : Colors.white.withValues(alpha: 0.04),
                            border: Border.all(
                              color: isDone
                                  ? color.withValues(alpha: 0.4)
                                  : Colors.white.withValues(alpha: 0.1),
                              width: 1,
                            ),
                          ),
                          child: isDone
                              ? Icon(Icons.check_rounded, color: color, size: 14)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        // Icon
                        Icon(
                          _habitIcons[entry.key],
                          color: isDone
                              ? color.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.25),
                          size: 14,
                        ),
                        const SizedBox(width: 8),
                        // Name
                        Expanded(
                          child: Text(
                            entry.key,
                            style: GoogleFonts.outfit(
                              color: isDone
                                  ? Colors.white.withValues(alpha: 0.8)
                                  : Colors.white.withValues(alpha: 0.4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              decorationColor: color.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        // Streak badge
                        if (streak > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🔥',
                                  style: TextStyle(fontSize: 8),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$streak',
                                  style: GoogleFonts.orbitron(
                                    color: color.withValues(alpha: 0.8),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
