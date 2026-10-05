import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/routine_store.dart';
// The goal model, plan, store and award ledger live in their own library so they
// can be unit-tested without importing this screen's widget tree. Re-exported
// here so every existing import site and test keeps working unchanged.
import 'package:anime_waifu/services/user_profile/daily_goal_store.dart';
export 'package:anime_waifu/services/user_profile/daily_goal_store.dart';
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

  /// Identity the morning ceremony is filed under in
  /// [PrefsKeys.dismissedRoutines] (ROUTINE-013).
  ///
  /// Scoped to the whole ceremony rather than to individual goals: dismissing
  /// the screen is a decision about the screen, and a goal the user still
  /// wanted must not be silently removed from the *plan* — it stays on the
  /// list and its status is reported honestly.
  static const String _routineId = 'daily_ritual';

  late final AnimationController _entranceCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _cardOpacities;
  late final List<Animation<Offset>> _cardSlides;

  int _streakDays = 0;
  List<DailyGoal> _goals = const <DailyGoal>[];
  List<bool> _goalDone = const <bool>[];
  Set<String> _awardedGoals = <String>{};

  /// Goals deliberately passed on today (ROUTINE-005).
  Set<String> _skippedGoals = <String>{};

  /// How the dismiss action behaved this session, so the button's label and
  /// the copy underneath it agree (ROUTINE-013).
  bool _dismissedForToday = false;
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
    final skipped = DailyGoalStore.loadSkipped(prefs);
    if (!mounted) return;
    setState(() {
      _streakDays = streak.current;
      _goals = goals;
      _goalDone = state;
      _awardedGoals = awarded;
      _skippedGoals = skipped;
      _loading = false;
    });
  }

  /// Ticks or unticks a goal.
  ///
  /// Delegates the grant decision to [DailyGoalAwardLedger], which owns the
  /// record-before-grant / undo-restores-eligibility rule for ROUTINE-004.
  Future<void> _toggleGoal(int index) async {
    if (index < 0 || index >= _goals.length) return;
    final goal = _goals[index];
    final completing = !_goalDone[index];

    HapticGate.run(HapticFeedback.selectionClick);
    final next = List<bool>.from(_goalDone)..[index] = completing;
    setState(() => _goalDone = next);

    // Completion is persisted before any reward is considered, so a crash
    // between the two leaves the tick recorded (ROUTINE-007) and never leaves
    // the player with points for a goal they cannot see.
    await DailyGoalStore.saveState(PrefsCache.instance, next);

    final prefs = PrefsCache.instance;
    final granted = await DailyGoalAwardLedger.apply(
      prefs: prefs,
      goalId: goal.id,
      completing: completing,
      alreadyRewarded: _awardedGoals.contains(goal.id),
      points: _pointsPerGoal,
    );

    if (!mounted) return;
    setState(() {
      _awardedGoals = <String>{..._awardedGoals, ...granted.awardedNow};
      _awardedGoals.removeAll(granted.revokedNow);
      if (completing) {
        _skippedGoals.remove(goal.id);
      } else if (granted.revokedNow.contains(goal.id)) {
        // Unticking a goal that had been deliberately skipped restores it to
        // "planned" rather than leaving a stale skip behind (ROUTINE-005).
        _skippedGoals.add(goal.id);
      }
    });
  }

  /// Deliberately skips one goal for today.
  ///
  /// A skip is a decision, not an omission: it is recorded so the goal is
  /// reported as *skipped* rather than silently "still to do" (ROUTINE-005).
  Future<void> _skipGoal(int index) async {
    if (index < 0 || index >= _goals.length) return;
    final goal = _goals[index];
    HapticGate.run(HapticFeedback.lightImpact);
    await DailyGoalStore.markSkipped(PrefsCache.instance, goal.id);
    if (!mounted) return;
    setState(() => _skippedGoals = <String>{..._skippedGoals, goal.id});
  }

  /// Un-skips a goal the user previously passed on.
  Future<void> _unskipGoal(int index) async {
    if (index < 0 || index >= _goals.length) return;
    final goal = _goals[index];
    HapticGate.run(HapticFeedback.lightImpact);
    await DailyGoalStore.clearSkipped(PrefsCache.instance, goal.id);
    if (!mounted) return;
    setState(() => _skippedGoals = <String>{..._skippedGoals}..remove(goal.id));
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
              const SizedBox(height: 4),
              // ROUTINE-008: name the one piece of data that actually shapes
              // this list, rather than leaving the user to guess. Completed and
              // skipped goals are *not* used to choose future goals — only the
              // lifestyle selection is — and saying so prevents the implied
              // surveillance that a vaguer answer would suggest.
              _buildPersonalizationNote(accent),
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

  /// ROUTINE-008: what personalises these goals, stated plainly.
  ///
  /// Only the lifestyle goals chosen during onboarding feed [DailyGoalPlan].
  /// Goal ticks and skips are stored for the streak/history surfaces and are not
  /// read back into plan generation, so it is accurate — and reassuring — to
  /// say so rather than implying the app is quietly learning from behaviour it
  /// does not currently use.
  Widget _buildPersonalizationNote(Color accent) {
    final chosen = _lifestyleSelections;
    final source = chosen.isEmpty
        ? 'a weekday rotation (nothing is personalised yet)'
        : 'your onboarding focus areas (${chosen.join(', ')})';
    return Semantics(
      label: 'These goals come from $source',
      excludeSemantics: true,
      child: Text(
        'Chosen from $source. What you tick or skip here is not used to '
        'build future goals.',
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.28),
          fontSize: 10,
          height: 1.35,
        ),
      ),
    );
  }

  /// The raw lifestyle selections, normalised for display.
  Set<String> get _lifestyleSelections =>
      DailyGoalPlan.lifestyleSelections(PrefsCache.instance);

  /// Renders one goal row with its ROUTINE-005 status.
  ///
  /// Daily goals are **all-day** routines: they carry no time the user agreed
  /// to, so they are never reported overdue. Calling an unticked all-day goal
  /// "overdue" would invent a deadline nobody set (ROUTINE-006). The status
  /// shown is therefore one of planned / skipped / completed, plus the
  /// "still to do" wording for a goal whose moment has not been arranged.
  Widget _buildGoalRow(int index, DailyGoal goal, Color accent) {
    final done = index < _goalDone.length && _goalDone[index];
    final skipped = _skippedGoals.contains(goal.id);

    final RoutineStatus status = RoutineStatusResolver.resolve(
      routine: Routine(
        id: goal.id,
        title: goal.label,
        // All-day: no fixed time, so never overdue.
        schedule: const RoutineSchedule.allDay(),
      ),
      completed: done,
      skipped: skipped,
      now: DateTime.now(),
    );

    final statusLabel = switch (status) {
      RoutineStatus.completed => 'Done',
      RoutineStatus.skipped => 'Skipped today',
      RoutineStatus.overdue => 'Overdue',
      RoutineStatus.planned => 'To do',
    };

    return Semantics(
      label: '${goal.label}, $statusLabel',
      hint: switch (status) {
        RoutineStatus.completed => 'Double tap to undo',
        RoutineStatus.skipped => 'Double tap to mark as done',
        _ => 'Double tap to mark as done, or use the skip action',
      },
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
              if (!done)
                TextButton(
                  onPressed: skipped
                      ? () => _unskipGoal(index)
                      : () => _skipGoal(index),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    skipped ? 'Unskip' : 'Skip',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.34),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (done)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    statusLabel,
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.55),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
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

  /// The exit action for the ceremony.
  ///
  /// Two distinct intents that were previously collapsed into one inert
  /// "Skip for now" that popped the route and persisted nothing:
  ///
  /// * **Later today** closes the screen for now. Goals stay exactly as they
  ///   are — nothing completed is lost, nothing is marked skipped (ROUTINE-001).
  /// * **Don't show this again** records a dismissal, so the ceremony stops
  ///   being offered (ROUTINE-013). Dismissal is reversible from the routine
  ///   settings surface, so it is not a one-way door.
  Widget _buildDismissButton(Color accent) {
    if (_dismissedForToday) {
      return Center(
        child: Text(
          'Morning ceremony dismissed · your goals are still saved',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.30),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        children: [
          TextButton(
            onPressed: () {
              HapticGate.run(HapticFeedback.lightImpact);
              Navigator.pop(context);
            },
            child: Text(
              'Later today',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: _dismissPermanently,
            child: Text(
              "Don't show again",
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.25),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ROUTINE-013: stops the ceremony being offered again.
  ///
  /// Only the *suggestion* is dismissed — today's goal state is untouched, so
  /// a dismissed ceremony still has readable history (ROUTINE-015).
  Future<void> _dismissPermanently() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await RoutineStore.dismiss(_routineId);
    if (!mounted) return;
    setState(() => _dismissedForToday = true);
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
