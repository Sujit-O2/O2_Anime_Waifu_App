import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';

class StudyTimerPage extends StatefulWidget {
  const StudyTimerPage({super.key});
  @override
  State<StudyTimerPage> createState() => _StudyTimerPageState();
}

class _StudyTimerPageState extends State<StudyTimerPage>
    with TickerProviderStateMixin {
  static const int _studyMins = 25;
  static const int _breakMins = 5;

  /// Offline mirror of the Firestore stats document, so the counters are never
  /// blank while offline and are correct again once the network returns.
  static const _prefSessions = 'study_timer_sessions_completed_v1';
  static const _prefTotalMins = 'study_timer_total_study_mins_v1';

  /// Below this height the fixed vertical rhythm starts to overflow.
  static const double _shortViewportBreakpoint = 640;

  int _secondsLeft = _studyMins * 60;
  bool _isRunning = false;
  bool _isBreak = false;
  int _sessionsCompleted = 0;
  int _totalStudyMins = 0;
  Timer? _timer;
  late AnimationController _ringCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _floatCtrl;

  /// A single [Random] instance instead of allocating one per phase change.
  final Random _random = Random();

  static const List<String> _quotes = [
    'Darling, focus! I\'m watching over you~ 💕',
    'You\'re doing great! Keep going, my love~ 🌸',
    'Take a break and I\'ll be right here~ ☕',
    'Study hard! I believe in you, Darling~ ✨',
    'Almost there! Don\'t give up now~ 💪',
  ];
  int _quoteIdx = 0;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _studyMins * 60),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    unawaited(_loadStats());
  }

  @override
  void dispose() {
    _cancelTicker();
    _ringCtrl.dispose();
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  void _cancelTicker() {
    _timer?.cancel();
    _timer = null;
  }

  /// Firestore hands numbers back as `int`/`double`/`long` depending on how the
  /// document was written, so normalise instead of blind-casting `dynamic`.
  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }

  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? PrefsCache.anonymousDeviceId;

  /// Offline-first: paint the locally cached counters straight away, then
  /// refresh from Firestore. A failed refresh keeps the cached values visible.
  Future<void> _loadStats() async {
    _applyCachedStats();
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('studySessions')
          .doc('stats')
          .get();
      if (!snap.exists) return;
      final Object? rawSessions = snap['sessionsCompleted'];
      final Object? rawTotalMins = snap['totalStudyMins'];
      final int sessions = _asInt(rawSessions);
      final int totalMins = _asInt(rawTotalMins);
      _cacheStats(sessions, totalMins);
      if (!mounted) return;
      setState(() {
        _sessionsCompleted = sessions;
        _totalStudyMins = totalMins;
      });
    } catch (e, st) {
      AppLogger.warn('StudyTimer', 'stats load failed: $e', e, st);
    }
  }

  /// Mirrors the stats into prefs. Runs before the first frame during
  /// [initState], so it deliberately assigns state without [setState].
  void _applyCachedStats() {
    try {
      final prefs = PrefsCache.instance;
      final int sessions = prefs.getInt(_prefSessions) ?? 0;
      final int totalMins = prefs.getInt(_prefTotalMins) ?? 0;
      if (sessions == 0 && totalMins == 0) return;
      _sessionsCompleted = sessions;
      _totalStudyMins = totalMins;
    } catch (e, st) {
      AppLogger.debug('StudyTimer', 'stats cache unavailable: $e', e, st);
    }
  }

  void _cacheStats(int sessions, int totalMins) {
    try {
      final prefs = PrefsCache.instance;
      unawaited(prefs.setInt(_prefSessions, sessions));
      unawaited(prefs.setInt(_prefTotalMins, totalMins));
    } catch (e, st) {
      AppLogger.debug('StudyTimer', 'stats cache write failed: $e', e, st);
    }
  }

  Future<void> _saveStats() async {
    // Local mirror first: the counters survive an offline save attempt.
    _cacheStats(_sessionsCompleted, _totalStudyMins);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('studySessions')
          .doc('stats')
          .set({
            'sessionsCompleted': _sessionsCompleted,
            'totalStudyMins': _totalStudyMins,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e, st) {
      AppLogger.warn('StudyTimer', 'stats save failed: $e', e, st);
    }
  }

  void _toggle() {
    if (_isRunning) {
      _cancelTicker();
      _ringCtrl.stop();
      setState(() {
        _isRunning = false;
      });
    } else {
      setState(() {
        _isRunning = true;
        _quoteIdx = _random.nextInt(_quotes.length);
      });
      _ringCtrl.forward(from: _ringCtrl.value);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_secondsLeft <= 0) {
          _onPhaseEnd();
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  void _onPhaseEnd() {
    _cancelTicker();
    setState(() {
      _isRunning = false;
    });
    if (!_isBreak) {
      _sessionsCompleted++;
      _totalStudyMins += _studyMins;
      unawaited(_saveStats());
      setState(() {
        _isBreak = true;
        _secondsLeft = _breakMins * 60;
      });
      _ringCtrl.duration = const Duration(seconds: _breakMins * 60);
      _ringCtrl.reset();
    } else {
      setState(() {
        _isBreak = false;
        _secondsLeft = _studyMins * 60;
      });
      _ringCtrl.duration = const Duration(seconds: _studyMins * 60);
      _ringCtrl.reset();
    }
    _quoteIdx = _random.nextInt(_quotes.length);
  }

  void _reset() {
    _cancelTicker();
    _ringCtrl.reset();
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _secondsLeft = _studyMins * 60;
    });
  }

  String get _timeStr {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.sizeOf(context);
    final total = (_isBreak ? _breakMins : _studyMins) * 60;
    final progress = 1.0 - _secondsLeft / total;
    // Both phases take their colour from the active theme (accent for focus,
    // secondary accent for rest) so dark/light switching stays correct and the
    // page keeps no literal Material palette colours.
    final Color accent = _isBreak ? tokens.tertiary : tokens.glowColor;

    // The ring scales with the viewport instead of a fixed 220dp, so tablets
    // and short/folded screens keep the controls on-screen.
    final double ringSize = (media.shortestSide * 0.62)
        .clamp(170.0, 300.0)
        .toDouble();
    final double innerSize = ringSize * (170 / 220);
    final double timeFontSize = (ringSize * (52 / 220))
        .clamp(34.0, 52.0)
        .toDouble();
    final double quoteInset = (media.width * 0.1).clamp(16.0, 64.0).toDouble();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool compact =
                constraints.maxHeight < _shortViewportBreakpoint;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // 48dp tap target around the 36dp visual chip.
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: Semantics(
                                  button: true,
                                  excludeSemantics: true,
                                  label: 'Back',
                                  onTap: () {
                                    _cancelTicker();
                                    Navigator.pop(context);
                                  },
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      _cancelTicker();
                                      Navigator.pop(context);
                                    },
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: tokens.panel,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: tokens.outline,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        color: tokens.textMuted,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      '📚 Study With Me',
                                      style: GoogleFonts.outfit(
                                        color: tokens.onSurface,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Focus & Build Momentum',
                                    style: GoogleFonts.outfit(
                                      color: tokens.textSoft,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Stats row
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _statChip(
                              'Sessions',
                              '$_sessionsCompleted',
                              scheme.primary,
                            ),
                            const SizedBox(width: 16),
                            _statChip(
                              'Focus Time',
                              '${_totalStudyMins}m',
                              scheme.secondary,
                            ),
                          ],
                        ),
                      ),
                      // Mode chip
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          _isBreak ? '☕ Break Time' : '📖 Study Time',
                          style: GoogleFonts.outfit(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!compact)
                        const Spacer()
                      else
                        const SizedBox(height: 12),
                      // Ring timer
                      AnimatedBuilder(
                        animation: _floatCtrl,
                        builder: (_, child) => Transform.translate(
                          offset: Offset(0, -8 * _floatCtrl.value),
                          child: child,
                        ),
                        child: SizedBox(
                          width: ringSize,
                          height: ringSize,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: ringSize,
                                height: ringSize,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 10,
                                  backgroundColor: tokens.outline,
                                  valueColor: AlwaysStoppedAnimation(accent),
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              AnimatedBuilder(
                                animation: _pulseCtrl,
                                builder: (_, _) => Container(
                                  width: innerSize,
                                  height: innerSize,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: accent.withValues(
                                      alpha: _isRunning
                                          ? 0.06 + 0.04 * _pulseCtrl.value
                                          : 0.04,
                                    ),
                                    boxShadow: _isRunning
                                        ? [
                                            BoxShadow(
                                              color: accent.withValues(
                                                alpha: 0.3 * _pulseCtrl.value,
                                              ),
                                              blurRadius: 40,
                                              spreadRadius: 5,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Announced as a single "25 minutes 30 seconds" node
                                  // instead of reading the digits piecemeal.
                                  Semantics(
                                    label: _isBreak
                                        ? 'Break time remaining'
                                        : 'Focus time remaining',
                                    value:
                                        '${_secondsLeft ~/ 60} minutes ${_secondsLeft % 60} seconds',
                                    excludeSemantics: true,
                                    child: Text(
                                      _timeStr,
                                      style: GoogleFonts.outfit(
                                        color: tokens.onSurface,
                                        fontSize: timeFontSize,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -2,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _isBreak ? 'rest' : 'focus',
                                    style: GoogleFonts.outfit(
                                      color: tokens.textSoft,
                                      fontSize: 13,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Quote
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: quoteInset),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          child: Text(
                            _quotes[_quoteIdx],
                            key: ValueKey(_quoteIdx),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              color: tokens.textSoft,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                      if (!compact)
                        const Spacer()
                      else
                        const SizedBox(height: 12),
                      // Controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _controlButton(
                            label: 'Reset timer',
                            onPressed: _reset,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: tokens.panel,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.refresh_rounded,
                                color: tokens.textMuted,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          _controlButton(
                            label: _isRunning ? 'Pause timer' : 'Start timer',
                            onPressed: _toggle,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: _isRunning
                                      ? [scheme.tertiary, scheme.error]
                                      : [scheme.primary, scheme.secondary],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (_isRunning
                                                ? scheme.tertiary
                                                : scheme.primary)
                                            .withValues(alpha: 0.5),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: scheme.onPrimary,
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                          _controlButton(
                            label: 'Skip phase',
                            onPressed: _onPhaseEnd,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: tokens.panel,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.skip_next_rounded,
                                color: tokens.textMuted,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Wraps a circular control so it is announced as a button with a spoken
  /// label (the icons alone carry no text) and keeps a 48dp+ tap target.
  Widget _controlButton({
    required String label,
    required VoidCallback onPressed,
    required Widget child,
  }) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: child,
      ),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    final tokens = context.appTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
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
            style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
