import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class DailyStreakRewardsPage extends StatefulWidget {
  const DailyStreakRewardsPage({super.key});
  @override
  State<DailyStreakRewardsPage> createState() => _DailyStreakRewardsPageState();
}

class _DailyStreakRewardsPageState extends State<DailyStreakRewardsPage>
    with SingleTickerProviderStateMixin {
  /// This screen no longer owns any streak persistence — [StreakService] is the
  /// single writer of the `streak_*_v2` keys.
  int _currentStreak = 0;
  int _longestStreak = 0;
  int _totalCheckins = 0;
  List<bool> _weekCheckins = List.filled(7, false);
  String _lastActivityDate = '';
  bool _loading = true;
  late AnimationController _streakPulseCtrl;

  static const _rewards = [
    {'days': 3, 'title': 'Bronze Badge', 'emoji': '🥉', 'color': 0xFFCD7F32},
    {'days': 7, 'title': 'Silver Badge', 'emoji': '🥈', 'color': 0xFFC0C0C0},
    {'days': 14, 'title': 'Gold Badge', 'emoji': '🥇', 'color': 0xFFFFD700},
    {'days': 30, 'title': 'Diamond Badge', 'emoji': '💎', 'color': 0xFF00BCD4},
    {'days': 60, 'title': 'Platinum Badge', 'emoji': '👑', 'color': 0xFF9C27B0},
    {'days': 100, 'title': 'Legendary', 'emoji': '🌟', 'color': 0xFFFF0057},
  ];

  @override
  void initState() {
    super.initState();
    _streakPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    unawaited(_loadData());
  }

  @override
  void dispose() {
    _streakPulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final info = await StreakService.getStreak();
    if (!mounted) return;
    _apply(info);
  }

  Future<void> _checkin() async {
    if (_checkedInToday) return;

    HapticGate.run(HapticFeedback.heavyImpact);
    final info = await StreakService.recordActivity();
    if (!mounted) return;
    _apply(info);
  }

  void _apply(StreakInfo info) {
    setState(() {
      _currentStreak = info.current;
      _longestStreak = info.best;
      _totalCheckins = info.totalDays;
      _weekCheckins = info.week.length == 7
          ? info.week
          : List<bool>.filled(7, false);
      _lastActivityDate = info.lastActivity;
      _loading = false;
    });
  }

  bool get _checkedInToday =>
      _lastActivityDate == StreakService.isoDate(DateTime.now());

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
                      _buildStreakCard(tokens, theme),
                      const SizedBox(height: 16),
                      _buildWeekTracker(tokens, theme),
                      const SizedBox(height: 16),
                      _buildCheckinButton(tokens, theme),
                      const SizedBox(height: 20),
                      _buildRewardsList(tokens, theme),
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.local_fire_department,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Daily Streak',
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

  Widget _buildStreakCard(AppDesignTokens tokens, ThemeData theme) {
    return AnimatedBuilder(
      animation: _streakPulseCtrl,
      builder: (_, _) => GlassCard(
        glow: true,
        glowColor: _currentStreak > 0
            ? const Color(0xFFFF6D00)
            : theme.colorScheme.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<int>(
              tween: Tween(begin: 0, end: _currentStreak),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => Text(
                '🔥 $value',
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              'Day Streak',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statItem('Best', '$_longestStreak', tokens),
                _statItem('Total', '$_totalCheckins', tokens),
                _statItem('Rank', _getRank(), tokens),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getRank() {
    if (_currentStreak >= 100) return '🌟';
    if (_currentStreak >= 60) return '👑';
    if (_currentStreak >= 30) return '💎';
    if (_currentStreak >= 14) return '🥇';
    if (_currentStreak >= 7) return '🥈';
    if (_currentStreak >= 3) return '🥉';
    return '-';
  }

  Widget _statItem(String label, String value, AppDesignTokens tokens) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            color: tokens.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildWeekTracker(AppDesignTokens tokens, ThemeData theme) {
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return GlassCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(7, (i) {
          final done = _weekCheckins[i];
          final today = DateTime.now().weekday - 1 == i;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                days[i],
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? const Color(0xFF4CAF50)
                      : today
                      ? theme.colorScheme.primary.withValues(alpha: 0.2)
                      : tokens.panelMuted,
                  border: Border.all(
                    color: done
                        ? const Color(0xFF4CAF50)
                        : today
                        ? theme.colorScheme.primary
                        : tokens.outline,
                  ),
                  boxShadow: done
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xFF4CAF50,
                            ).withValues(alpha: 0.3),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
                child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : today
                    ? Icon(
                        Icons.circle,
                        color: theme.colorScheme.primary,
                        size: 8,
                      )
                    : null,
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildCheckinButton(AppDesignTokens tokens, ThemeData theme) {
    return PremiumButton(
      text: _loading
          ? 'Loading…'
          : _checkedInToday
          ? '✓ Checked In Today'
          : 'Check In Now',
      icon: _checkedInToday ? Icons.check : Icons.local_fire_department,
      onPressed: (_loading || _checkedInToday) ? null : _checkin,
      width: double.infinity,
    );
  }

  Widget _buildRewardsList(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rewards',
          style: GoogleFonts.outfit(
            color: tokens.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ..._rewards.map((r) {
          final unlocked = _currentStreak >= (r['days'] as int);
          final rewardColor = Color(r['color'] as int);
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            glow: unlocked,
            glowColor: rewardColor,
            child: Row(
              children: [
                Text(
                  r['emoji'] as String,
                  style: TextStyle(
                    fontSize: 28,
                    color: unlocked
                        ? null
                        : Colors.white.withValues(alpha: 0.30),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['title'] as String,
                        style: GoogleFonts.outfit(
                          color: unlocked ? tokens.onSurface : tokens.textMuted,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${r['days']} day streak',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unlocked)
                  Icon(Icons.check_circle, color: rewardColor, size: 24)
                else
                  Icon(Icons.lock_outline, color: tokens.textMuted, size: 20),
              ],
            ),
          );
        }),
      ],
    );
  }
}
