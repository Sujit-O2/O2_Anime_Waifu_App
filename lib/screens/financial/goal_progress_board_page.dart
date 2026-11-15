import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'dart:isolate';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class GoalProgressBoardPage extends StatefulWidget {
  const GoalProgressBoardPage({super.key});
  @override
  State<GoalProgressBoardPage> createState() => _GoalProgressBoardPageState();
}

class _GoalProgressBoardPageState extends State<GoalProgressBoardPage> {
  List<Map<String, dynamic>> _goals = [];
  final _goalCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();

  static const _icons = ['🎯', '📚', '💰', '💪', '🎨', '🌍', '💻', '🧘'];
  int _selectedIcon = 0;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  @override
  void dispose() {
    _goalCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadGoals() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('goal_board') ?? '[]';
    try {
      _goals = await Isolate.run(() {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return <Map<String, dynamic>>[];
      });
    } catch (e, st) {
      AppLogger.error('GoalProgressBoardPage._loadGoals', '', e, st);
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveGoals() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('goal_board', jsonEncode(_goals));
  }

  void _addGoal() {
    if (_goalCtrl.text.trim().isEmpty || _targetCtrl.text.trim().isEmpty)
      return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final target = int.tryParse(_targetCtrl.text.trim()) ?? 1;
    setState(() {
      _goals.add({
        'name': _goalCtrl.text.trim(),
        'target': target,
        'current': 0,
        'icon': _icons[_selectedIcon],
        'completed': false,
        'created': DateTime.now().millisecondsSinceEpoch,
      });
    });
    _goalCtrl.clear();
    _targetCtrl.clear();
    _saveGoals();
  }

  void _incrementGoal(int idx) {
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() {
      final g = _goals[idx];
      g['current'] = ((g['current'] as int) + 1).clamp(0, g['target'] as int);
      g['completed'] = (g['current'] as int) >= (g['target'] as int);
    });
    _saveGoals();
  }

  void _deleteGoal(int idx) {
    setState(() => _goals.removeAt(idx));
    _saveGoals();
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
              _buildAddGoal(tokens, theme),
              Expanded(child: _buildGoalsList(tokens, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    final completed = _goals.where((g) => g['completed'] == true).length;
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.flag, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            /* TODO(i18n) */ 'Goal Board',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          if (_goals.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
              ),
              child: Text(
                /* TODO(i18n) */ '$completed/${_goals.length} done',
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

  Widget _buildAddGoal(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: List.generate(_icons.length, (i) {
              final selected = _selectedIcon == i;
              return GestureDetector(
                onTap: () => setState(() => _selectedIcon = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? theme.colorScheme.primary.withValues(alpha: 0.2)
                        : null,
                    border: selected
                        ? Border.all(color: theme.colorScheme.primary)
                        : null,
                  ),
                  child: Text(
                    _icons[i],
                    style: TextStyle(fontSize: selected ? 22 : 18),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _goalCtrl,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Goal name',
                    hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    filled: true,
                    fillColor: tokens.panelElevated,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _targetCtrl,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Target #',
                    hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    filled: true,
                    fillColor: tokens.panelElevated,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _addGoal,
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
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGoalsList(AppDesignTokens tokens, ThemeData theme) {
    if (_goals.isEmpty) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelElevated,
              ),
              child: Icon(
                Icons.flag_outlined,
                size: 32,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              /* TODO(i18n) */ 'No goals yet',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
            Text(
              /* TODO(i18n) */ 'Set your first goal above!',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _goals.length,
      itemBuilder: (_, i) {
        final goal = _goals[i];
        final progress = (goal['current'] as int) / (goal['target'] as int);
        final completed = goal['completed'] as bool;

        return Dismissible(
          key: Key('${goal['created']}'),
          onDismissed: (_) => _deleteGoal(i),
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
            glow: completed,
            glowColor: const Color(0xFF4CAF50),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      goal['icon'] ?? '',
                      style: TextStyle(
                        fontSize: 28,
                        color: completed
                            ? Colors.white.withValues(alpha: 0.30)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal['name'] ?? '',
                            style: GoogleFonts.outfit(
                              color: completed
                                  ? tokens.textMuted
                                  : tokens.onSurface,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              decoration: completed
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          Text(
                            /* TODO(i18n) */ '${goal['current']}/${goal['target']}',
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!completed)
                      GestureDetector(
                        onTap: () => _incrementGoal(i),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.15,
                            ),
                            border: Border.all(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          child: Icon(
                            Icons.add,
                            color: theme.colorScheme.primary,
                            size: 18,
                          ),
                        ),
                      ),
                    if (completed)
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF4CAF50),
                        size: 28,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress.clamp(0, 1)),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: tokens.panelMuted,
                      valueColor: AlwaysStoppedAnimation(
                        completed
                            ? const Color(0xFF4CAF50)
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  /* TODO(i18n) */ '${(progress * 100).toInt()}%',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
