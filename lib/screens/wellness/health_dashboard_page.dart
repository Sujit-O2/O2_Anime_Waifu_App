import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class HealthDashboardPage extends StatefulWidget {
  const HealthDashboardPage({super.key});
  @override
  State<HealthDashboardPage> createState() => _HealthDashboardPageState();
}

class _HealthDashboardPageState extends State<HealthDashboardPage>
    with SingleTickerProviderStateMixin {
  double _waterIntake = 0;
  double _sleepHours = 7;
  int _steps = 0;
  int _mood = -1;
  double _stress = 50;
  final _waterGoal = 8.0;
  late AnimationController _scoreAnimCtrl;

  static const _moods = ['😄', '🙂', '😐', '😔', '😤', '😴'];

  @override
  void initState() {
    super.initState();
    _scoreAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _loadData().then((_) => _scoreAnimCtrl.forward());
  }

  @override
  void dispose() {
    _scoreAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = PrefsCache.instance;
    setState(() {
      _waterIntake = prefs.getDouble('health_water') ?? 0;
      _sleepHours = prefs.getDouble('health_sleep') ?? 7;
      _steps = prefs.getInt('health_steps') ?? 0;
      _mood = prefs.getInt('health_mood') ?? -1;
      _stress = prefs.getDouble('health_stress') ?? 50;
    });
  }

  Future<void> _saveData() async {
    final prefs = PrefsCache.instance;
    await prefs.setDouble('health_water', _waterIntake);
    await prefs.setDouble('health_sleep', _sleepHours);
    await prefs.setInt('health_steps', _steps);
    await prefs.setInt('health_mood', _mood);
    await prefs.setDouble('health_stress', _stress);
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildOverallScore(tokens, theme),
                      const SizedBox(height: 12),
                      _buildWaterTracker(tokens, theme),
                      const SizedBox(height: 12),
                      _buildSleepTracker(tokens, theme),
                      const SizedBox(height: 12),
                      _buildStepsTracker(tokens, theme),
                      const SizedBox(height: 12),
                      _buildMoodTracker(tokens, theme),
                      const SizedBox(height: 12),
                      _buildStressTracker(tokens, theme),
                      const SizedBox(height: 12),
                      _buildRecommendations(tokens, theme),
                    ],
                  ),
                ),
              ),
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
          Icon(Icons.favorite, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Health Dashboard',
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

  Widget _buildOverallScore(AppDesignTokens tokens, ThemeData theme) {
    final waterScore = (_waterIntake / _waterGoal * 25).clamp(0, 25);
    final sleepScore = (_sleepHours / 8 * 25).clamp(0, 25);
    final stepsScore = (_steps / 10000 * 25).clamp(0, 25);
    final moodScore = _mood >= 0 ? 25.0 : 0.0;
    final total = (waterScore + sleepScore + stepsScore + moodScore).round();

    final scoreColor = total > 70
        ? const Color(0xFF4CAF50)
        : total > 40
        ? const Color(0xFFFFEB3B)
        : theme.colorScheme.primary;

    return GlassCard(
      glow: true,
      glowColor: scoreColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Health Score',
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _scoreAnimCtrl,
            builder: (_, _) {
              final animProgress = Curves.easeOutCubic.transform(
                _scoreAnimCtrl.value,
              );
              return SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: scoreColor.withValues(
                              alpha: 0.15 * animProgress,
                            ),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: animProgress * total / 100,
                        strokeWidth: 8,
                        backgroundColor: tokens.panelMuted,
                        valueColor: AlwaysStoppedAnimation(scoreColor),
                      ),
                    ),
                    Text(
                      '${(total * animProgress).round()}',
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Text(
            total > 70
                ? 'Great job! 🎉'
                : total > 40
                ? 'Keep going! 💪'
                : 'Take care of yourself! 💜',
            style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterTracker(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Row(
        children: [
          const Text('💧', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Water Intake',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${_waterIntake.toInt()}/${_waterGoal.toInt()} glasses',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2196F3).withValues(alpha: 0.2),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: LinearProgressIndicator(
                    value: (_waterIntake / _waterGoal).clamp(0, 1),
                    backgroundColor: tokens.panelMuted,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF2196F3)),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() => _waterIntake++);
              _saveData();
            },
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2196F3).withValues(alpha: 0.2),
              ),
              child: const Icon(Icons.add, color: Color(0xFF2196F3), size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepTracker(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Row(
        children: [
          const Text('😴', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sleep',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${_sleepHours.toStringAsFixed(1)} hours',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
                Slider(
                  value: _sleepHours,
                  min: 0,
                  max: 12,
                  divisions: 24,
                  onChanged: (v) => setState(() => _sleepHours = v),
                  onChangeEnd: (_) => _saveData(),
                  activeColor: const Color(0xFF9C27B0),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsTracker(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Row(
        children: [
          const Text('👟', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Steps',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '$_steps / 10,000',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: LinearProgressIndicator(
                    value: (_steps / 10000).clamp(0, 1),
                    backgroundColor: tokens.panelMuted,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              _stepButton(Icons.remove, () {
                if (_steps > 0) {
                  setState(() => _steps -= 500);
                  _saveData();
                }
              }),
              _stepButton(Icons.add, () {
                setState(() => _steps += 500);
                _saveData();
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
        ),
        child: Icon(icon, color: const Color(0xFF4CAF50), size: 22),
      ),
    );
  }

  Widget _buildMoodTracker(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Mood',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_moods.length, (i) {
              final selected = _mood == i;
              return GestureDetector(
                onTap: () {
                  setState(() => _mood = i);
                  _saveData();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? theme.colorScheme.primary.withValues(alpha: 0.2)
                        : null,
                    border: selected
                        ? Border.all(color: theme.colorScheme.primary, width: 2)
                        : null,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.2,
                              ),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    _moods[i],
                    style: TextStyle(fontSize: selected ? 30 : 24),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStressTracker(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Stress Level',
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                _stress < 30
                    ? 'Low 😌'
                    : _stress < 60
                    ? 'Medium 😐'
                    : 'High 😰',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Slider(
            value: _stress,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (v) => setState(() => _stress = v),
            onChangeEnd: (_) => _saveData(),
            activeColor: _stress < 30
                ? const Color(0xFF4CAF50)
                : _stress < 60
                ? const Color(0xFFFFEB3B)
                : theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(AppDesignTokens tokens, ThemeData theme) {
    final tips = <String>[];
    if (_waterIntake < _waterGoal) tips.add('💧 Drink more water today!');
    if (_sleepHours < 7) tips.add('😴 Try to get 7-8 hours of sleep.');
    if (_steps < 5000) tips.add('🚶 Take a walk to reach 10K steps!');
    if (_stress > 60) tips.add('🧘 Try a breathing exercise.');
    if (_mood < 0) tips.add('😊 Log your mood to track patterns.');
    if (tips.isEmpty) tips.add('🎉 You\'re doing great! Keep it up!');

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💡 Recommendations',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          ...tips.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                t,
                style: GoogleFonts.outfit(
                  color: tokens.textSoft,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
