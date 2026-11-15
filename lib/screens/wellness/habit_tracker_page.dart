import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Habit Tracker — saves habits to Firestore (habits/{uid}) + local cache
/// Uses a local-first approach with background Firestore sync
List<Map<String, dynamic>> _decodeHabits(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  } catch (_) { /* skip corrupt stored entry; keep defaults */ }
  return [];
}

class HabitTrackerPage extends StatefulWidget {
  const HabitTrackerPage({super.key});
  @override
  State<HabitTrackerPage> createState() => _HabitTrackerPageState();
}

class _HabitTrackerPageState extends State<HabitTrackerPage>
    with SingleTickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _habitCtrl = TextEditingController();
  List<Map<String, dynamic>> _habits = [];
  bool _loading = true;
  late AnimationController _fadeCtrl;
  String _todayKey = '';
  final Map<String, int> _streakCache = {};

  static final _emojiOptions = [
    '💪',
    '📖',
    '🧘',
    '🏃',
    '💧',
    '🎨',
    '🎵',
    '🌿',
    '😴',
    '🍎',
  ];

  String? get _uid => _auth.currentUser?.uid;
  int get _completedToday => _habits
      .where(
        (h) {
          final completed = h['completedOn'];
          return (completed is List) && completed.contains(_todayKey);
        },
      )
      .length;

  int get _bestStreak => _habits.fold<int>(
    0,
    (best, habit) {
      final longStreak = (habit['longStreak'] as num?)?.toInt() ?? 0;
      return longStreak > best ? longStreak : best;
    },
  );

  String get _commentaryMood {
    if (_completedToday == _habits.length && _habits.isNotEmpty) {
      return 'achievement';
    }
    if (_completedToday > 0) {
      return 'motivated';
    }
    return 'neutral';
  }

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('habit_tracker'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    final now = DateTime.now();
    _todayKey = '${now.year}-${now.month}-${now.day}';
    _loadHabits();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _habitCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHabits() async {
    setState(() => _loading = true);
    if (_uid != null) {
      try {
        final doc = await _db.collection('habits').doc(_uid).get();
        if (doc.exists) {
          final raw = doc.data()?['habits'] as String?;
          if (raw != null && raw.isNotEmpty) {
            _habits = _decodeHabits(raw);
            if (mounted) {
              setState(() => _loading = false);
              _fadeCtrl.forward();
            }
            return;
          }
        }
      } catch (e, st) {
        AppLogger.error('Catch error', '', e, st);
      }
    }
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('habits_data') ?? '[]';
    try {
      _habits = await compute(_decodeHabits, raw);
    } catch (e, st) {
      AppLogger.error('Catch error', '', e, st);
    }
    if (mounted) {
      setState(() => _loading = false);
      _fadeCtrl.forward();
    }
  }

  Future<void> _saveHabits() async {
    final encoded = jsonEncode(_habits);
    final prefs = PrefsCache.instance;
    await prefs.setString('habits_data', encoded);
    if (_uid != null) {
      try {
        await _db.collection('habits').doc(_uid).set({
          'habits': encoded,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e, st) {
        AppLogger.error('Catch error', '', e, st);
      }
    }
  }

  void _addHabit() {
    final name = _habitCtrl.text.trim();
    if (name.isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _habits.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'emoji': _emojiOptions[_habits.length % _emojiOptions.length],
        'completedOn': <String>[],
        'streak': 0,
        'longStreak': 0,
      });
    });
    _habitCtrl.clear();
    _saveHabits();
  }

  void _toggleHabit(int idx) {
    // Recalculate today key to handle past-midnight toggles (#99).
    final now = DateTime.now();
    _todayKey = '${now.year}-${now.month}-${now.day}';
    HapticGate.run(HapticFeedback.selectionClick);
    final habit = Map<String, dynamic>.from(_habits[idx]);
    final completedRaw = habit['completedOn'];
    final completedOn = (completedRaw is List)
        ? completedRaw.map((e) => e.toString()).toList()
        : <String>[];
    final isCompleted = completedOn.contains(_todayKey);

    if (isCompleted) {
      completedOn.remove(_todayKey);
    } else {
      completedOn.add(_todayKey);
      HapticGate.run(HapticFeedback.heavyImpact);
    }
    habit['completedOn'] = completedOn;
    // Recalculate streak with O(1) lookup via Set and cache (#98).
    final completedSet = completedOn.toSet();
    final cacheKey =
        "${habit['id']}_${completedSet.length}_${completedSet.contains(_todayKey)}";
    int streak;
    if (_streakCache.containsKey(cacheKey)) {
      streak = _streakCache[cacheKey] ?? 0;
    } else {
      streak = 0;
      for (int i = 0; i < 365; i++) {
        final d = now.subtract(Duration(days: i));
        final key = '${d.year}-${d.month}-${d.day}';
        if (completedSet.contains(key)) {
          streak++;
        } else {
          break;
        }
      }
      _streakCache[cacheKey] = streak;
      // Keep cache bounded.
      if (_streakCache.length > 200) _streakCache.clear();
    }
    habit['streak'] = streak;
    if (streak > ((habit['longStreak'] as num?)?.toInt() ?? 0)) {
      habit['longStreak'] = streak;
    }
    setState(() => _habits[idx] = habit);
    _saveHabits();
  }

  void _deleteHabit(int idx) {
    setState(() => _habits.removeAt(idx));
    _saveHabits();
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePageV2(
      title: 'HABIT TRACKER',
      subtitle: '$_completedToday/${_habits.length} done today',
      onBack: () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: _loadHabits,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(
              Icons.refresh_rounded,
              color: Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ),
      ],
      content: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                GlassCard(
                  margin: EdgeInsets.zero,
                  glow: true,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Daily momentum',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _habits.isEmpty
                                  ? 'Build your first routine'
                                  : '$_completedToday habits checked off today',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _habits.isEmpty
                                  ? 'Add a habit below and start turning repeated actions into streaks.'
                                  : 'Your best stored streak is $_bestStreak days. Small daily wins keep the board moving.',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      ProgressRing(
                        progress: _habits.isEmpty
                            ? 0
                            : _completedToday / _habits.length,
                        foreground: Colors.lightGreenAccent,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.task_alt_rounded,
                              color: Colors.lightGreenAccent,
                              size: 28,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$_completedToday',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Done',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.54),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                WaifuCommentary(mood: _commentaryMood),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Habits',
                        value: '${_habits.length}',
                        icon: Icons.list_alt_rounded,
                        color: Colors.lightGreenAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        title: 'Today',
                        value: '$_completedToday',
                        icon: Icons.today_rounded,
                        color: V2Theme.secondaryColor,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Best',
                        value: '${_bestStreak}d',
                        icon: Icons.local_fire_department_rounded,
                        color: Colors.orangeAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        title: 'Storage',
                        value: _uid == null ? 'Local' : 'Cloud',
                        icon: Icons.cloud_done_outlined,
                        color: V2Theme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Today's progress bar
          if (_habits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _habits.isEmpty ? 0 : _completedToday / _habits.length,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                  valueColor: const AlwaysStoppedAnimation(
                    Colors.lightGreenAccent,
                  ),
                  minHeight: 5,
                ),
              ),
            ),

          // Add habit
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _habitCtrl,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                    cursorColor: V2Theme.primaryColor,
                    onSubmitted: (_) => _addHabit(),
                    decoration: InputDecoration(
                      hintText: 'Add a new habit…',
                      hintStyle: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.30),
                        fontSize: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.04),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: V2Theme.primaryColor.withValues(alpha: 0.2),
                        ),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _addHabit,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: V2Theme.primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: V2Theme.primaryColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: V2Theme.primaryColor,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Habit list
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: V2Theme.primaryColor,
                    ),
                  )
                : _habits.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('💪', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          AppLocalizations.of(context).addYourFirstHabitAbove,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                        ),
                      ],
                    ),
                  )
                : FadeTransition(
                    opacity: _fadeCtrl,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: _habits.length,
                      itemBuilder: (ctx, i) {
                        final h = _habits[i];
                        final completedRaw = h['completedOn'];
                        final done = (completedRaw is List) &&
                            completedRaw.contains(_todayKey);
                        final streak = (h['streak'] as num?)?.toInt() ?? 0;
                        return Dismissible(
                          key: ValueKey(h['id']),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.redAccent.withValues(alpha: 0.15),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                            ),
                          ),
                          onDismissed: (_) => _deleteHabit(i),
                          child: GestureDetector(
                            onTap: () => _toggleHabit(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: done
                                    ? Colors.lightGreenAccent.withValues(
                                        alpha: 0.08,
                                      )
                                    : Colors.white.withValues(alpha: 0.04),
                                border: Border.all(
                                  color: done
                                      ? Colors.lightGreenAccent.withValues(
                                          alpha: 0.35,
                                        )
                                      : Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Emoji + check
                                  Stack(
                                    children: [
                                      Text(
                                        h['emoji']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 28),
                                      ),
                                      if (done)
                                        Positioned(
                                          right: -2,
                                          bottom: -2,
                                          child: Container(
                                            width: 14,
                                            height: 14,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.lightGreenAccent,
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 10,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          h['name']?.toString() ?? '',
                                          style: GoogleFonts.outfit(
                                            color: done
                                                ? Colors.white
                                                : Colors.white.withValues(
                                                    alpha: 0.7,
                                                  ),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            decoration: done
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                        if (streak > 0)
                                          Text(
                                            '🔥 $streak day streak',
                                            style: GoogleFonts.outfit(
                                              color: Colors.orangeAccent,
                                              fontSize: 11,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  // Tap to complete
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: done
                                          ? Colors.lightGreenAccent.withValues(
                                              alpha: 0.15,
                                            )
                                          : Colors.white.withValues(
                                              alpha: 0.05,
                                            ),
                                      border: Border.all(
                                        color: done
                                            ? Colors.lightGreenAccent
                                            : Colors.white.withValues(
                                                alpha: 0.24,
                                              ),
                                      ),
                                    ),
                                    child: Icon(
                                      done
                                          ? Icons.check_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      color: done
                                          ? Colors.lightGreenAccent
                                          : Colors.white.withValues(
                                              alpha: 0.38,
                                            ),
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
