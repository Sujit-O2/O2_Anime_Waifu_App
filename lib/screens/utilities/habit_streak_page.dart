import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class HabitStreakPage extends StatefulWidget {
  const HabitStreakPage({super.key});
  @override
  State<HabitStreakPage> createState() => _HabitStreakPageState();
}

class _HabitStreakPageState extends State<HabitStreakPage>
    with TickerProviderStateMixin {
  List<Map<String, dynamic>> _habits = [];
  final _habitCtrl = TextEditingController();
  late AnimationController _shimmerCtrl;
  final Map<int, AnimationController> _streakAnimCtrls = {};
  final Map<int, AnimationController> _checkAnimCtrls = {};

  static const _icons = [
    '💪',
    '📚',
    '🧘',
    '💧',
    '🏃',
    '🎯',
    '✍️',
    '🎵',
    '🍎',
    '😴',
  ];
  static const _colors = [
    0xFFFF0057,
    0xFF2196F3,
    0xFF4CAF50,
    0xFF00BCD4,
    0xFFFFD700,
    0xFF9C27B0,
    0xFFFF6D00,
    0xFFE91E63,
    0xFF009688,
    0xFF795548,
  ];

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _loadHabits();
  }

  @override
  void dispose() {
    _habitCtrl.dispose();
    _shimmerCtrl.dispose();
    for (final ctrl in _streakAnimCtrls.values) {
      ctrl.dispose();
    }
    for (final ctrl in _checkAnimCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  AnimationController _getStreakCtrl(int idx) {
    return _streakAnimCtrls.putIfAbsent(idx, () {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..repeat(reverse: true);
      return ctrl;
    });
  }

  AnimationController _getCheckCtrl(int idx) {
    return _checkAnimCtrls.putIfAbsent(idx, () {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
    });
  }

  Future<void> _loadHabits() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('habit_streaks') ?? '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _habits = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[HabitStreak] _loadHabits failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveHabits() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('habit_streaks', jsonEncode(_habits));
  }

  void _addHabit() {
    if (_habitCtrl.text.trim().isEmpty) return;
    final idx = _habits.length % _icons.length;
    setState(() {
      _habits.add({
        'name': _habitCtrl.text.trim(),
        'icon': _icons[idx],
        'color': _colors[idx],
        'streak': 0,
        'bestStreak': 0,
        'lastDone': null,
        'totalDone': 0,
        'completedToday': false,
      });
    });
    _habitCtrl.clear();
    _saveHabits();
  }

  void _toggleHabit(int idx) {
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    final lastDone = _habits[idx]['lastDone'] as String?;

    if (lastDone == today) return;

    final yesterday = now.subtract(const Duration(days: 1));
    final yestStr = '${yesterday.year}-${yesterday.month}-${yesterday.day}';

    HapticGate.run(HapticFeedback.mediumImpact);
    _getCheckCtrl(idx).forward(from: 0);

    setState(() {
      final h = _habits[idx];
      h['completedToday'] = true;
      h['totalDone'] = (h['totalDone'] as int) + 1;

      if (lastDone == yestStr) {
        h['streak'] = (h['streak'] as int) + 1;
      } else {
        h['streak'] = 1;
      }

      if ((h['streak'] as int) > (h['bestStreak'] as int)) {
        h['bestStreak'] = h['streak'];
      }
      h['lastDone'] = today;
    });
    _saveHabits();
  }

  void _deleteHabit(int idx) {
    _streakAnimCtrls[idx]?.dispose();
    _streakAnimCtrls.remove(idx);
    _checkAnimCtrls[idx]?.dispose();
    _checkAnimCtrls.remove(idx);
    setState(() => _habits.removeAt(idx));
    _saveHabits();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildSummary(tokens, theme),
              _buildInput(tokens, theme),
              Expanded(child: _buildHabitList(tokens, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final completed = _habits.where((h) => h['completedToday'] == true).length;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.local_fire_department,
            color: theme.colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            'Habit Streaks',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          if (_habits.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
              ),
              child: Text(
                '$completed/${_habits.length} today',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF4CAF50),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary(AppDesignTokens tokens, ThemeData theme) {
    final totalStreak = _habits.fold(0, (sum, h) => sum + (h['streak'] as int));
    return AnimatedBuilder(
      animation: _shimmerCtrl,
      builder: (_, _) {
        return GlassCard(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  theme.colorScheme.primary.withValues(
                    alpha: 0.03 + sin(_shimmerCtrl.value * 2 * pi) * 0.02,
                  ),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
                transform: GradientRotation(_shimmerCtrl.value * 2 * pi),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _sumItem('🔥', '$totalStreak', 'Total Streaks', tokens),
                _sumItem(
                  '✅',
                  '${_habits.where((h) => h['completedToday'] == true).length}',
                  'Done Today',
                  tokens,
                ),
                _sumItem(
                  '🏆',
                  '${_habits.fold(0, (sum, h) => sum + (h['totalDone'] as int))}',
                  'Total Done',
                  tokens,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sumItem(
    String emoji,
    String value,
    String label,
    AppDesignTokens tokens,
  ) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        Text(
          value,
          style: GoogleFonts.outfit(
            color: tokens.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildInput(AppDesignTokens tokens, ThemeData theme) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _habitCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Add a new habit...',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                filled: true,
                fillColor: tokens.panelElevated,
              ),
              onSubmitted: (_) => _addHabit(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _addHabit,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.8),
                  ],
                ),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitList(AppDesignTokens tokens, ThemeData theme) {
    if (_habits.isEmpty) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.track_changes, size: 48, color: tokens.textMuted),
            const SizedBox(height: 8),
            Text(
              'No habits yet',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
            Text(
              'Add your first habit above!',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _habits.length,
      itemBuilder: (_, i) {
        final h = _habits[i];
        final color = Color((h['color'] as num?)?.toInt() ?? 0xFFFF0057);
        final done = h['completedToday'] == true;
        final streak = (h['streak'] as num?)?.toInt() ?? 0;

        return Dismissible(
          key: Key('$i'),
          onDismissed: (_) => _deleteHabit(i),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: tokens.glowColor.withValues(alpha: 0.2),
            ),
            child: Icon(Icons.delete, color: tokens.glowColor),
          ),
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _buildCheckButton(i, h, color, done, tokens),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        h['name'] as String,
                        style: GoogleFonts.outfit(
                          color: done ? tokens.textMuted : tokens.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      Text(
                        'Best: ${h['bestStreak']} days • Total: ${h['totalDone']}',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (streak > 0) _buildStreakBadge(i, streak, color, tokens),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCheckButton(
    int idx,
    Map<String, dynamic> h,
    Color color,
    bool done,
    AppDesignTokens tokens,
  ) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final checkCtrl = _getCheckCtrl(idx);
    return GestureDetector(
      onTap: () => _toggleHabit(idx),
      child: AnimatedBuilder(
        animation: checkCtrl,
        builder: (_, child) {
          final bounceScale = 1.0 + sin(checkCtrl.value * pi) * 0.15;
          return Transform.scale(
            scale: bounceScale,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: done ? color.withValues(alpha: 0.3) : tokens.panelMuted,
                border: Border.all(
                  color: done ? color : tokens.outline,
                  width: done ? 2 : 1,
                ),
                boxShadow: done
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: done
                  ? Icon(Icons.check, color: color, size: 24)
                  // TODO(i18n): Wrap with AppLocalizations
                  : Center(
                      child: Text(
                        h['icon'] as String,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStreakBadge(
    int idx,
    int streak,
    Color color,
    AppDesignTokens tokens,
  ) {
    final streakCtrl = _getStreakCtrl(idx);
    return AnimatedBuilder(
      animation: streakCtrl,
      builder: (_, child) {
        final pulseScale = 1.0 + streakCtrl.value * 0.08;
        final glowOpacity = 0.15 + streakCtrl.value * 0.1;
        return Transform.scale(
          scale: pulseScale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: color.withValues(alpha: 0.15),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: glowOpacity),
                  blurRadius: 8 + streakCtrl.value * 4,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Text(
              '🔥 $streak',
              style: GoogleFonts.outfit(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        );
      },
    );
  }
}
