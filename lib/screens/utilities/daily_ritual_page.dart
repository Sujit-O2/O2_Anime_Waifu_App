import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// DAILY RITUAL ENGINE — Morning Ceremony Screen
///
/// A gorgeous animated page that greets the user on first app open each day.
/// Everything it renders is a real read: the streak comes from [StreakService],
/// the goals come from the lifestyle goals chosen during onboarding and are
/// persisted in [PrefsKeys.dailyGoalsState]. Tiles without a real data source
/// render an honest empty state instead of a made-up number.
/// ═══════════════════════════════════════════════════════════════════════════

class DailyRitualPage extends StatefulWidget {
  const DailyRitualPage({super.key});

  @override
  State<DailyRitualPage> createState() => _DailyRitualPageState();
}

class _DailyRitualPageState extends State<DailyRitualPage>
    with TickerProviderStateMixin {
  /// Header + time, quote, untracked card, goals, explore row, action card.
  static const int _cardCount = 6;

  /// Affection granted the first time a goal is ticked off, once per day.
  static const int _pointsPerGoal = 10;

  late final AnimationController _entranceCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _cardOpacities;
  late final List<Animation<Offset>> _cardSlides;

  int _streakDays = 0;
  List<DailyGoal> _goals = const <DailyGoal>[];
  List<bool> _goalDone = const <bool>[];
  Set<String> _awardedGoals = <String>{};
  bool _loading = true;

  static const _quotes = [
    '"The only way to do great work is to love what you do." — Steve Jobs',
    '"Be yourself; everyone else is already taken." — Oscar Wilde',
    '"In the middle of difficulty lies opportunity." — Albert Einstein',
    '"Happiness is not something ready-made. It comes from your actions." — Dalai Lama',
    '"The future belongs to those who believe in the beauty of their dreams." — Eleanor Roosevelt',
    '"Every day is a new beginning. Take a deep breath and start again."',
    '"Small steps every day lead to big results."',
    '"You are capable of amazing things."',
  ];

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning ☀️';
    if (hour < 17) return 'Good afternoon 🌤️';
    if (hour < 21) return 'Good evening 🌅';
    return 'Sweet dreams 🌙';
  }

  String get _quote => _quotes[DateTime.now().day % _quotes.length];

  int get _goalsCompleted => _goalDone.where((done) => done).length;

  @override
  void initState() {
    super.initState();

    // Entrance fade + slide
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    // Ambient glow pulse
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // Staggered card reveals
    _staggerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    _cardOpacities = List.generate(_cardCount, (i) {
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _staggerCtrl,
          curve: Interval(i * 0.12, (i * 0.12) + 0.3, curve: Curves.easeOut),
        ),
      );
    });

    _cardSlides = List.generate(_cardCount, (i) {
      return Tween<Offset>(
        begin: const Offset(0, 0.15),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _staggerCtrl,
          curve: Interval(
            i * 0.12,
            (i * 0.12) + 0.3,
            curve: Curves.easeOutCubic,
          ),
        ),
      );
    });

    unawaited(_load());
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _glowCtrl.dispose();
    _staggerCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final streak = await StreakService.getStreak();
    final prefs = PrefsCache.instance;
    final goals = DailyGoalPlan.forDay(prefs);
    final state = DailyGoalStore.loadState(prefs, goals.length);
    final awarded = DailyGoalStore.loadAwarded(prefs);
    if (!mounted) return;
    setState(() {
      _streakDays = streak.current;
      _goals = goals;
      _goalDone = state;
      _awardedGoals = awarded;
      _loading = false;
    });
  }

  Future<void> _toggleGoal(int index) async {
    if (index < 0 || index >= _goals.length) return;
    final goal = _goals[index];
    final completing = !_goalDone[index];
    final alreadyRewarded = _awardedGoals.contains(goal.id);

    HapticGate.run(HapticFeedback.selectionClick);
    final next = List<bool>.from(_goalDone)..[index] = completing;
    setState(() => _goalDone = next);
    await DailyGoalStore.saveState(PrefsCache.instance, next);

    if (!completing || alreadyRewarded) return;
    // Marked before granting so a rebuild or a second tap cannot double-grant.
    await DailyGoalStore.markAwarded(PrefsCache.instance, goal.id);
    await AffectionService.instance.addPoints(_pointsPerGoal);
    if (!mounted) return;
    setState(() => _awardedGoals = <String>{..._awardedGoals, goal.id});
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final isMorning = hour < 12;
    final isEvening = hour >= 21;
    final accentColor = isMorning
        ? const Color(0xFFFFB74D)
        : isEvening
        ? const Color(0xFF7C4DFF)
        : const Color(0xFF00BCD4);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: isMorning
            ? ParticlePreset.sakura
            : isEvening
            ? ParticlePreset.starfield
            : ParticlePreset.fireflies,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withValues(alpha: 0.08),
                const Color(0xFF0A0A1A),
                const Color(0xFF050510),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) => Opacity(
                opacity: _entranceCtrl.value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - _entranceCtrl.value)),
                  child: child,
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    _buildHeader(accentColor),
                    const SizedBox(height: 32),
                    _buildTimeCard(accentColor, 0),
                    const SizedBox(height: 16),
                    _buildQuoteCard(accentColor, 1),
                    const SizedBox(height: 16),
                    _buildUntrackedCard(accentColor, 2),
                    const SizedBox(height: 16),
                    _buildGoalCard(accentColor, 3),
                    const SizedBox(height: 16),
                    _buildExploreCard(accentColor, 4),
                    const SizedBox(height: 16),
                    _buildActionCard(accentColor, 5),
                    const SizedBox(height: 40),
                    _buildDismissButton(accentColor),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date
        Text(
          _formatDate(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.35),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        // Greeting
        AnimatedBuilder(
          animation: _glowCtrl,
          builder: (_, _) {
            final glow = 0.6 + _glowCtrl.value * 0.4;
            return Text(
              _greeting,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: glow),
                fontSize: 32,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          "Here's your daily briefing ✨",
          style: GoogleFonts.outfit(
            color: accent.withValues(alpha: 0.6),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeCard(Color accent, int index) {
    final streakLabel = _loading
        ? '…'
        : _streakDays > 0
        ? 'Day $_streakDays'
        : 'Start a streak';
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Row(
            children: [
              // Time
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TimeOfDay.now().format(context),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _dayOfWeek(),
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Streak badge — real value from StreakService.
              Semantics(
                label: _streakDays > 0
                    ? '$_streakDays day streak'
                    : 'No active streak yet',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accent.withValues(alpha: 0.2),
                        accent.withValues(alpha: 0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.15),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🔥', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        streakLabel,
                        style: GoogleFonts.outfit(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

  Widget _buildQuoteCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.format_quote_rounded,
                    color: accent.withValues(alpha: 0.5),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'DAILY QUOTE',
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _quote,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sleep / mood / energy have no real data source yet, so nothing is
  /// invented here — the card says so and points at the one screen that does
  /// collect something real.
  Widget _buildUntrackedCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: PremiumEmptyState(
            icon: Icons.insights_rounded,
            title: 'Not tracked yet',
            subtitle:
                'Sleep, mood and energy have no data source yet, so no '
                'numbers are shown here. Log your mood to start building real '
                'history.',
            actionText: 'Track your mood',
            onAction: () => Navigator.pushNamed(context, AppRouter.moodTracker),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.flag_rounded,
                    color: accent.withValues(alpha: 0.6),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'TODAY\'S GOALS',
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _loading ? '…' : '$_goalsCompleted/${_goals.length} done',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tick one off for +$_pointsPerGoal affection · once each per day',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.30),
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 8),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                )
              else
                ..._goals.asMap().entries.map(
                  (entry) => _buildGoalRow(entry.key, entry.value, accent),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalRow(int index, DailyGoal goal, Color accent) {
    final done = index < _goalDone.length && _goalDone[index];
    return Semantics(
      label: done ? '${goal.label}, done' : goal.label,
      hint: done ? null : 'Double tap to mark as done',
      child: InkWell(
        onTap: () => _toggleGoal(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? accent.withValues(alpha: 0.25) : null,
                  border: Border.all(
                    color: done ? accent : accent.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  done ? Icons.check_rounded : Icons.circle_outlined,
                  color: done ? accent : accent.withValues(alpha: 0.3),
                  size: done ? 13 : 10,
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                goal.icon,
                size: 16,
                color: Colors.white.withValues(alpha: done ? 0.25 : 0.45),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  goal.label,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: done ? 0.38 : 0.65),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreCard(Color accent, int index) {
    const entries = <(String, IconData, String)>[
      ('Daily Challenge', Icons.emoji_events_rounded, AppRouter.dailyChallenge),
      ('Quest Board', Icons.public_rounded, AppRouter.globalQuestBoard),
      ('Couples', Icons.favorite_rounded, AppRouter.dailyCoupleChallenge),
    ];
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KEEP THE DAY GOING',
                style: GoogleFonts.outfit(
                  color: accent.withValues(alpha: 0.5),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in entries)
                    _ExploreChip(
                      label: entry.$1,
                      icon: entry.$2,
                      onTap: () => Navigator.pushNamed(context, entry.$3),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: GestureDetector(
          onTap: () {
            HapticGate.run(HapticFeedback.mediumImpact);
            Navigator.pop(context);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent, accent.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'START YOUR DAY',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDismissButton(Color accent) {
    return Center(
      child: GestureDetector(
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          Navigator.pop(context);
        },
        child: Text(
          'Skip for now',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.25),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  String _dayOfWeek() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[DateTime.now().weekday - 1];
  }
}

/// A chip that opens one of the app's engagement surfaces.
class _ExploreChip extends StatelessWidget {
  const _ExploreChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.6)),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One goal the user can tick off today.
class DailyGoal {
  final String id;
  final String label;
  final IconData icon;

  const DailyGoal(this.id, this.label, this.icon);
}

/// Builds today's goal list from the lifestyle goals chosen during onboarding,
/// topped up with a deterministic per-weekday rotation so the list is never
/// empty and never repeats a goal.
class DailyGoalPlan {
  DailyGoalPlan._();

  static const int maxGoals = 4;

  /// Substring-matched against the normalised lifestyle goal ids.
  static const List<(String, DailyGoal)> _byLifestyle = [
    (
      'fitness',
      DailyGoal(
        'fitness',
        'Move your body for 20 minutes',
        Icons.directions_run,
      ),
    ),
    (
      'water',
      DailyGoal(
        'hydration',
        'Drink 6 glasses of water',
        Icons.water_drop_outlined,
      ),
    ),
    (
      'health',
      DailyGoal(
        'health',
        'Stretch and take a short walk',
        Icons.favorite_outline,
      ),
    ),
    (
      'sleep',
      DailyGoal('sleep', 'Wind down before midnight', Icons.bedtime_outlined),
    ),
    (
      'study',
      DailyGoal(
        'study',
        'Finish one focused study block',
        Icons.menu_book_outlined,
      ),
    ),
    (
      'work',
      DailyGoal(
        'work',
        'Clear one thing off your to-do list',
        Icons.work_outline,
      ),
    ),
    (
      'read',
      DailyGoal('reading', 'Read for 20 minutes', Icons.auto_stories_outlined),
    ),
    (
      'mindful',
      DailyGoal(
        'mindfulness',
        'Breathe mindfully for 5 minutes',
        Icons.self_improvement,
      ),
    ),
    (
      'meditat',
      DailyGoal(
        'mindfulness',
        'Breathe mindfully for 5 minutes',
        Icons.self_improvement,
      ),
    ),
    (
      'social',
      DailyGoal(
        'social',
        'Reach out to someone you care about',
        Icons.chat_bubble_outline,
      ),
    ),
    (
      'creativ',
      DailyGoal(
        'creative',
        'Make something — anything counts',
        Icons.brush_outlined,
      ),
    ),
    (
      'money',
      DailyGoal('finance', 'Tidy up one money thing', Icons.savings_outlined),
    ),
    (
      'outdoor',
      DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
    ),
    (
      'nature',
      DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
    ),
    (
      'anime',
      DailyGoal('anime', 'Watch an episode you love', Icons.tv_outlined),
    ),
    (
      'focus',
      DailyGoal(
        'focus',
        'One distraction-free focus block',
        Icons.center_focus_strong,
      ),
    ),
    (
      'wellness',
      DailyGoal(
        'wellness',
        'Take a 20 minute walk or stretch',
        Icons.directions_walk,
      ),
    ),
    (
      'selfcare',
      DailyGoal(
        'selfcare',
        'Ten minutes that are only for you',
        Icons.spa_outlined,
      ),
    ),
    (
      'budgeting',
      DailyGoal('finance', 'Tidy up one money thing', Icons.savings_outlined),
    ),
  ];

  static const List<DailyGoal> _rotation = [
    DailyGoal(
      'hydration',
      'Drink 6 glasses of water',
      Icons.water_drop_outlined,
    ),
    DailyGoal('fitness', 'Move your body for 20 minutes', Icons.directions_run),
    DailyGoal(
      'focus',
      'One distraction-free focus block',
      Icons.center_focus_strong,
    ),
    DailyGoal('reading', 'Read for 20 minutes', Icons.auto_stories_outlined),
    DailyGoal(
      'mindfulness',
      'Breathe mindfully for 5 minutes',
      Icons.self_improvement,
    ),
    DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
  ];

  /// Goals for [now]'s day, never empty and never longer than [maxGoals].
  static List<DailyGoal> forDay(SharedPreferences prefs, {DateTime? now}) {
    final day = now ?? DateTime.now();
    final goals = <DailyGoal>[];
    final seen = <String>{};
    for (final goal in _rotated(_fromLifestyle(prefs), day)) {
      if (goals.length >= maxGoals) break;
      if (seen.add(goal.id)) goals.add(goal);
    }
    for (final goal in _rotationForDay(day)) {
      if (goals.length >= maxGoals) break;
      if (seen.add(goal.id)) goals.add(goal);
    }
    return goals;
  }

  /// Cycles a selection longer than [maxGoals] by weekday, so a big selection is
  /// not silently truncated to its first entries every single day.
  static List<DailyGoal> _rotated(List<DailyGoal> goals, DateTime day) {
    if (goals.length <= maxGoals) return goals;
    final start = (day.weekday - 1) % goals.length;
    return [
      for (var i = 0; i < goals.length; i++) goals[(start + i) % goals.length],
    ];
  }

  static List<DailyGoal> _rotationForDay(DateTime day) {
    final start = day.weekday % _rotation.length;
    return [
      for (var i = 0; i < maxGoals; i++)
        _rotation[(start + i) % _rotation.length],
    ];
  }

  /// Handles a missing, empty or malformed selection by falling back to the
  /// weekday rotation.
  static List<DailyGoal> _fromLifestyle(SharedPreferences prefs) {
    final String? raw = prefs.getString(PrefsKeys.lifestyleGoals);
    if (raw == null || raw.isEmpty) return const <DailyGoal>[];
    List<dynamic> decoded;
    try {
      final value = jsonDecode(raw);
      if (value is! List) return const <DailyGoal>[];
      decoded = value;
    } on FormatException {
      return const <DailyGoal>[];
    }

    final goals = <DailyGoal>[];
    for (final selection in decoded) {
      if (selection is! String) continue;
      final normalized = selection.toLowerCase().replaceAll(
        RegExp('[^a-z]'),
        '',
      );
      if (normalized.isEmpty) continue;
      for (final entry in _byLifestyle) {
        if (normalized.contains(entry.$1)) {
          goals.add(entry.$2);
          break;
        }
      }
    }
    return goals;
  }
}

/// Persists today's goal completion and which goals were already paid out.
class DailyGoalStore {
  DailyGoalStore._();

  /// Ids of the goals already granted affection today.
  static const String _awardedKey = 'daily_goals_awarded_v1';

  /// Day the [_awardedKey] ledger belongs to.
  static const String _awardedDateKey = 'daily_goals_awarded_date_v1';

  static List<bool> loadState(
    SharedPreferences prefs,
    int count, {
    DateTime? now,
  }) {
    if (prefs.getString(PrefsKeys.dailyGoalsDate) != _iso(now)) {
      return List<bool>.filled(count, false);
    }
    final String? raw = prefs.getString(PrefsKeys.dailyGoalsState);
    if (raw == null || raw.isEmpty) return List<bool>.filled(count, false);
    List<dynamic> decoded;
    try {
      final value = jsonDecode(raw);
      if (value is! List) return List<bool>.filled(count, false);
      decoded = value;
    } on FormatException {
      return List<bool>.filled(count, false);
    }
    return List<bool>.generate(
      count,
      (i) => i < decoded.length && decoded[i] == true,
      growable: false,
    );
  }

  static Future<void> saveState(
    SharedPreferences prefs,
    List<bool> state, {
    DateTime? now,
  }) async {
    await prefs.setString(PrefsKeys.dailyGoalsState, jsonEncode(state));
    await prefs.setString(PrefsKeys.dailyGoalsDate, _iso(now));
  }

  /// Goals already rewarded today; empty on any other day.
  static Set<String> loadAwarded(SharedPreferences prefs, {DateTime? now}) {
    if (prefs.getString(_awardedDateKey) != _iso(now)) {
      return <String>{};
    }
    final String? raw = prefs.getString(_awardedKey);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final value = jsonDecode(raw);
      if (value is! List) return <String>{};
      return value.whereType<String>().toSet();
    } on FormatException {
      return <String>{};
    }
  }

  static Future<void> markAwarded(
    SharedPreferences prefs,
    String goalId, {
    DateTime? now,
  }) async {
    final awarded = loadAwarded(prefs, now: now)..add(goalId);
    await prefs.setString(_awardedDateKey, _iso(now));
    await prefs.setString(_awardedKey, jsonEncode(awarded.toList()..sort()));
  }

  static String _iso(DateTime? now) {
    final day = now ?? DateTime.now();
    return StreakService.isoDate(day);
  }
}

/// Glass-style card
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
