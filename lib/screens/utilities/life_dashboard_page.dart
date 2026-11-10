import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/particle_effects_engine.dart';

import 'package:anime_waifu/config/launcher_colors.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// LIFE DASHBOARD — RPG-Style Stat Screen
///
/// A beautiful dashboard showing your "life stats" like an RPG character sheet.
/// Shows health, mood, habits, streaks, achievements, and an AI "Life Score".
/// ═══════════════════════════════════════════════════════════════════════════

class LifeDashboardPage extends StatefulWidget {
  const LifeDashboardPage({super.key});

  @override
  State<LifeDashboardPage> createState() => _LifeDashboardPageState();
}

class _LifeDashboardPageState extends State<LifeDashboardPage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _scoreCtrl;
  late final AnimationController _glowCtrl;

  // Real data-backed stats
  Map<String, _StatEntry> _stats = {};
  int _lifeScore = 50;
  int _streak = 0;
  int _habitsCompleted = 0;
  int _totalHabits = 0;
  int _moodCount = 0;
  String _latestMood = '😐';
  double _sleepHours = 7;
  double _waterGlasses = 0;
  int _steps = 0;
  int _totalCheckins = 0;
  List<String> _recentActivityTexts = [];

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();

    _scoreCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _loadRealData();
  }

  Future<void> _loadRealData() async {
    final prefs = PrefsCache.instance;

    // ── Health data from HealthDashboardPage ──────────────────────────
    _waterGlasses = prefs.getDouble('health_water') ?? 0;
    _sleepHours = prefs.getDouble('health_sleep') ?? 7;
    _steps = prefs.getInt('health_steps') ?? 0;

    // ── Streak data from StreakService (canonical owner) ──────────────
    _streak = prefs.getInt(PrefsKeys.streakCurrentDays) ?? 0;
    _totalCheckins = prefs.getInt(PrefsKeys.streakTotalDays) ?? 0;

    // ── Mood data from MoodTrackerPage ───────────────────────────────
    final moodRaw = prefs.getString('mood_entries') ?? '[]';
    try {
      final decodedMood = jsonDecode(moodRaw);
      if (decodedMood is List) {
        final moodEntries = decodedMood
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _moodCount = moodEntries.length;
        if (moodEntries.isNotEmpty) {
          _latestMood = moodEntries.first['emoji']?.toString() ?? '😐';
        }
      }
    } catch (e, st) {
      AppLogger.warn('LifeDashboard', 'Caught: $e', e, st);
    }

    // ── Habits data from HabitTrackerPage ─────────────────────────────
    final habitsRaw = prefs.getString('habits_data') ?? '[]';
    try {
      final decodedHabits = jsonDecode(habitsRaw);
      if (decodedHabits is List) {
        final habits = decodedHabits
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _totalHabits = habits.length;
        final todayKey =
            '${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}';
        _habitsCompleted = habits.where((h) {
          final comp = h['completedOn'];
          return comp is List && comp.contains(todayKey);
        }).length;
      }
    } catch (e, st) {
      AppLogger.warn('LifeDashboard', 'Caught: $e', e, st);
    }

    // ── Compute real stats ────────────────────────────────────────────
    final healthScore = _computeHealthScore();
    final mindScore = _computeMindScore();
    final socialScore = _computeSocialScore();
    final productivityScore = _computeProductivityScore();
    final creativityScore = _computeCreativityScore();
    final wellnessScore = _computeWellnessScore();

    _stats = {
      'Health': _StatEntry(
        icon: Icons.favorite_rounded,
        value: healthScore,
        color: const Color(0xFFFF5252),
      ),
      'Mind': _StatEntry(
        icon: Icons.psychology_rounded,
        value: mindScore,
        color: const Color(0xFF7C4DFF),
      ),
      'Social': _StatEntry(
        icon: Icons.people_rounded,
        value: socialScore,
        color: const Color(0xFF00BCD4),
      ),
      'Productivity': _StatEntry(
        icon: Icons.bolt_rounded,
        value: productivityScore,
        color: const Color(0xFFFFB74D),
      ),
      'Creativity': _StatEntry(
        icon: Icons.palette_rounded,
        value: creativityScore,
        color: const Color(0xFFE040FB),
      ),
      'Wellness': _StatEntry(
        icon: Icons.spa_rounded,
        value: wellnessScore,
        color: LauncherColors.green,
      ),
    };

    _lifeScore =
        ((healthScore +
                    mindScore +
                    socialScore +
                    productivityScore +
                    creativityScore +
                    wellnessScore) /
                6)
            .round();

    // ── Build recent activity from real data ──────────────────────────
    _recentActivityTexts = [];
    if (_streak > 0)
      _recentActivityTexts.add('🔥 Active streak: $_streak days');
    if (_habitsCompleted > 0)
      _recentActivityTexts.add(
        '✅ Completed $_habitsCompleted/$_totalHabits habits today',
      );
    if (_moodCount > 0)
      _recentActivityTexts.add(
        '$_latestMood Mood logged ($_moodCount entries)',
      );
    if (_waterGlasses > 0)
      _recentActivityTexts.add('💧 Water: ${_waterGlasses.toInt()}/8 glasses');
    if (_steps > 0) _recentActivityTexts.add('👟 Steps: $_steps today');
    _recentActivityTexts.add(
      '😴 Sleep: ${_sleepHours.toStringAsFixed(1)}h last night',
    );
    if (_recentActivityTexts.isEmpty)
      _recentActivityTexts.add('📊 Start tracking to see activity here');

    if (mounted) setState(() {});
  }

  int _computeHealthScore() {
    int score = 0;
    score += (_waterGlasses / 8 * 30).clamp(0, 30).round(); // Water (30pts)
    score += (_sleepHours / 8 * 30).clamp(0, 30).round(); // Sleep (30pts)
    score += (_steps / 10000 * 25).clamp(0, 25).round(); // Steps (25pts)
    score += _moodCount > 0 ? 15 : 0; // Mood logging (15pts)
    return score.clamp(0, 100);
  }

  int _computeMindScore() {
    int score = 0;
    score += _moodCount > 0 ? 40 : 0; // Mood tracking = self-awareness
    score += _moodCount > 5
        ? 30
        : (_moodCount > 0 ? 15 : 0); // Consistency bonus
    score += _sleepHours >= 7
        ? 30
        : (_sleepHours >= 5 ? 15 : 0); // Sleep quality
    return score.clamp(0, 100);
  }

  int _computeSocialScore() {
    int score = 0;
    score += _totalCheckins > 0 ? 40 : 0; // Regular check-ins
    score += _totalCheckins > 7 ? 30 : (_totalCheckins > 0 ? 15 : 0);
    score += 30; // Base engagement (using the app)
    return score.clamp(0, 100);
  }

  int _computeProductivityScore() {
    int score = 0;
    score += _habitsCompleted * 20; // Each habit = 20pts
    score += _totalHabits > 0
        ? ((_habitsCompleted / _totalHabits * 40).clamp(0, 40).round())
        : 0;
    score += _streak > 0 ? 20 : 0; // Streak = discipline
    return score.clamp(0, 100);
  }

  int _computeCreativityScore() {
    int score = 0;
    score += 40; // Base — using creative app features
    score += _moodCount > 3 ? 30 : (_moodCount > 0 ? 10 : 0);
    score += _totalHabits > 2 ? 30 : (_totalHabits > 0 ? 10 : 0);
    return score.clamp(0, 100);
  }

  int _computeWellnessScore() {
    int score = 0;
    score += (_sleepHours / 8 * 35).clamp(0, 35).round();
    score += _waterGlasses >= 8
        ? 25
        : (_waterGlasses / 8 * 25).clamp(0, 25).round();
    score += _streak > 7 ? 25 : (_streak > 0 ? 10 : 0);
    score += _moodCount > 0 ? 15 : 0;
    return score.clamp(0, 100);
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _scoreCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: ParticlePreset.cosmic,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0A2E), Color(0xFF0A0A1A), Color(0xFF050510)],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AnimatedBuilder(
                animation: _entranceCtrl,
                builder: (_, child) => Opacity(
                  opacity: _entranceCtrl.value,
                  child: Transform.translate(
                    offset: Offset(0, 30 * (1 - _entranceCtrl.value)),
                    child: child,
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildLifeScoreRing(),
                    const SizedBox(height: 28),
                    _buildLevelBar(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildRecentActivity(),
                    const SizedBox(height: 24),
                    _buildAchievementsRow(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Avatar
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C4DFF).withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: -2,
              ),
            ],
          ),
          child: Center(
            child: Text(
              'O2',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LIFE DASHBOARD',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Your RPG Stats',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLifeScoreRing() {
    return AnimatedBuilder(
      animation: Listenable.merge([_scoreCtrl, _glowCtrl]),
      builder: (_, _) {
        final score = _scoreCtrl.value * _lifeScore;
        final glowIntensity = 0.3 + _glowCtrl.value * 0.2;
        final scoreColor = _scoreColor(score);

        return Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                scoreColor.withValues(alpha: 0.08),
                scoreColor.withValues(alpha: 0.02),
                Colors.transparent,
              ],
              stops: const [0.5, 0.8, 1.0],
            ),
          ),
          child: SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background ring
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 8,
                    color: Colors.white.withValues(alpha: 0.06),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                // Animated score ring
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation(scoreColor),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                // Glow behind score
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: scoreColor.withValues(alpha: glowIntensity),
                        blurRadius: 30,
                        spreadRadius: -5,
                      ),
                    ],
                  ),
                ),
                // Score text
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${score.round()}',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      'LIFE SCORE',
                      style: GoogleFonts.outfit(
                        color: scoreColor.withValues(alpha: 0.8),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLevelBar() {
    // XP is derived from real activity
    final xp =
        _streak * 100 +
        _totalCheckins * 50 +
        _moodCount * 20 +
        _habitsCompleted * 80;
    final level = (xp / 3000).floor() + 1;
    final xpInLevel = xp % 3000;
    final titles = [
      'Novice',
      'Beginner',
      'Explorer',
      'Adventurer',
      'Champion',
      'Legend',
      'Master',
      'Sage',
      'Ascended',
      'Transcendent',
    ];
    final title = titles[(level - 1).clamp(0, titles.length - 1)];

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Text(
                'LEVEL $level — $title',
                style: GoogleFonts.outfit(
                  color: const Color(0xFFFFB74D),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                '$xpInLevel / 3,000 XP',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: xpInLevel / 3000,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFB74D)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: _stats.entries.map((entry) {
        return _StatCard(label: entry.key, stat: entry.value);
      }).toList(),
    );
  }

  Widget _buildRecentActivity() {
    final icons = [
      Icons.local_fire_department_rounded,
      Icons.check_circle_rounded,
      Icons.sentiment_satisfied_rounded,
      Icons.water_drop_rounded,
      Icons.directions_walk_rounded,
      Icons.nightlight_round,
    ];
    final colors = [
      const Color(0xFFFF6F00),
      LauncherColors.green,
      const Color(0xFFFFB74D),
      const Color(0xFF2196F3),
      const Color(0xFF4CAF50),
      const Color(0xFF5C6BC0),
    ];

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.timeline_rounded,
                color: const Color(0xFF00BCD4).withValues(alpha: 0.6),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'RECENT ACTIVITY',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ..._recentActivityTexts.take(6).toList().asMap().entries.map((entry) {
            return _ActivityRow(
              icon: icons[entry.key % icons.length],
              color: colors[entry.key % colors.length],
              text: entry.value,
              time: '',
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAchievementsRow() {
    final achievements = [
      _Achievement(icon: '🔥', label: '3-Day Streak', unlocked: _streak >= 3),
      _Achievement(icon: '📚', label: '7-Day Streak', unlocked: _streak >= 7),
      _Achievement(icon: '🏃', label: '14-Day Streak', unlocked: _streak >= 14),
      _Achievement(
        icon: '🎯',
        label: 'Habit Master',
        unlocked: _totalHabits >= 5,
      ),
      _Achievement(icon: '💧', label: 'Hydrated', unlocked: _waterGlasses >= 8),
      _Achievement(icon: '😊', label: 'Mood Logger', unlocked: _moodCount >= 3),
      _Achievement(icon: '🌟', label: '30-Day Legend', unlocked: _streak >= 30),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'ACHIEVEMENTS',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: achievements.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final a = achievements[i];
              return Container(
                width: 70,
                decoration: BoxDecoration(
                  color: a.unlocked
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.white.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: a.unlocked
                        ? const Color(0xFFFFB74D).withValues(alpha: 0.15)
                        : Colors.white.withValues(alpha: 0.04),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      a.icon,
                      style: TextStyle(
                        fontSize: 22,
                        color: a.unlocked
                            ? null
                            : Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      a.label,
                      style: GoogleFonts.outfit(
                        color: a.unlocked
                            ? Colors.white.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.15),
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double score) {
    if (score >= 80) return LauncherColors.green;
    if (score >= 60) return const Color(0xFFFFB74D);
    if (score >= 40) return const Color(0xFFFF9800);
    return const Color(0xFFFF5252);
  }
}

class _StatEntry {
  final IconData icon;
  final int value;
  final Color color;
  const _StatEntry({
    required this.icon,
    required this.value,
    required this.color,
  });
}

class _Achievement {
  final String icon;
  final String label;
  final bool unlocked;
  const _Achievement({
    required this.icon,
    required this.label,
    required this.unlocked,
  });
}

// ── Glass Card ───────────────────────────────────────────────────────────
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            spreadRadius: -6,
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Stat Card ────────────────────────────────────────────────────────────
class _StatCard extends StatefulWidget {
  final String label;
  final _StatEntry stat;
  const _StatCard({required this.label, required this.stat});

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final CurvedAnimation _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final value = widget.stat.value * _progress.value;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.stat.color.withValues(alpha: 0.08),
                widget.stat.color.withValues(alpha: 0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.stat.color.withValues(alpha: 0.1),
              width: 0.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.stat.icon,
                    color: widget.stat.color.withValues(alpha: 0.7),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.label.toUpperCase(),
                    style: GoogleFonts.outfit(
                      color: widget.stat.color.withValues(alpha: 0.5),
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                '${value.round()}',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: value / 100,
                  minHeight: 4,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(widget.stat.color),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Activity Row ─────────────────────────────────────────────────────────
class _ActivityRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String time;

  const _ActivityRow({
    required this.icon,
    required this.color,
    required this.text,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color.withValues(alpha: 0.7), size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            time,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.25),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
