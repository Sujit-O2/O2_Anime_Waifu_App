import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:math' as math;
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

class StatsAndHabitsPage extends StatefulWidget {
  const StatsAndHabitsPage({super.key});

  @override
  State<StatsAndHabitsPage> createState() => _StatsAndHabitsPageState();
}

class _StatsAndHabitsPageState extends State<StatsAndHabitsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, int> _topicCounts = {};
  List<Map<String, dynamic>> _featureStats = <Map<String, dynamic>>[];

  // Habits
  List<Map<String, dynamic>> _habits = [];

  @override
  void initState() {
    super.initState();
    try {
      unawaited(AppDB.instance.recordUsage('stats_habits'));
    } catch (e, st) {
      AppLogger.error('stats_habits_page', '', e, st);
    }
    _tabController = TabController(length: 2, vsync: this);
    _loadStats();
    _loadHabits();
    _loadFeatureStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final prefs = PrefsCache.instance;
    final saved = prefs.getStringList('conversation_memory') ?? [];

    // Simple topic keyword counting
    final topics = {
      'anime': 0,
      'music': 0,
      'games': 0,
      'feelings': 0,
      'help': 0,
    };

    for (var s in saved) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is! Map) continue;
        final map = Map<String, dynamic>.from(decoded);
        final msg = ChatMessage.fromJson(map);
        if (msg.role == 'user') {
          final text = msg.content.toLowerCase();
          if (text.contains('anime') ||
              text.contains('manga') ||
              text.contains('otaku')) {
            topics['anime'] = (topics['anime'] ?? 0) + 1;
          }
          if (text.contains('music') ||
              text.contains('song') ||
              text.contains('play')) {
            topics['music'] = (topics['music'] ?? 0) + 1;
          }
          if (text.contains('game') ||
              text.contains('play') ||
              text.contains('wordle') ||
              text.contains('quiz')) {
            topics['games'] = (topics['games'] ?? 0) + 1;
          }
          if (text.contains('sad') ||
              text.contains('happy') ||
              text.contains('feel') ||
              text.contains('love')) {
            topics['feelings'] = (topics['feelings'] ?? 0) + 1;
          }
          if (text.contains('help') ||
              text.contains('how') ||
              text.contains('what')) {
            topics['help'] = (topics['help'] ?? 0) + 1;
          }
        }
      } catch (e, st) {
        AppLogger.error('stats_habits_page', '', e, st);
      }
    }

    if (mounted) {
      setState(() {
        // Filter out zero count topics and sort
        _topicCounts = Map.fromEntries(
          topics.entries.where((e) => e.value > 0).toList()
            ..sort((a, b) => b.value.compareTo(a.value)),
        );
      });
    }
  }

  Future<void> _loadFeatureStats() async {
    try {
      final rows = await AppDB.instance.allFeatureStats();
      if (!mounted) return;
      setState(() {
        _featureStats = rows
            .where(
              (row) =>
                  ((row['usageCount'] as num?)?.toInt() ?? 0) > 0,
            )
            .take(6)
            .toList();
      });
    } catch (e, st) {
      AppLogger.error('stats_habits_page', 'feature stats failed', e, st);
    }
  }

  Future<void> _loadHabits() async {
    final prefs = PrefsCache.instance;
    final hString = prefs.getString('user_habits');
    if (hString != null) {
      try {
        final decoded = jsonDecode(hString);
        if (decoded is List) {
          final habits = decoded
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          if (!mounted) return;
          setState(() {
            _habits = habits;
          });
          _checkHabitResets();
        }
      } catch (e, st) {
        AppLogger.error('stats_habits_page', '', e, st);
      }
    }
  }

  Future<void> _saveHabits() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('user_habits', jsonEncode(_habits));
  }

  void _checkHabitResets() {
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    bool changed = false;

    for (var hab in _habits) {
      if (hab['lastDoneDate'] != today) {
        hab['isDoneToday'] = false;
        changed = true;
      }
    }

    if (changed) {
      setState(() {});
      _saveHabits();
    }
  }

  void _addHabit(String name) {
    if (name.trim().isEmpty) return;
    setState(() {
      _habits.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name.trim(),
        'streak': 0,
        'isDoneToday': false,
        'lastDoneDate': '',
      });
    });
    _saveHabits();
  }

  void _toggleHabit(int index) {
    if (index < 0 || index >= _habits.length) return;
    setState(() {
      final hab = _habits[index];
      final now = DateTime.now();
      final today = '${now.year}-${now.month}-${now.day}';
      final currentStreak = (hab['streak'] as num?)?.toInt() ?? 0;

      if (hab['isDoneToday'] == true) {
        // Undo
        hab['isDoneToday'] = false;
        hab['streak'] = currentStreak > 0 ? currentStreak - 1 : 0;
        hab['lastDoneDate'] = ''; // Overly simple, but works for immediate undo
      } else {
        // Do
        hab['isDoneToday'] = true;
        hab['streak'] = currentStreak + 1;
        hab['lastDoneDate'] = today;

        // Reward affection for completing a habit!
        AffectionService.instance.addPoints(2);
      }
    });
    _saveHabits();
  }

  void _deleteHabit(int index) {
    if (index < 0 || index >= _habits.length) return;
    setState(() {
      _habits.removeAt(index);
    });
    _saveHabits();
  }

  void _showAddHabitDialog() {
    final tc = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'New Habit',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: TextField(
          controller: tc,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'e.g. Drink Water, Read 10 pages',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.54)),
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.54)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _addHabit(tc.text);
            },
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).then((_) => tc.dispose());
  }

  Widget _glassCard({required Widget child}) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.025),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withValues(alpha: 0.16), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.10),
            blurRadius: 20,
            spreadRadius: -10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      );

  Widget _buildStatsTab() {
    final primary = Theme.of(context).colorScheme.primary;
    final maxUses = _featureStats.fold<int>(
      0,
      (max, row) => math.max(max, (row['usageCount'] as num?)?.toInt() ?? 0),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _sectionTitle('Relationship with Zero Two'),
        const SizedBox(height: 8),
        _glassCard(
          child: Column(
            children: [
              Text(
                '${AffectionService.instance.points} 💖',
                style: GoogleFonts.outfit(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: AffectionService.instance.levelColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AffectionService.instance.levelName,
                style: GoogleFonts.outfit(fontSize: 18, color: Colors.white),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: AffectionService.instance.levelProgress,
                  backgroundColor: Colors.white.withValues(alpha: 0.10),
                  color: AffectionService.instance.levelColor,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      size: 16, color: LauncherColors.orange),
                  const SizedBox(width: 6),
                  Text(
                    '${AffectionService.instance.streakDays} day streak',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_topicCounts.isNotEmpty) ...[
          const SizedBox(height: 22),
          _sectionTitle('Interaction topics'),
          const SizedBox(height: 8),
          _glassCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _topicCounts.entries
                  .map(
                    (e) => Chip(
                      label: Text('${e.key} · ${e.value}'),
                      backgroundColor: primary.withValues(alpha: 0.12),
                      side: BorderSide(color: primary.withValues(alpha: 0.22)),
                      labelStyle: const TextStyle(color: Colors.white),
                    ),
                  )
                  .toList(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, '/chat-analytics'),
              icon: Icon(Icons.analytics_outlined, size: 15, color: primary),
              label: Text(
                'Full chat analytics',
                style: TextStyle(color: primary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        _sectionTitle('Usage history'),
        const SizedBox(height: 8),
        _glassCard(
          child: _featureStats.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No feature usage recorded yet.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 13,
                    ),
                  ),
                )
              : Column(
                  children: _featureStats.map((row) {
                    final name = (row['featureId'] ?? 'feature').toString();
                    final count = (row['usageCount'] as num?)?.toInt() ?? 0;
                    final progress =
                        maxUses == 0 ? 0.0 : count / maxUses;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name.replaceAll('_', ' '),
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '$count opens',
                                style: GoogleFonts.outfit(
                                  color: primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress.toDouble(),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.08),
                              color: primary,
                              minHeight: 5,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildHabitsTab() {
    return Column(
      children: [
        Expanded(
          child: _habits.isEmpty
              ? Center(
                  child: Text(
                    'No habits yet.\nZero Two will cheer you on!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _habits.length,
                  itemBuilder: (ctx, i) {
                    final hab = _habits[i];
                    final isDone = hab['isDoneToday'] == true;
                    return Card(
                      color: isDone
                          ? Colors.green.withValues(alpha: 0.2)
                          : Colors.white10,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: IconButton(
                          icon: Icon(
                            isDone ? Icons.check_circle : Icons.circle_outlined,
                            color: isDone
                                ? Colors.greenAccent
                                : Colors.white.withValues(alpha: 0.54),
                            size: 32,
                          ),
                          onPressed: () => _toggleHabit(i),
                        ),
                        title: Text(
                          hab['name']?.toString() ?? '',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 18,
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: Colors.white.withValues(
                              alpha: 0.54,
                            ),
                          ),
                        ),
                        subtitle: Text(
                          '🔥 ${hab['streak'] ?? 0} day streak',
                          style: TextStyle(color: Colors.orangeAccent.shade200),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                          onPressed: () => _deleteHabit(i),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            icon: const Icon(Icons.add),
            label: const Text(
              'Add Habit',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            onPressed: _showAddHabitDialog,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: LauncherColors.surfaceDark,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights_rounded, color: primary, size: 18),
            const SizedBox(width: 8),
            Text(
              'Activity & Habits',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                LauncherColors.secondary.withValues(alpha: 0.18),
                Colors.transparent,
              ],
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primary,
          labelColor: primary,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.45),
          tabs: const [
            Tab(text: 'Activity', icon: Icon(Icons.insights_rounded)),
            Tab(text: 'Habits', icon: Icon(Icons.check_box_rounded)),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              LauncherColors.surface,
              LauncherColors.surfaceDark,
            ],
          ),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 14),
              child: child,
            ),
          ),
          child: TabBarView(
            controller: _tabController,
            children: [_buildStatsTab(), _buildHabitsTab()],
          ),
        ),
      ),
    );
  }
}
