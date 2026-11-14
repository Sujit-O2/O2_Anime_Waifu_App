import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Hydration Tracker — Firestore: hydration/{uid} → { todayGlasses, goalGlasses, streak, weeklyLog }
class HydrationTrackerPage extends StatefulWidget {
  const HydrationTrackerPage({super.key});
  @override
  State<HydrationTrackerPage> createState() => _HydrationTrackerPageState();
}

class _HydrationTrackerPageState extends State<HydrationTrackerPage>
    with SingleTickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  late AnimationController _fillCtrl;
  late Animation<double> _fillAnim;
  int _todayGlasses = 0;
  int _goalGlasses = 8;
  int _streak = 0;
  int _longestStreak = 0;
  List<Map<String, dynamic>> _weeklyLog = [];
  bool _loading = true;
  bool _reminderEnabled = false;
  String? get _uid => _auth.currentUser?.uid;

  static const double _glassMl = 250;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('hydration_tracker'));
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fillAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _fillCtrl, curve: Curves.easeOutCubic));
    _load();
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}_${now.month}_${now.day}';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _reminderEnabled = ReminderService.instance.hydrationEnabled;

    // Try Firestore first
    if (_uid != null) {
      try {
        final doc = await _db.collection('hydration').doc(_uid).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            _todayGlasses = data['todayGlasses'] as int? ?? 0;
            _goalGlasses = data['goalGlasses'] as int? ?? 8;
            _streak = (data['streak'] as num?)?.toInt() ?? 0;
            _longestStreak = (data['longestStreak'] as num?)?.toInt() ?? 0;
            final today = data['todayKey'] as String?;
            // Reset if it's a new day
            if (today != _todayKey()) {
              _todayGlasses = 0;
            }
            final weeklyRaw = data['weeklyLog'] as String?;
            if (weeklyRaw != null && weeklyRaw.isNotEmpty) {
              final decodedWeekly = jsonDecode(weeklyRaw);
              if (decodedWeekly is List) {
                _weeklyLog = decodedWeekly
                    .whereType<Map<dynamic, dynamic>>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
              }
            }
            if (mounted) {
              setState(() => _loading = false);
              _fillCtrl.forward(
                from: (_todayGlasses / _goalGlasses).clamp(0.0, 1.0),
              );
              return;
            }
          }
        }
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[Hydration] Firestore load failed: $e');
      }
    }

    // Fallback to SharedPreferences
    final p = PrefsCache.instance;
    final tk = _todayKey();
    _todayGlasses = p.getInt('hydration_$tk') ?? 0;
    _goalGlasses = p.getInt('hydration_goal') ?? 8;
    _streak = p.getInt('hydration_streak') ?? 0;
    _longestStreak = p.getInt('hydration_longest_streak') ?? 0;
    _reminderEnabled = ReminderService.instance.hydrationEnabled;
    try {
      final raw = p.getString('hydration_weekly') ?? '[]';
      final decodedWeekly = jsonDecode(raw);
      if (decodedWeekly is List) {
        _weeklyLog = decodedWeekly
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Hydration] Prefs load failed: $e');
    }

    if (mounted) {
      setState(() => _loading = false);
      _fillCtrl.forward(from: (_todayGlasses / _goalGlasses).clamp(0.0, 1.0));
    }
  }

  Future<void> _sync() async {
    // Save locally
    final p = PrefsCache.instance;
    final tk = _todayKey();
    await p.setInt('hydration_$tk', _todayGlasses);
    await p.setInt('hydration_goal', _goalGlasses);
    await p.setInt('hydration_streak', _streak);
    await p.setInt('hydration_longest_streak', _longestStreak);
    await p.setString('hydration_weekly', jsonEncode(_weeklyLog));

    // Sync to Firestore
    if (_uid != null) {
      try {
        await _db.collection('hydration').doc(_uid).set({
          'todayGlasses': _todayGlasses,
          'todayKey': _todayKey(),
          'goalGlasses': _goalGlasses,
          'streak': _streak,
          'longestStreak': _longestStreak,
          'weeklyLog': jsonEncode(_weeklyLog),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[Hydration] Firestore sync failed: $e');
      }
    }
  }

  void _addGlass() {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _todayGlasses++;
      if (_todayGlasses == _goalGlasses) {
        _streak++;
        if (_streak > _longestStreak) _longestStreak = _streak;
      }
    });
    _fillCtrl.animateTo(
      (_todayGlasses / _goalGlasses).clamp(0.0, 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
    _updateWeeklyLog();
    _sync();
    if (_todayGlasses == _goalGlasses) _showCelebration();
  }

  void _removeGlass() {
    if (_todayGlasses <= 0) return;
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() => _todayGlasses--);
    _fillCtrl.animateTo(
      (_todayGlasses / _goalGlasses).clamp(0.0, 1.0),
      duration: const Duration(milliseconds: 300),
    );
    _updateWeeklyLog();
    _sync();
  }

  void _updateWeeklyLog() {
    final today = _todayKey();
    final existing = _weeklyLog.indexWhere((e) => e['date'] == today);
    final entry = {
      'date': today,
      'glasses': _todayGlasses,
      'goal': _goalGlasses,
    };
    if (existing >= 0) {
      _weeklyLog[existing] = entry;
    } else {
      _weeklyLog.insert(0, entry);
    }
    if (_weeklyLog.length > 7) _weeklyLog = _weeklyLog.sublist(0, 7);
  }

  void _showCelebration() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💧', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'Goal Reached!',
              style: GoogleFonts.outfit(
                color: Colors.cyanAccent,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You drank ${_goalGlasses * _glassMl ~/ 1000}L today!',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.54),
                fontSize: 14,
              ),
            ),
            if (_streak > 1) ...[
              const SizedBox(height: 8),
              Text(
                '🔥 $_streak day streak!',
                style: GoogleFonts.outfit(
                  color: Colors.amberAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'OK',
              style: GoogleFonts.outfit(color: Colors.cyanAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _editGoal() {
    final ctrl = TextEditingController(text: _goalGlasses.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Daily Goal',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: GoogleFonts.outfit(color: Colors.white),
          cursorColor: Colors.cyanAccent,
          decoration: InputDecoration(
            hintText: 'Glasses per day',
            hintStyle: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.24),
            ),
            suffixText: 'glasses',
            suffixStyle: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text);
              if (val != null && val > 0 && val <= 30) {
                setState(() => _goalGlasses = val);
                _fillCtrl.forward(
                  from: (_todayGlasses / _goalGlasses).clamp(0.0, 1.0),
                );
                _sync();
              }
              Navigator.pop(ctx);
            },
            child: Text(
              'Save',
              style: GoogleFonts.outfit(color: Colors.cyanAccent),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return FeaturePageV2(
        title: 'HYDRATION TRACKER',
        onBack: () => Navigator.pop(context),
        content: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.cyanAccent,
          ),
        ),
      );
    }

    final progress = (_todayGlasses / _goalGlasses).clamp(0.0, 1.0);
    final ml = _todayGlasses * _glassMl;

    return FeaturePageV2(
      title: 'HYDRATION TRACKER',
      subtitle: '${(ml / 1000).toStringAsFixed(1)}L today',
      onBack: () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: _editGoal,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(
              Icons.edit_outlined,
              color: Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () async {
            _reminderEnabled = !_reminderEnabled;
            await ReminderService.instance.setHydrationReminder(
              _reminderEnabled,
            );
            if (!mounted) return;
            setState(() {});
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _reminderEnabled
                  ? Colors.cyanAccent.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _reminderEnabled
                    ? Colors.cyanAccent.withValues(alpha: 0.4)
                    : Colors.white12,
              ),
            ),
            child: Icon(
              _reminderEnabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: _reminderEnabled
                  ? Colors.cyanAccent
                  : Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ),
      ],
      content: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        child: Column(
          children: [
            // Water fill
            GestureDetector(
              onTap: _addGlass,
              child: AnimatedBuilder(
                animation: _fillAnim,
                builder: (ctx, _) {
                  return Container(
                    height: 220,
                    width: 160,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(80),
                      border: Border.all(color: Colors.white12, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(78),
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: 200 * progress,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.cyanAccent.withValues(alpha: 0.4),
                                    const Color(0xFF00BCD4),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [
                              Text(
                                '$_todayGlasses/$_goalGlasses',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.5,
                                      ),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${(ml / 1000).toStringAsFixed(1)}L',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.54),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _actionButton(
                  icon: Icons.remove_rounded,
                  onTap: _removeGlass,
                  color: Colors.white.withValues(alpha: 0.24),
                ),
                const SizedBox(width: 16),
                _actionButton(
                  icon: Icons.add_rounded,
                  onTap: _addGlass,
                  color: Colors.cyanAccent,
                  large: true,
                ),
                const SizedBox(width: 16),
                _actionButton(
                  icon: Icons.add_rounded,
                  onTap: () {
                    HapticGate.run(HapticFeedback.mediumImpact);
                    _addGlass();
                    _addGlass();
                  },
                  color: Colors.cyanAccent,
                  label: '+2',
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Stats
            Row(
              children: [
                _statCard('🔥 Streak', '$_streak days', Colors.amberAccent),
                const SizedBox(width: 8),
                _statCard(
                  '🏆 Best',
                  '$_longestStreak days',
                  Colors.greenAccent,
                ),
                const SizedBox(width: 8),
                _statCard(
                  '🎯 Goal',
                  '${(_goalGlasses * _glassMl / 1000).toStringAsFixed(1)}L',
                  Colors.cyanAccent,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Weekly chart
            if (_weeklyLog.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'This Week',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GlassCard(
                child: Column(
                  children: [
                    SizedBox(
                      height: 120,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(_weeklyLog.length, (i) {
                          final entry = _weeklyLog[_weeklyLog.length - 1 - i];
                          final glasses = entry['glasses'] as int? ?? 0;
                          final goal = entry['goal'] as int? ?? 8;
                          final ratio = (glasses / goal).clamp(0.0, 1.0);
                          final date = entry['date']?.toString() ?? '';
                          final day = date.isNotEmpty
                              ? date.split('_').last
                              : '';
                          final reachedGoal = glasses >= goal;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  height: 80 * ratio,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        reachedGoal
                                            ? Colors.cyanAccent
                                            : Colors.white.withValues(
                                                alpha: 0.15,
                                              ),
                                        reachedGoal
                                            ? const Color(0xFF0097A7)
                                            : Colors.white.withValues(
                                                alpha: 0.06,
                                              ),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  day,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.24),
                                    fontSize: 9,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    bool large = false,
    String? label,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: large ? 64 : 48,
        height: large ? 64 : 48,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: label != null
              ? Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Icon(icon, color: color, size: large ? 28 : 22),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: GlassCard(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
