import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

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
    'Exercise': LauncherColors.accent,
    'Reading': LauncherColors.secondary,
    'Meditate': LauncherColors.cyan,
    'Hydrate': GlassAccents.green,
    'Code': LauncherColors.gold,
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
      final saved = await LauncherMemoryService.instance.getPreference(
        'habits_data',
      );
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
          _habits.updateAll((_, _) => false);
        }
        setState(() {});
      }
    } catch (e, st) {
      AppLogger.warn('HabitTrackerWidget', 'Caught: $e', e, st);
    }
  }

  Future<void> _saveHabits() async {
    try {
      final data = _habits.entries
          .map((e) => '${e.key}:${e.value}:${_streaks[e.key] ?? 0}')
          .join('|');
      await LauncherMemoryService.instance.setPreference(
        'habits_data',
        '$data|_date:${_todayKey()}',
      );
    } catch (e, st) {
      AppLogger.warn('HabitTrackerWidget', 'Caught: $e', e, st);
    }
  }

  String _todayKey() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _toggleHabit(String habit) {
    HapticGate.run(HapticFeedback.lightImpact);
    final nextVal = !(_habits[habit] ?? false);
    setState(() {
      _habits[habit] = nextVal;
      if (nextVal) {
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
    return PremiumGlassCard(
      accentColor: GlassAccents.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Row(
            children: [
              const GlassCardHeader(
                title: 'HABITS',
                icon: Icons.check_circle_rounded,
                accentColor: GlassAccents.green,
              ),
              const Spacer(),
              // Completion counter
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LauncherWidgetSpacing.small,
                  vertical: LauncherWidgetSpacing.tiny - 1,
                ),
                decoration: BoxDecoration(
                  color: GlassAccents.green.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(
                    LauncherWidgetSpacing.radiusSmall,
                  ),
                ),
                child: Text(
                  '$_completedCount/${_habits.length}',
                  style: GoogleFonts.orbitron(
                    color: GlassAccents.green.withValues(alpha: 0.8),
                    fontSize: LauncherWidgetSpacing.fontSmall,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Progress bar ─────────────────────────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _completionRate,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation(AppPalette.cFF10B981),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.medium),

          // ── Habit items ──────────────────────────────────────────────────
          ..._habits.entries.map((entry) {
            final color = _habitColors[entry.key] ?? AppPalette.cFF10B981;
            final streak = _streaks[entry.key] ?? 0;
            final isDone = entry.value;

            return GestureDetector(
              onTap: () => _toggleHabit(entry.key),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: LauncherWidgetSpacing.itemSpacing - 2,
                    ),
                    child: Row(
                      children: [
                        // Animated checkmark circle
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: LauncherWidgetSpacing.iconContainerSmall,
                          height: LauncherWidgetSpacing.iconContainerSmall,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDone
                                ? color.withValues(alpha: 0.20)
                                : Colors.white.withValues(alpha: 0.04),
                            border: Border.all(
                              color: isDone
                                  ? color.withValues(alpha: 0.40)
                                  : Colors.white.withValues(alpha: 0.10),
                              width: 1,
                            ),
                          ),
                          child: isDone
                              ? Icon(
                                  Icons.check_rounded,
                                  color: color,
                                  size: LauncherWidgetSpacing.iconSmall + 1,
                                )
                              : null,
                        ),
                        const SizedBox(width: LauncherWidgetSpacing.small),
                        // Icon
                        Icon(
                          _habitIcons[entry.key],
                          color: isDone
                              ? color.withValues(alpha: 0.70)
                              : Colors.white.withValues(alpha: 0.25),
                          size: LauncherWidgetSpacing.iconSmall + 1,
                        ),
                        const SizedBox(width: LauncherWidgetSpacing.small),
                        // Name
                        Expanded(
                          child: Text(
                            entry.key,
                            style: GoogleFonts.outfit(
                              color: isDone
                                  ? Colors.white.withValues(alpha: 0.80)
                                  : Colors.white.withValues(alpha: 0.40),
                              fontSize: LauncherWidgetSpacing.fontBody,
                              fontWeight: FontWeight.w500,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: color.withValues(alpha: 0.40),
                            ),
                          ),
                        ),
                        // Streak badge
                        if (streak > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: LauncherWidgetSpacing.small - 2,
                              vertical: LauncherWidgetSpacing.tiny - 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                LauncherWidgetSpacing.radiusTiny,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🔥',
                                  style: TextStyle(
                                    fontSize:
                                        LauncherWidgetSpacing.fontTiny - 1,
                                  ),
                                ),
                                const SizedBox(
                                  width: LauncherWidgetSpacing.tiny - 2,
                                ),
                                Text(
                                  '$streak',
                                  style: GoogleFonts.orbitron(
                                    color: color.withValues(alpha: 0.80),
                                    fontSize: LauncherWidgetSpacing.fontTiny,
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
