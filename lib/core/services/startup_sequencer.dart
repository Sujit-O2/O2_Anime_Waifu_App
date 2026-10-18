/// C42 — Startup Sequencer
///
/// Splits app initialization into three ordered phases to keep the splash
/// screen responsive and avoid blocking the first frame on heavy I/O:
///
///   Phase 1 — Critical  (must complete before the splash shows any UI)
///             Firebase, SharedPreferences, AppDB, critical providers
///
///   Phase 2 — Deferred  (starts after first frame; completes before home screen)
///             AI services, media players, persona engine
///
///   Phase 3 — Background (runs after the home screen is visible)
///             Sync jobs, analytics, cleanup tasks, cache eviction
///
/// ### Usage (in main.dart)
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   final seq = StartupSequencer(
///     onPhaseComplete: (phase, elapsed) =>
///       debugPrint('Phase $phase done in ${elapsed.inMilliseconds}ms'),
///   );
///   await seq.phase1Critical();
///   runApp(MyApp());
///   // Inside MyApp.initState or a splash screen:
///   await seq.phase2Deferred();
///   // After navigator push to home:
///   unawaited(seq.phase3Background());
/// }
/// ```
library;

import 'dart:async';

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// StartupPhase enum
// ─────────────────────────────────────────────────────────────────────────────

enum StartupPhase { critical, deferred, background }

// ─────────────────────────────────────────────────────────────────────────────
// PhaseTask
// ─────────────────────────────────────────────────────────────────────────────

/// A named async task belonging to a startup phase.
class PhaseTask {
  final String name;
  final Future<void> Function() task;

  const PhaseTask(this.name, this.task);
}

// ─────────────────────────────────────────────────────────────────────────────
// StartupSequencer
// ─────────────────────────────────────────────────────────────────────────────

/// Orchestrates phased app initialization.
///
/// Register tasks via [addCritical], [addDeferred], [addBackground] before
/// calling the respective `phase*` method.
class StartupSequencer {
  static const String _tag = 'StartupSequencer';

  /// Called after each phase completes.
  /// [phase] is the phase that just finished; [elapsed] is its wall time.
  final void Function(StartupPhase phase, Duration elapsed)? onPhaseComplete;

  final List<PhaseTask> _critical = [];
  final List<PhaseTask> _deferred = [];
  final List<PhaseTask> _background = [];

  StartupSequencer({this.onPhaseComplete});

  // ── Task registration ──────────────────────────────────────────────────

  /// Adds a task to Phase 1 (critical — before first frame).
  void addCritical(String name, Future<void> Function() task) =>
      _critical.add(PhaseTask(name, task));

  /// Adds a task to Phase 2 (deferred — before home screen).
  void addDeferred(String name, Future<void> Function() task) =>
      _deferred.add(PhaseTask(name, task));

  /// Adds a task to Phase 3 (background — after home screen visible).
  void addBackground(String name, Future<void> Function() task) =>
      _background.add(PhaseTask(name, task));

  // ── Execution ──────────────────────────────────────────────────────────

  /// Runs all critical tasks in parallel.
  ///
  /// Must complete before [runApp] is called.
  Future<void> phase1Critical() => _runPhase(StartupPhase.critical, _critical);

  /// Runs all deferred tasks in parallel.
  ///
  /// Call after the first frame has been rendered (e.g. from a splash-screen
  /// initState or a post-frame callback).
  Future<void> phase2Deferred() => _runPhase(StartupPhase.deferred, _deferred);

  /// Runs all background tasks in parallel.
  ///
  /// Fire-and-forget — callers may use `unawaited()`.
  Future<void> phase3Background() =>
      _runPhase(StartupPhase.background, _background);

  // ── Internal ───────────────────────────────────────────────────────────

  Future<void> _runPhase(StartupPhase phase, List<PhaseTask> tasks) async {
    if (tasks.isEmpty) {
      onPhaseComplete?.call(phase, Duration.zero);
      return;
    }

    final sw = Stopwatch()..start();
    AppLogger.info(_tag, 'Phase ${phase.name} starting (${tasks.length} tasks)');

    final futures = tasks.map((t) => _runTask(t)).toList(growable: false);
    await Future.wait(futures, eagerError: false);

    sw.stop();
    final elapsed = sw.elapsed;
    AppLogger.info(
      _tag,
      'Phase ${phase.name} done in ${elapsed.inMilliseconds}ms',
    );
    onPhaseComplete?.call(phase, elapsed);
  }

  Future<void> _runTask(PhaseTask t) async {
    try {
      AppLogger.debug(_tag, 'Starting task: ${t.name}');
      await t.task();
      AppLogger.debug(_tag, 'Task done: ${t.name}');
    } catch (e, st) {
      // Individual task failures must NEVER crash the whole phase.
      AppLogger.error(_tag, 'Task failed: ${t.name}', e, st);
    }
  }
}
