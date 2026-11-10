import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class CalorieTrackerPage extends StatefulWidget {
  const CalorieTrackerPage({super.key});
  @override
  State<CalorieTrackerPage> createState() => _CalorieTrackerPageState();
}

class _CalorieTrackerPageState extends State<CalorieTrackerPage>
    with SingleTickerProviderStateMixin {
  final _foodCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  List<Map<String, dynamic>> _foods = [];
  final int _dailyGoal = 2000;
  late AnimationController _progressCtrl;

  static const _mealTypes = [
    '🌅 Breakfast',
    '☀️ Lunch',
    '🌙 Dinner',
    '🍎 Snack',
  ];
  int _selectedMeal = 0;

  int get _totalCalories =>
      _foods.fold(0, (sum, f) => sum + ((f['calories'] as num?)?.toInt() ?? 0));

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _loadFoods().then((_) => _progressCtrl.forward());
  }

  @override
  void dispose() {
    _foodCtrl.dispose();
    _calCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  /// Calendar-day key (`yyyy-MM-dd`) used to bucket entries.
  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// True when [rawDate] falls on the same calendar day as [day].
  /// Parses the stored value instead of doing a fragile `startsWith` match.
  static bool _isSameDay(Object? rawDate, DateTime day) {
    if (rawDate is! String || rawDate.isEmpty) return false;
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) return false;
    final local = parsed.isUtc ? parsed.toLocal() : parsed;
    return local.year == day.year &&
        local.month == day.month &&
        local.day == day.day;
  }

  Future<void> _loadFoods() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('calorie_entries') ?? '[]';
    final today = DateTime.now();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _foods = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((f) => _isSameDay(f['date'], today))
            .toList();
      }
    } catch (e, st) {
      AppLogger.error('Catch error', '', e, st);
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveFoods() async {
    final prefs = PrefsCache.instance;
    final all = prefs.getString('calorie_entries') ?? '[]';
    List<Map<String, dynamic>> allFoods = [];
    try {
      final decoded = jsonDecode(all);
      if (decoded is List) {
        allFoods = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e, st) {
      AppLogger.error('Catch error', '', e, st);
    }
    final today = DateTime.now();
    allFoods.removeWhere((f) => _isSameDay(f['date'], today));
    allFoods.addAll(_foods);
    await prefs.setString('calorie_entries', jsonEncode(allFoods));
  }

  void _addFood() {
    if (_foodCtrl.text.trim().isEmpty || _calCtrl.text.trim().isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final cals = int.tryParse(_calCtrl.text.trim()) ?? 0;
    setState(() {
      _foods.add({
        'name': _foodCtrl.text.trim(),
        'calories': cals,
        'meal': _mealTypes[_selectedMeal],
        'date': _dayKey(DateTime.now()),
        'time': DateTime.now().millisecondsSinceEpoch,
      });
    });
    _foodCtrl.clear();
    _calCtrl.clear();
    _saveFoods();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final progress = (_totalCalories / _dailyGoal).clamp(0.0, 1.0);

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
              _buildCalorieSummary(tokens, theme, progress),
              _buildMealSelector(tokens, theme),
              _buildAddFood(tokens, theme),
              Expanded(child: _buildFoodList(tokens, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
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
          Icon(Icons.restaurant, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          /* TODO(i18n) */ Text(
            'Calorie Tracker',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieSummary(
    AppDesignTokens tokens,
    ThemeData theme,
    double progress,
  ) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _progressCtrl,
            builder: (_, _) {
              final animProgress =
                  Curves.easeOutCubic.transform(_progressCtrl.value) * progress;
              final ringColor = progress > 1.0
                  ? tokens.glowColor
                  : theme.colorScheme.primary;
              return SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: ringColor.withValues(
                              alpha:
                                  0.15 + sin(_progressCtrl.value * pi) * 0.05,
                            ),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CircularProgressIndicator(
                        value: animProgress,
                        strokeWidth: 10,
                        backgroundColor: tokens.panelMuted,
                        valueColor: AlwaysStoppedAnimation(ringColor),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_totalCalories',
                          style: GoogleFonts.outfit(
                            color: tokens.onSurface,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '/ $_dailyGoal kcal',
                          style: GoogleFonts.outfit(
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _macroItem(
                'Remaining',
                '${_dailyGoal - _totalCalories}',
                const Color(0xFF4CAF50),
                tokens,
              ),
              _macroItem(
                'Eaten',
                '$_totalCalories',
                theme.colorScheme.primary,
                tokens,
              ),
              _macroItem(
                'Goal',
                '$_dailyGoal',
                const Color(0xFFFFEB3B),
                tokens,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroItem(
    String label,
    String value,
    Color color,
    AppDesignTokens tokens,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            color: color,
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

  Widget _buildMealSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _mealTypes.length,
        itemBuilder: (_, i) {
          final selected = _selectedMeal == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedMeal = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : tokens.panelElevated,
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : tokens.outline,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                _mealTypes[i],
                style: GoogleFonts.outfit(
                  color: selected ? theme.colorScheme.primary : tokens.textSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddFood(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _foodCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Food name',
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
              controller: _calCtrl,
              keyboardType: TextInputType.number,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'kcal',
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
            onTap: _addFood,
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
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodList(AppDesignTokens tokens, ThemeData theme) {
    if (_foods.isEmpty) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu, size: 48, color: tokens.textMuted),
            const SizedBox(height: 8),
            /* TODO(i18n) */ Text(
              'No food logged today',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _foods.length,
      itemBuilder: (_, i) {
        final food = _foods[_foods.length - 1 - i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 350 + i * 60),
          curve: Curves.easeOutCubic,
          builder: (_, value, child) {
            return Transform.translate(
              offset: Offset(20 * (1 - value), 0),
              child: Opacity(opacity: value, child: child),
            );
          },
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Text(
                  ((food['meal']?.toString() ?? '🍽').length >= 2
                      ? (food['meal']?.toString() ?? '🍽').substring(0, 2)
                      : (food['meal']?.toString() ?? '🍽')),
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        food['name'] ?? '',
                        style: GoogleFonts.outfit(
                          color: tokens.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        food['meal'] ?? '',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${food['calories']} kcal',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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
