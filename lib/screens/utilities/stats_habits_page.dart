import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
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

  Widget _buildStatsTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Relationship status',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.54),
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${AffectionService.instance.points} 💖',
                style: GoogleFonts.outfit(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AffectionService.instance.levelColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                AffectionService.instance.levelName,
                style: GoogleFonts.outfit(fontSize: 18, color: Colors.white),
              ),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                value: AffectionService.instance.levelProgress,
                backgroundColor: Colors.white12,
                color: AffectionService.instance.levelColor,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 15),
              Text(
                '🔥 Daily Streak: ${AffectionService.instance.streakDays} days',
                style: GoogleFonts.outfit(
                  color: Colors.orangeAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        if (_topicCounts.isNotEmpty) ...[
          Text(
            'Favorite Topics',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _topicCounts.entries
                .map(
                  (e) => Chip(
                    label: Text('${e.key} (${e.value})'),
                    backgroundColor: Colors.white12,
                    labelStyle: const TextStyle(color: Colors.white),
                  ),
                )
                .toList(),
          ),
        ],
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
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Stats & Habits',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).primaryColor,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.54),
          tabs: const [
            Tab(text: 'Stats', icon: Icon(Icons.bar_chart)),
            Tab(text: 'Habits', icon: Icon(Icons.check_box)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildStatsTab(), _buildHabitsTab()],
      ),
    );
  }
}
