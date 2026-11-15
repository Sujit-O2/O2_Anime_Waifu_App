import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Future You Simulation v2 — "If I keep doing this, where will I be?"
/// Uses your habits, streak, and time usage to make predictions with animated visualizations.
class FutureSimPage extends StatefulWidget {
  const FutureSimPage({super.key});
  @override
  State<FutureSimPage> createState() => _FutureSimPageState();
}

class _FutureSimPageState extends State<FutureSimPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late AnimationController _shakeCtrl;
  late Animation<double> _fadeAnim;
  bool _simulating = false;
  Map<String, dynamic> _prediction = {};
  int _selectedMonths = 0;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('future_sim'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _simulate(int months) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _simulating = true;
      _selectedMonths = months;
    });
    await Future.delayed(const Duration(seconds: 2));

    final streak = AffectionService.instance.streakDays;
    final xp = AffectionService.instance.points;
    final prefs = PrefsCache.instance;
    final goalsJson = prefs.getString('goal_tracker_goals');
    int goalCount = 0;
    if (goalsJson != null) {
      try {
        final decoded = jsonDecode(goalsJson);
        if (decoded is List) goalCount = decoded.length;
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }

    final projectedXp = xp + (streak * 15 * months);
    final projectedLevel = projectedXp > 5000
        ? 'Legendary'
        : projectedXp > 2000
        ? 'Master'
        : projectedXp > 1000
        ? 'Expert'
        : projectedXp > 500
        ? 'Skilled'
        : 'Beginner';
    final consistency = streak >= 7
        ? 'HIGH'
        : streak >= 3
        ? 'MEDIUM'
        : 'LOW';

    if (!mounted) return;
    setState(() {
      _simulating = false;
      _prediction = {
        'months': months,
        'projectedXp': projectedXp,
        'projectedLevel': projectedLevel,
        'consistency': consistency,
        'streak': streak,
        'goalsActive': goalCount,
        'growth': streak >= 7
            ? '📈 Exponential Growth'
            : streak >= 3
            ? '📊 Steady Progress'
            : '📉 Needs Improvement',
        'personality': streak >= 7
            ? 'Disciplined & focused — keep this momentum going!'
            : streak >= 3
            ? 'Making progress but inconsistent. Try building streaks.'
            : 'Not enough data yet. Start building daily habits!',
        'skills': projectedXp > 2000
            ? ['Leadership', 'Coding mastery', 'Self-discipline']
            : projectedXp > 1000
            ? ['Consistency', 'Problem-solving']
            : ['Getting started'],
      };
    });
    _fadeCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return FeaturePageV2(
      title: 'FUTURE YOU',
      subtitle: 'Time travel predictions',
      onBack: () => Navigator.pop(context),
      content: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // ── Hero ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      Colors.deepPurpleAccent.withValues(alpha: 0.1),
                      Colors.cyanAccent.withValues(alpha: 0.05),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.deepPurpleAccent.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🔮', style: TextStyle(fontSize: 52)),
                    const SizedBox(height: 10),
                    Text(
                      'If I keep doing this,\nwhere will I be?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Based on your habits, streaks & XP',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Time period buttons
              Text(
                'SELECT TIME PERIOD',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _timeBtn('1 Month', 1),
                  _timeBtn('3 Months', 3),
                  _timeBtn('6 Months', 6),
                  _timeBtn('1 Year', 12),
                ],
              ),
              const SizedBox(height: 20),

              if (_simulating)
                Column(
                  children: [
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(
                      color: Colors.deepPurpleAccent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Consulting the future...',
                      style: GoogleFonts.outfit(
                        color: Colors.deepPurpleAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              else if (_prediction.isNotEmpty)
                Column(
                  children: [
                    _predCard(
                      '🎯 Projected Level',
                      '${_prediction['projectedLevel']} (${_prediction['projectedXp']} XP)',
                      Colors.cyanAccent,
                    ),
                    _predCard(
                      '📊 Growth Trend',
                      '${_prediction['growth']}',
                      Colors.greenAccent,
                    ),
                    _predCard(
                      '🔥 Consistency',
                      '${_prediction['consistency']} (${_prediction['streak']}-day streak)',
                      Colors.amberAccent,
                    ),
                    _predCard(
                      '🎮 Goals Active',
                      '${_prediction['goalsActive']} goals tracked',
                      tokens.glowColor,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.deepPurpleAccent.withValues(alpha: 0.1),
                            Colors.cyanAccent.withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.deepPurpleAccent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🧠 AI Assessment (${_prediction['months']}mo)',
                            style: GoogleFonts.outfit(
                              color: Colors.deepPurpleAccent,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),                          Text(
                            '${_prediction['personality']}',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),                          Text(
                            'Projected Skills:',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...(_prediction['skills'] as List).map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(
                                left: 8,
                                bottom: 4,
                              ),                              child: Text(
                                '• $s',
                                style: GoogleFonts.outfit(
                                  color: Colors.cyanAccent.withValues(
                                    alpha: 0.8,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              // ── Waifu Card ──
              GlassCard(
                margin: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    const Text('💕', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),                    Expanded(
                      child: Text(
                        _prediction.isEmpty
                            ? '"Let me see into your future, Darling~"'
                            : _selectedMonths >= 12
                            ? '"A whole year together? I\'ll make sure it\'s amazing, Darling~ 💕"'
                            : '"Your future is looking bright, Darling! Keep going~"',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timeBtn(String label, int months) {
    return GestureDetector(
      onTap: () => _simulate(months),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.deepPurpleAccent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.deepPurpleAccent.withValues(alpha: 0.3),
          ),
        ),        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.deepPurpleAccent,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _predCard(String label, String value, Color c) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - val)),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.60),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),            Text(
              value,
              style: GoogleFonts.outfit(
                color: c,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
