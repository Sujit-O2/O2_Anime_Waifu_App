import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/utilities/onboarding_copy.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Lifecycle of a single onboarding step, reported through
/// [OnboardingFlow.onStepEvent] so first-run drop-off is measurable (P12 /
/// QA-002). `abandon` is emitted from `dispose` when the flow never completed,
/// which is the signal that used to be invisible.
enum OnboardingStepPhase { enter, exit, abandon }

/// One step transition of the onboarding chain.
@immutable
class OnboardingStepEvent {
  const OnboardingStepEvent({
    required this.stepId,
    required this.phase,
    this.reason,
  });

  /// Stable identifier, e.g. `tour_2`, `goals`, `tone`, `permissions`.
  final String stepId;

  final OnboardingStepPhase phase;

  /// Free-form qualifier: `advance`, `back`, `skip`, `completed`, `resume`.
  final String? reason;

  @override
  String toString() =>
      'OnboardingStepEvent($stepId, ${phase.name}'
      '${reason == null ? '' : ', $reason'})';
}

typedef OnboardingStepEventCallback = void Function(OnboardingStepEvent event);

/// P11 — active companion accent, falling back to the pre-onboarding accent
/// when the persona registry cannot be read.
Color onboardingAccentOr(Color fallback) => _personaAccent() ?? fallback;

/// Lifecycle goals offered on the personalization step. The bare id is what
/// gets persisted to [PrefsKeys.lifestyleGoals]; copy lives under `goal.$id`.
const List<String> kOnboardingLifestyleGoals = <String>[
  'wellness',
  'fitness',
  'focus',
  'sleep',
  'social',
  'selfcare',
  'mindfulness',
  'budgeting',
];

/// Response tones offered on the personalization step. Persisted verbatim to
/// [PrefsKeys.tonePreference]; copy lives under `tone.$id` / `tone.${id}Desc`.
const List<String> kOnboardingTones = <String>[
  'warm',
  'playful',
  'calm',
  'direct',
];

/// Interests offered inside the goals step (P30). The bare label is what gets
/// persisted (as a JSON-encoded list) to [PrefsKeys.userInterests];
/// [DailyGoalPlan] maps each label to 1–2 goal templates, so the label is both
/// the storage value and the chip copy. Selection is optional — an empty
/// selection is a valid answer.
const List<(String, IconData)> kOnboardingInterests = <(String, IconData)>[
  ('Anime & Manga', Icons.auto_awesome_outlined),
  ('Music', Icons.music_note_outlined),
  ('Gaming', Icons.sports_esports_outlined),
  ('Reading', Icons.menu_book_outlined),
  ('Fitness', Icons.fitness_center_outlined),
  ('Cooking', Icons.restaurant_outlined),
  ('Tech', Icons.computer_outlined),
  ('Art', Icons.palette_outlined),
  ('Travel', Icons.flight_takeoff_outlined),
  ('Learning', Icons.school_outlined),
];

/// First-run chain: value tour → lifestyle goals → response tone → permission
/// rationale. Everything after the tour is optional and skippable, so the flow
/// can never strand the user behind a mandatory-feeling screen (P1/P12).
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.onComplete,
    this.onSkip,
    this.onStepEvent,
  });

  final VoidCallback onComplete;

  /// Called before [onComplete] when the user skipped rather than finished.
  /// The gate uses it to persist "skipped" instead of "completed".
  final VoidCallback? onSkip;

  /// Optional analytics hook. Wired by the app shell when an analytics service
  /// exists; `null` (today) costs nothing and reports nothing.
  final OnboardingStepEventCallback? onStepEvent;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow>
    with SingleTickerProviderStateMixin {
  static const String _tag = 'Onboarding';
  static const Color _background = Color(0xFF0A0A12);
  static Color get _fallbackAccent => WaifuProfiles.current.accentColor;

  _FlowPhase _phase = _FlowPhase.tour;
  int _page = 0;
  bool _completed = false;
  bool _resumeNotice = false;

  final Set<String> _goals = <String>{};
  String? _tone;

  /// Interests picked inside the goals step (P30). Empty is a valid,
  /// persisted answer — not a failure.
  final Set<String> _interests = <String>{};

  bool _micWanted = false;
  bool _micGranted = false;
  bool _notifWanted = false;
  bool _notifGranted = false;
  bool _permissionStatusLoaded = false;

  String _activeStepId = 'tour_0';

  final PageController _controller = PageController();
  late final AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _restoreProgress();
    unawaited(_loadPermissionStatus());
  }

  @override
  void dispose() {
    if (!_completed) {
      _emit(enter: false, stepId: _activeStepId, abandon: true);
    }
    _controller.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Resume (T1) ────────────────────────────────────────────────────────────

  /// Restores the last tour page so a killed first run does not restart from
  /// page 0 (P1). Nothing else is resumable: the goal/tone chips persist as
  /// they are tapped and the rationale screen is gated by its own flag.
  void _restoreProgress() {
    final int stored = _readInt(PrefsKeys.onboardingTourPage);
    if (stored <= 0 || stored >= _tourPages.length) {
      _page = 0;
      _activeStepId = _tourPages[0].stepId;
      _emit(enter: true, stepId: _activeStepId, reason: 'start');
      return;
    }
    _page = stored;
    _resumeNotice = true;
    _activeStepId = _tourPages[stored].stepId;
    // PageController is already built, so jump without an animated settle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_controller.hasClients) return;
      _controller.jumpToPage(stored);
    });
    _emit(enter: true, stepId: _activeStepId, reason: 'resume');
  }

  void _persistTourPage(int page) {
    unawaited(_writeInt(PrefsKeys.onboardingTourPage, page));
  }

  /// Resume keys are meaningless once onboarding is done — a later re-entry
  /// must start clean.
  Future<void> _clearResumeKeys() async {
    await _removePref(PrefsKeys.onboardingTourPage);
    await _removePref(PrefsKeys.onboardingProfileStep);
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _advanceTour() {
    HapticGate.run(HapticFeedback.selectionClick);
    if (_page < _tourPages.length - 1) {
      final int next = _page + 1;
      _emit(enter: false, stepId: _tourPages[_page].stepId, reason: 'advance');
      setState(() {
        _page = next;
        _resumeNotice = false;
        _activeStepId = _tourPages[next].stepId;
      });
      _persistTourPage(next);
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      _animCtrl
        ..reset()
        ..forward();
      _emit(enter: true, stepId: _tourPages[next].stepId);
      return;
    }
    _enterPhase(_FlowPhase.goals);
  }

  void _backTour() {
    if (_page == 0) return;
    HapticGate.run(HapticFeedback.selectionClick);
    final int prev = _page - 1;
    _emit(enter: false, stepId: _tourPages[_page].stepId, reason: 'back');
    setState(() {
      _page = prev;
      _activeStepId = _tourPages[prev].stepId;
    });
    _persistTourPage(prev);
    _controller.previousPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
    _animCtrl
      ..reset()
      ..forward();
    _emit(enter: true, stepId: _tourPages[prev].stepId);
  }

  void _enterPhase(_FlowPhase next) {
    _emit(enter: false, stepId: _activeStepId, reason: next.name);
    setState(() {
      _phase = next;
      _activeStepId = next.stepId;
    });
    _animCtrl
      ..reset()
      ..forward();
    if (next == _FlowPhase.tour) {
      // The switcher rebuilds the PageView on phase changes, so restore the
      // page the user actually left from.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_controller.hasClients) return;
        _controller.jumpToPage(_page);
      });
    }
    _emit(enter: true, stepId: next.stepId);
  }

  void _goBack() {
    switch (_phase) {
      case _FlowPhase.tour:
        _backTour();
        break;
      case _FlowPhase.goals:
        _enterPhase(_FlowPhase.tour);
        break;
      case _FlowPhase.tone:
        _enterPhase(_FlowPhase.goals);
        break;
      case _FlowPhase.permissions:
        _enterPhase(_FlowPhase.tone);
        break;
    }
  }

  void _skipTour() {
    HapticGate.run(HapticFeedback.lightImpact);
    _emit(enter: false, stepId: _activeStepId, reason: 'skip');
    widget.onSkip?.call();
    _finish();
  }

  Future<void> _finishFromGoals() async {
    await _persistGoals();
    await _persistInterests();
    _enterPhase(_FlowPhase.tone);
  }

  Future<void> _finishFromTone() async {
    await _persistTone();
    // T6: the rationale is a one-time explainer. Once it has been shown the
    // chain goes straight to the end instead of nagging again.
    if (_rationaleAlreadyDone) {
      _finish();
      return;
    }
    _enterPhase(_FlowPhase.permissions);
  }

  bool get _rationaleAlreadyDone =>
      _readBool(PrefsKeys.permissionsRationaleDone);

  /// Permission requests only fire for the permissions the user explicitly
  /// turned on in this screen (T6). Everything else is left untouched.
  Future<void> _finishFromPermissions() async {
    if (_micWanted && !_micGranted) {
      await _requestPermission(Permission.microphone);
    }
    if (_notifWanted && !_notifGranted) {
      await _requestPermission(Permission.notification);
    }
    await _writeBool(PrefsKeys.permissionsRationaleDone, true);
    _finish();
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    HapticGate.run(HapticFeedback.mediumImpact);
    _emit(enter: false, stepId: _activeStepId, reason: 'completed');
    unawaited(_clearResumeKeys());
    widget.onComplete();
  }

  // ── Personalization persistence (T5) ───────────────────────────────────────

  void _toggleGoal(String id) {
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() {
      if (!_goals.remove(id)) _goals.add(id);
    });
    unawaited(_persistGoals());
  }

  Future<void> _persistGoals() async {
    // An empty selection is a valid answer, not a failure: it is persisted as
    // an empty JSON array and the copy tells the user they can pick goals later.
    final List<String> sorted = kOnboardingLifestyleGoals
        .where(_goals.contains)
        .toList(growable: false);
    await _writeString(PrefsKeys.lifestyleGoals, jsonEncode(sorted));
  }

  void _toggleInterest(String label) {
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() {
      if (!_interests.remove(label)) _interests.add(label);
    });
    unawaited(_persistInterests());
  }

  /// The interests step is optional: an empty selection persisting an empty
  /// JSON list is the honest "answered, none" rather than leaving the key
  /// absent, so [DailyGoalPlan] can tell the two apart later if it needs to.
  Future<void> _persistInterests() async {
    final List<String> sorted = kOnboardingInterests
        .map((entry) => entry.$1)
        .where(_interests.contains)
        .toList(growable: false);
    await _writeString(PrefsKeys.userInterests, jsonEncode(sorted));
  }

  void _selectTone(String id) {
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() => _tone = _tone == id ? null : id);
    unawaited(_persistTone());
  }

  Future<void> _persistTone() async {
    final String? tone = _tone;
    if (tone == null || tone.isEmpty) return;
    await _writeString(PrefsKeys.tonePreference, tone);
  }

  // ── Permissions (T6) ───────────────────────────────────────────────────────

  Future<void> _loadPermissionStatus() async {
    final bool mic = await _permissionStatus(Permission.microphone);
    final bool notif = await _permissionStatus(Permission.notification);
    if (!mounted) return;
    setState(() {
      _micGranted = mic;
      _notifGranted = notif;
      _permissionStatusLoaded = true;
    });
  }

  Future<bool> _permissionStatus(Permission permission) async {
    try {
      final PermissionStatus status = await permission.status;
      return status.isGranted || status.isLimited;
    } catch (e, st) {
      AppLogger.debug(_tag, 'Permission status unavailable: $e', e, st);
      return false;
    }
  }

  Future<void> _requestPermission(Permission permission) async {
    try {
      final PermissionStatus status = await PermissionRequestQueue.run(
        () => permission.request(),
      );
      if (!mounted) return;
      setState(() {
        if (permission == Permission.microphone) {
          _micGranted = status.isGranted;
        } else {
          _notifGranted = status.isGranted;
        }
      });
    } catch (e, st) {
      AppLogger.warn(_tag, 'Permission request failed: $e', e, st);
    }
  }

  // ── Prefs helpers ──────────────────────────────────────────────────────────

  int _readInt(String key) {
    try {
      return PrefsCache.instance.getInt(key) ?? 0;
    } catch (e, st) {
      AppLogger.debug(_tag, 'Could not read $key: $e', e, st);
      return 0;
    }
  }

  bool _readBool(String key) {
    try {
      return PrefsCache.instance.getBool(key) ?? false;
    } catch (e, st) {
      AppLogger.debug(_tag, 'Could not read $key: $e', e, st);
      return false;
    }
  }

  Future<void> _writeInt(String key, int value) async {
    try {
      await PrefsCache.instance.setInt(key, value);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not persist $key: $e', e, st);
    }
  }

  Future<void> _writeBool(String key, bool value) async {
    try {
      await PrefsCache.instance.setBool(key, value);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not persist $key: $e', e, st);
    }
  }

  Future<void> _writeString(String key, String value) async {
    try {
      await PrefsCache.instance.setString(key, value);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not persist $key: $e', e, st);
    }
  }

  Future<void> _removePref(String key) async {
    try {
      await PrefsCache.instance.remove(key);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not clear $key: $e', e, st);
    }
  }

  // ── Analytics (T5) ─────────────────────────────────────────────────────────

  void _emit({
    required bool enter,
    required String stepId,
    String? reason,
    bool abandon = false,
  }) {
    final OnboardingStepEventCallback? sink = widget.onStepEvent;
    if (sink == null) return;
    try {
      sink(
        OnboardingStepEvent(
          stepId: stepId,
          phase: abandon
              ? OnboardingStepPhase.abandon
              : (enter ? OnboardingStepPhase.enter : OnboardingStepPhase.exit),
          reason: reason,
        ),
      );
    } catch (e, st) {
      AppLogger.warn(_tag, 'onStepEvent threw: $e', e, st);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final OnboardingStrings copy = OnboardingCopy.of(context);
    final Color? personaAccent = _personaAccent();
    final Color accent = personaAccent ?? _fallbackAccent;

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: <Widget>[
          _buildGlow(accent),
          SafeArea(
            child: Column(
              children: <Widget>[
                _buildTopBar(copy),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    // Keyed by phase, not by step: recreating the PageView on
                    // every page change would reset its controller to page 0.
                    child: KeyedSubtree(
                      key: ValueKey<String>(_phase.stepId),
                      child: _buildStep(copy, accent, personaAccent),
                    ),
                  ),
                ),
                _buildFooter(copy, accent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(
    OnboardingStrings copy,
    Color accent,
    Color? personaAccent,
  ) {
    switch (_phase) {
      case _FlowPhase.tour:
        return _buildTour(copy, personaAccent);
      case _FlowPhase.goals:
        return _buildGoals(copy, accent);
      case _FlowPhase.tone:
        return _buildTone(copy, accent);
      case _FlowPhase.permissions:
        return _buildPermissions(copy, accent);
    }
  }

  Widget _buildGlow(Color accent) {
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.5, -0.8),
              radius: 1.1,
              colors: <Color>[accent.withValues(alpha: 0.16), _background],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(OnboardingStrings copy) {
    final bool isTour = _phase == _FlowPhase.tour;
    final bool canGoBack = isTour ? _page > 0 : true;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: <Widget>[
          if (canGoBack)
            Semantics(
              button: true,
              label: copy.t('common.back'),
              child: InkWell(
                onTap: _goBack,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.arrow_back_rounded,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        copy.t('common.back'),
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 4),
          const Spacer(),
          if (isTour && _page < _tourPages.length - 1)
            Semantics(
              button: true,
              label: copy.t('tour.skip'),
              child: TextButton(
                onPressed: _skipTour,
                child: Text(
                  copy.t('tour.skip'),
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTour(OnboardingStrings copy, Color? personaAccent) {
    final _TourPage page = _tourPages[_page];
    final Color color = _tourColor(page, personaAccent);

    return Column(
      children: <Widget>[
        if (_resumeNotice)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    copy.t('tour.resumed'),
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _tourPages.length,
            itemBuilder: (BuildContext context, int index) => _buildTourPage(
              copy,
              _tourPages[index],
              _tourColor(_tourPages[index], personaAccent),
              index == _page,
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(_tourPages.length, (int i) {
            return Semantics(
              label: copy.t('tour.page', <String, String>{
                'current': '${i + 1}',
                'total': '${_tourPages.length}',
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                width: i == _page ? 28 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: i == _page
                      ? color
                      : Colors.white.withValues(alpha: 0.15),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTourPage(
    OnboardingStrings copy,
    _TourPage page,
    Color color,
    bool active,
  ) {
    final List<String> features = copy.tAll(page.featureKeys);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (active)
            Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey<String>('icon_${page.stepId}'),
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                builder: (_, double val, Widget? child) => Transform.scale(
                  scale: 0.5 + val * 0.5,
                  child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
                ),
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: <Color>[color, color.withValues(alpha: 0.5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 36,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(page.icon, color: Colors.white, size: 48),
                ),
              ),
            )
          else
            const SizedBox(height: 104),
          const SizedBox(height: 32),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('title_${page.stepId}'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOut,
            builder: (_, double val, Widget? child) => Opacity(
              opacity: val.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - val)),
                child: child,
              ),
            ),
            child: Text(
              copy.t(page.titleKey),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('sub_${page.stepId}'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            builder: (_, double val, Widget? child) =>
                Opacity(opacity: val.clamp(0.0, 1.0), child: child),
            child: Text(
              copy.t(page.subKey),
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 15.5,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 26),
          ...features.asMap().entries.map((MapEntry<int, String> entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 3,
                    height: 32,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildGoals(OnboardingStrings copy, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: <Widget>[
        _stepHeading(copy, 'goals.title', 'goals.sub'),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kOnboardingLifestyleGoals
              .map((String id) {
                final bool selected = _goals.contains(id);
                return Semantics(
                  selected: selected,
                  button: true,
                  child: FilterChip(
                    label: Text(copy.t('goal.$id')),
                    selected: selected,
                    showCheckmark: true,
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                    selectedColor: accent.withValues(alpha: 0.22),
                    side: BorderSide(
                      color: selected
                          ? accent
                          : Colors.white.withValues(alpha: 0.15),
                    ),
                    labelStyle: GoogleFonts.outfit(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (_) => _toggleGoal(id),
                  ),
                );
              })
              .toList(growable: false),
        ),
        const SizedBox(height: 18),
        Text(
          _goals.isEmpty ? copy.t('goals.none') : copy.t('goals.hint'),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: 28),
        _buildInterests(accent),
      ],
    );
  }

  /// The optional interests section (P30).
  ///
  /// Lives on the goals step instead of getting its own Continue so the step
  /// chain keeps a fixed Continue count for resumability, and every new
  /// section arrives as part of an existing step. Uses literal copy on
  /// purpose: this section is new to onboarding_flow.dart and the shared
  /// `OnboardingCopy` catalog (owned elsewhere) has no keys for it yet — an
  /// English literal renders correctly, whereas a missing catalog key would
  /// render as the raw key itself.
  Widget _buildInterests(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'What do you love?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a few interests — they gently shape your daily '
          'suggestions. Totally optional.',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kOnboardingInterests
              .map((entry) {
                final String label = entry.$1;
                final bool selected = _interests.contains(label);
                return Semantics(
                  selected: selected,
                  button: true,
                  child: FilterChip(
                    avatar: Icon(
                      entry.$2,
                      size: 16,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                    label: Text(label),
                    selected: selected,
                    showCheckmark: true,
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                    selectedColor: accent.withValues(alpha: 0.22),
                    side: BorderSide(
                      color: selected
                          ? accent
                          : Colors.white.withValues(alpha: 0.15),
                    ),
                    labelStyle: GoogleFonts.outfit(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (_) => _toggleInterest(label),
                  ),
                );
              })
              .toList(growable: false),
        ),
        const SizedBox(height: 14),
        Text(
          _interests.isEmpty
              ? 'Nothing selected — your daily suggestions stay general.'
              : 'Nice — these will shape a couple of your daily goals.',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildTone(OnboardingStrings copy, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: <Widget>[
        _stepHeading(copy, 'tone.title', 'tone.sub'),
        const SizedBox(height: 24),
        ...kOnboardingTones.map((String id) {
          final bool selected = _tone == id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              selected: selected,
              button: true,
              child: InkWell(
                onTap: () => _selectTone(id),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: 0.16)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? accent
                          : Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              copy.t('tone.$id'),
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              copy.t('tone.${id}Desc'),
                              style: GoogleFonts.outfit(
                                color: Colors.white70,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: selected
                            ? accent
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        Text(
          copy.t('tone.hint'),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPermissions(OnboardingStrings copy, Color accent) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: <Widget>[
        _stepHeading(copy, 'perms.title', 'perms.sub'),
        const SizedBox(height: 24),
        _permissionRow(
          copy,
          accent,
          icon: Icons.mic_rounded,
          title: copy.t('perms.micTitle'),
          body: copy.t('perms.micBody'),
          granted: _micGranted,
          wanted: _micWanted,
          onChanged: (bool v) => setState(() => _micWanted = v),
        ),
        const SizedBox(height: 14),
        _permissionRow(
          copy,
          accent,
          icon: Icons.notifications_active_rounded,
          title: copy.t('perms.notifTitle'),
          body: copy.t('perms.notifBody'),
          granted: _notifGranted,
          wanted: _notifWanted,
          onChanged: (bool v) => setState(() => _notifWanted = v),
        ),
        const SizedBox(height: 22),
        Text(
          copy.t('perms.footer'),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _permissionRow(
    OnboardingStrings copy,
    Color accent, {
    required IconData icon,
    required String title,
    required String body,
    required bool granted,
    required bool wanted,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        title,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_permissionStatusLoaded && granted) ...<Widget>[
                      const SizedBox(width: 8),
                      Text(
                        copy.t('perms.granted'),
                        style: GoogleFonts.outfit(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: granted ? true : wanted,
            activeThumbColor: accent,
            onChanged: granted ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget _stepHeading(OnboardingStrings copy, String titleKey, String subKey) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          copy.t(titleKey),
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          copy.t(subKey),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(OnboardingStrings copy, Color accent) {
    final String label;
    final VoidCallback onPressed;
    switch (_phase) {
      case _FlowPhase.tour:
        final bool isLast = _page == _tourPages.length - 1;
        label = isLast
            ? copy.t('tour.cta.meet', <String, String>{
                'name': WaifuProfiles.current.name,
              })
            : copy.t('tour.next');
        onPressed = _advanceTour;
        break;
      case _FlowPhase.goals:
        label = copy.t('common.continue');
        onPressed = () => unawaited(_finishFromGoals());
        break;
      case _FlowPhase.tone:
        label = copy.t('common.continue');
        onPressed = () => unawaited(_finishFromTone());
        break;
      case _FlowPhase.permissions:
        label = _micWanted || _notifWanted
            ? copy.t('perms.finish')
            : copy.t('perms.notNow');
        onPressed = () => unawaited(_finishFromPermissions());
        break;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SizedBox(
        width: double.infinity,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: <Color>[accent, accent.withValues(alpha: 0.7)],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: accent.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: const ValueKey<String>('onboarding_cta'),
              onTap: onPressed,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    label,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _FlowPhase {
  tour('tour'),
  goals('goals'),
  tone('tone'),
  permissions('permissions');

  const _FlowPhase(this.stepId);

  /// Stable step id reported through [OnboardingFlow.onStepEvent].
  final String stepId;
}

class _TourPage {
  const _TourPage({
    required this.stepId,
    required this.titleKey,
    required this.subKey,
    required this.featureKeys,
    required this.icon,
    required this.hueShift,
    required this.fallbackColor,
  });

  final String stepId;
  final String titleKey;
  final String subKey;
  final List<String> featureKeys;
  final IconData icon;

  /// Degrees rotated off the active persona accent, so the pages stay varied
  /// while still being derived from the companion's own colour (P11).
  final double hueShift;

  /// Colour used when the persona registry cannot be read at all.
  final Color fallbackColor;
}

final List<_TourPage> _tourPages = <_TourPage>[
  _TourPage(
    stepId: 'tour_0',
    titleKey: 'tour.p0.title',
    subKey: 'tour.p0.sub',
    featureKeys: <String>['tour.p0.f0', 'tour.p0.f1', 'tour.p0.f2'],
    icon: Icons.auto_awesome_rounded,
    hueShift: 0,
    fallbackColor: WaifuProfiles.current.accentColor,
  ),
  _TourPage(
    stepId: 'tour_1',
    titleKey: 'tour.p1.title',
    subKey: 'tour.p1.sub',
    featureKeys: <String>['tour.p1.f0', 'tour.p1.f1', 'tour.p1.f2'],
    icon: Icons.people_alt_rounded,
    hueShift: 62,
    fallbackColor: Color(0xFF9C27B0),
  ),
  _TourPage(
    stepId: 'tour_2',
    titleKey: 'tour.p2.title',
    subKey: 'tour.p2.sub',
    featureKeys: <String>['tour.p2.f0', 'tour.p2.f1', 'tour.p2.f2'],
    icon: Icons.hearing_rounded,
    hueShift: 118,
    fallbackColor: Color(0xFF00BCD4),
  ),
  _TourPage(
    stepId: 'tour_3',
    titleKey: 'tour.p3.title',
    subKey: 'tour.p3.sub',
    featureKeys: <String>['tour.p3.f0', 'tour.p3.f1', 'tour.p3.f2'],
    icon: Icons.favorite_rounded,
    hueShift: 336,
    fallbackColor: Color(0xFFE91E63),
  ),
  _TourPage(
    stepId: 'tour_4',
    titleKey: 'tour.p4.title',
    subKey: 'tour.p4.sub',
    featureKeys: <String>['tour.p4.f0', 'tour.p4.f1', 'tour.p4.f2'],
    icon: Icons.bolt_rounded,
    hueShift: 140,
    fallbackColor: Color(0xFF4CAF50),
  ),
  _TourPage(
    stepId: 'tour_5',
    titleKey: 'tour.p5.title',
    subKey: 'tour.p5.sub',
    featureKeys: <String>['tour.p5.f0', 'tour.p5.f1', 'tour.p5.f2'],
    icon: Icons.shield_rounded,
    hueShift: 200,
    fallbackColor: Color(0xFF2196F3),
  ),
];

Color? _personaAccent() {
  try {
    return WaifuProfiles.current.accentColor;
  } catch (e, st) {
    AppLogger.debug('Onboarding', 'Persona accent unavailable: $e', e, st);
    return null;
  }
}

Color _tourColor(_TourPage page, Color? accent) {
  if (accent == null) return page.fallbackColor;
  final HSLColor hsl = HSLColor.fromColor(accent);
  return hsl.withHue((hsl.hue + page.hueShift) % 360).toColor();
}
