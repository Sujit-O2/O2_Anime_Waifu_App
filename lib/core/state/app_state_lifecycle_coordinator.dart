import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Boot lifecycle phases for APP-011.
enum BootPhase {
  uninitialized,
  bootstrapping,
  platformReady,
  stateHydrated,
  ready,
  active,
  backgrounded,
  terminated,
}

/// Record of boot phase transitions for auditability.
@immutable
class BootPhaseTransition {
  final BootPhase from;
  final BootPhase to;
  final DateTime timestamp;

  const BootPhaseTransition({
    required this.from,
    required this.to,
    required this.timestamp,
  });

  @override
  String toString() => 'BootPhaseTransition($from -> $to @ $timestamp)';
}

/// Managed timer entry supporting auto-pause during background (APP-002).
class ManagedTimer {
  final String id;
  final Duration duration;
  final void Function() callback;
  final bool periodic;
  final bool pauseOnBackground;

  Timer? _timer;
  Stopwatch? _countdown;
  Duration _remaining;
  bool _isPaused = false;
  bool _isCancelled = false;

  ManagedTimer({
    required this.id,
    required this.duration,
    required this.callback,
    this.periodic = false,
    this.pauseOnBackground = true,
  }) : _remaining = duration {
    _start();
  }

  bool get isActive => _timer?.isActive ?? false;
  bool get isPaused => _isPaused;
  bool get isCancelled => _isCancelled;
  Duration get remaining => _remaining;

  void _start() {
    if (_isCancelled) return;
    _timer?.cancel();
    _isPaused = false;
    _countdown = Stopwatch()..start();
    _timer = Timer(_remaining, _fire);
  }

  void _fire() {
    _timer = null;
    _countdown?.stop();
    _countdown = null;
    if (_isCancelled || _isPaused) return;

    // A periodic timer schedules the next interval only after the callback
    // finishes. That makes pause/resume predictable even if a callback takes
    // longer than a frame and avoids losing the remaining interval on pause.
    _remaining = duration;
    try {
      callback();
    } finally {
      if (periodic && !_isCancelled && !_isPaused) {
        _start();
      }
    }
  }

  void pause() {
    if (_isCancelled || _isPaused) return;
    final countdown = _countdown;
    if (countdown != null) {
      _remaining -= countdown.elapsed;
      if (_remaining.isNegative) _remaining = Duration.zero;
    }
    _timer?.cancel();
    _timer = null;
    _countdown?.stop();
    _countdown = null;
    _isPaused = true;
  }

  void resume() {
    if (_isCancelled || !_isPaused) return;
    _start();
  }

  void cancel() {
    _isCancelled = true;
    _timer?.cancel();
    _timer = null;
    _countdown?.stop();
    _countdown = null;
  }
}

/// Status of an asynchronous operation for APP-013.
enum AsyncStatus { idle, loading, success, failure, retrying }

/// Container for standardized async operation results (APP-013).
class AsyncOperationState<T> {
  final AsyncStatus status;
  final T? data;
  final Object? error;
  final int retryCount;

  const AsyncOperationState({
    required this.status,
    this.data,
    this.error,
    this.retryCount = 0,
  });

  bool get isSuccess => status == AsyncStatus.success;
  bool get isFailure => status == AsyncStatus.failure;
  bool get isLoading =>
      status == AsyncStatus.loading || status == AsyncStatus.retrying;
}

/// Cancellation token to guard async callbacks against stale executions (APP-015).
class LifecycleCancellationToken {
  bool _isCancelled = false;
  String? _reason;

  bool get isCancelled => _isCancelled;
  String? get reason => _reason;

  void cancel([String? reason]) {
    _isCancelled = true;
    _reason = reason;
  }

  void guard(void Function() callback) {
    if (!_isCancelled) {
      callback();
    }
  }

  Future<T?> guardFuture<T>(Future<T> Function() action) async {
    if (_isCancelled) return null;
    final result = await action();
    if (_isCancelled) return null;
    return result;
  }
}

/// Dependency tier ordering for APP-016.
enum DependencyTier {
  tier1PlatformCore(1),
  tier2StorageAuth(2),
  tier3StateHydration(3),
  tier4BackgroundSync(4);

  final int priority;
  const DependencyTier(this.priority);
}

/// Dependency task node for initialization pipeline (APP-016).
class DependencyNode {
  final String id;
  final DependencyTier tier;
  final Future<void> Function() initAction;

  const DependencyNode({
    required this.id,
    required this.tier,
    required this.initAction,
  });
}

/// Coordinates application state, lifecycle transitions, and memory resilience
/// addressing APP-001 through APP-020.
class AppStateLifecycleCoordinator with WidgetsBindingObserver {
  static final AppStateLifecycleCoordinator instance =
      AppStateLifecycleCoordinator._internal();

  AppStateLifecycleCoordinator._internal();
  factory AppStateLifecycleCoordinator() => instance;

  static const String _tag = 'AppStateLifecycleCoordinator';

  bool _observerRegistered = false;

  /// Connects the coordinator to Flutter's app lifecycle notifications.
  /// Safe to call more than once from startup or tests.
  void init() {
    if (_observerRegistered) return;
    WidgetsBinding.instance.addObserver(this);
    _observerRegistered = true;
  }

  /// Removes the lifecycle observer and releases app-lifetime resources.
  void dispose() {
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    for (final timer in _managedTimers.values) {
      timer.cancel();
    }
    _managedTimers.clear();
    for (final subscription in _managedSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _managedSubscriptions.clear();
  }

  // -------------------------------------------------------------
  // APP-001: Staleness Tracking on Lifecycle Resume
  // -------------------------------------------------------------
  DateTime? _lastActiveTime;
  DateTime? _lastBackgroundTime;
  Duration _stalenessThreshold = const Duration(minutes: 5);
  bool _isStateStale = false;
  bool _resumeHandledForBackground = false;
  final List<Future<void> Function()> _freshnessRefreshHandlers = [];

  DateTime? get lastActiveTime => _lastActiveTime;
  DateTime? get lastBackgroundTime => _lastBackgroundTime;
  Duration get stalenessThreshold => _stalenessThreshold;
  bool get isStateStale => _isStateStale;

  void setStalenessThreshold(Duration threshold) {
    _stalenessThreshold = threshold;
  }

  void addFreshnessRefreshHandler(Future<void> Function() handler) {
    _freshnessRefreshHandlers.add(handler);
  }

  void removeFreshnessRefreshHandler(Future<void> Function() handler) {
    _freshnessRefreshHandlers.remove(handler);
  }

  void markStateFresh() {
    _isStateStale = false;
    _lastActiveTime = DateTime.now();
  }

  Future<void> handleLifecycleTransition(AppLifecycleState state) async {
    final now = DateTime.now();
    switch (state) {
      case AppLifecycleState.resumed:
        final backgroundTime = _lastBackgroundTime;
        final isNewBackgroundReturn =
            backgroundTime != null && !_resumeHandledForBackground;
        // Consume the transition before awaiting refresh handlers. Flutter can
        // deliver repeated resumed notifications while a refresh is in flight.
        _resumeHandledForBackground = true;
        if (isNewBackgroundReturn) {
          final elapsed = now.difference(backgroundTime);
          if (elapsed >= _stalenessThreshold) {
            _isStateStale = true;
            AppLogger.info(
              _tag,
              'App resumed after ${elapsed.inSeconds}s (threshold: ${_stalenessThreshold.inSeconds}s). Marked stale.',
            );
            for (final handler in List.of(_freshnessRefreshHandlers)) {
              try {
                await handler();
              } catch (e, st) {
                AppLogger.error(
                  _tag,
                  'Error executing freshness refresh handler',
                  e,
                  st,
                );
              }
            }
          }
        }
        _lastActiveTime = now;
        resumeBackgroundTimers();
        break;

      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.inactive:
        _lastBackgroundTime = now;
        _resumeHandledForBackground = false;
        pauseBackgroundTimers();
        break;

      case AppLifecycleState.detached:
        await onAppExit();
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(handleLifecycleTransition(state));
  }

  // -------------------------------------------------------------
  // APP-002: Managed Timers with Background Cleanup
  // -------------------------------------------------------------
  final Map<String, ManagedTimer> _managedTimers = {};

  ManagedTimer registerManagedTimer({
    required String id,
    required Duration duration,
    required void Function() callback,
    bool periodic = false,
    bool pauseOnBackground = true,
  }) {
    _managedTimers[id]?.cancel();
    final timer = ManagedTimer(
      id: id,
      duration: duration,
      callback: callback,
      periodic: periodic,
      pauseOnBackground: pauseOnBackground,
    );
    _managedTimers[id] = timer;
    return timer;
  }

  void cancelManagedTimer(String id) {
    _managedTimers[id]?.cancel();
    _managedTimers.remove(id);
  }

  void pauseBackgroundTimers() {
    for (final timer in _managedTimers.values) {
      if (timer.pauseOnBackground) {
        timer.pause();
      }
    }
  }

  void resumeBackgroundTimers() {
    for (final timer in _managedTimers.values) {
      if (timer.pauseOnBackground) {
        timer.resume();
      }
    }
  }

  int get activeManagedTimerCount =>
      _managedTimers.values.where((t) => t.isActive).length;

  // -------------------------------------------------------------
  // APP-003: Deduplicating Event Subscriptions Across Screen Rebuilds
  // -------------------------------------------------------------
  final Map<String, StreamSubscription<dynamic>> _managedSubscriptions = {};

  void registerManagedSubscription(
    String key,
    StreamSubscription<dynamic> subscription,
  ) {
    final existing = _managedSubscriptions[key];
    if (existing != null) {
      AppLogger.info(
        _tag,
        'Cancelling duplicate subscription before re-registering: $key',
      );
      unawaited(existing.cancel());
    }
    _managedSubscriptions[key] = subscription;
  }

  bool hasActiveSubscription(String key) =>
      _managedSubscriptions.containsKey(key);

  void cancelManagedSubscription(String key) {
    final sub = _managedSubscriptions.remove(key);
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  // -------------------------------------------------------------
  // APP-004: State Restoration Bundle after Process Shutdown
  // -------------------------------------------------------------
  final Map<String, Map<String, dynamic> Function()> _restorationSavers = {};
  final Map<String, void Function(Map<String, dynamic>)> _restorationRestorers =
      {};
  bool _isRestoredFromShutdown = false;

  bool get isRestoredFromShutdown => _isRestoredFromShutdown;

  void registerRestorableProvider({
    required String key,
    required Map<String, dynamic> Function() onSave,
    required void Function(Map<String, dynamic>) onRestore,
  }) {
    _restorationSavers[key] = onSave;
    _restorationRestorers[key] = onRestore;
  }

  void unregisterRestorableProvider(String key) {
    _restorationSavers.remove(key);
    _restorationRestorers.remove(key);
  }

  Map<String, dynamic> saveRestorationSnapshot() {
    final data = <String, dynamic>{};
    for (final entry in _restorationSavers.entries) {
      try {
        data[entry.key] = entry.value();
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Failed to save restoration state for ${entry.key}',
          e,
          st,
        );
      }
    }
    return {
      'schemaVersion': 1,
      'timestamp': DateTime.now().toIso8601String(),
      'payload': data,
    };
  }

  bool restoreSnapshot(Map<String, dynamic> snapshot) {
    if (!snapshot.containsKey('payload') || snapshot['payload'] is! Map) {
      return false;
    }
    final payload = snapshot['payload'] as Map<dynamic, dynamic>;
    for (final entry in _restorationRestorers.entries) {
      if (payload.containsKey(entry.key)) {
        final val = payload[entry.key];
        if (val is Map<String, dynamic>) {
          try {
            entry.value(val);
          } catch (e, st) {
            AppLogger.error(
              _tag,
              'Failed to restore provider state for ${entry.key}',
              e,
              st,
            );
          }
        } else if (val is Map) {
          entry.value(Map<String, dynamic>.from(val));
        }
      }
    }
    _isRestoredFromShutdown = true;
    return true;
  }

  // -------------------------------------------------------------
  // APP-006: Coalescing & Debouncing Lifecycle Sync Triggers
  // -------------------------------------------------------------
  final Map<String, Future<dynamic>> _inFlightSyncs = {};
  final Map<String, DateTime> _lastSyncCompletedTimes = {};

  Future<T?> executeLifecycleSync<T>(
    String key,
    Future<T> Function() syncTask, {
    Duration debounce = const Duration(seconds: 2),
  }) async {
    final lastTime = _lastSyncCompletedTimes[key];
    if (lastTime != null && DateTime.now().difference(lastTime) < debounce) {
      AppLogger.info(_tag, 'Debounced sync trigger for $key');
      return null;
    }

    if (_inFlightSyncs.containsKey(key)) {
      AppLogger.info(_tag, 'Coalescing in-flight sync trigger for $key');
      final existing = await _inFlightSyncs[key];
      return existing as T?;
    }

    final completer = Completer<T?>();
    _inFlightSyncs[key] = completer.future;

    try {
      final result = await syncTask();
      _lastSyncCompletedTimes[key] = DateTime.now();
      completer.complete(result);
      return result;
    } catch (e, st) {
      AppLogger.error(_tag, 'Lifecycle sync failed for $key', e, st);
      completer.completeError(e, st);
      rethrow;
    } finally {
      unawaited(_inFlightSyncs.remove(key));
    }
  }

  // -------------------------------------------------------------
  // APP-007: Scoped Listeners & Resurrected Callback Elimination
  // -------------------------------------------------------------
  final Map<String, List<Function>> _scopedListeners = {};

  void registerScopedListener<T>(String scopeId, void Function(T) listener) {
    _scopedListeners.putIfAbsent(scopeId, () => []).add(listener);
  }

  void notifyScopedListeners<T>(String scopeId, T data) {
    final listeners = _scopedListeners[scopeId];
    if (listeners == null || listeners.isEmpty) return;
    for (final fn in List.of(listeners)) {
      if (fn is void Function(T)) {
        fn(data);
      }
    }
  }

  void disposeScope(String scopeId) {
    final listeners = _scopedListeners.remove(scopeId);
    listeners?.clear();
  }

  bool hasScope(String scopeId) => _scopedListeners.containsKey(scopeId);

  // -------------------------------------------------------------
  // APP-008: Draft Editing Protection & Non-destructive Refresh
  // -------------------------------------------------------------
  final Map<String, Map<String, dynamic>> _activeDrafts = {};

  void beginEditing(String entityId, {Map<String, dynamic>? initialDraft}) {
    _activeDrafts[entityId] = initialDraft != null
        ? Map<String, dynamic>.from(initialDraft)
        : <String, dynamic>{};
  }

  bool isEditing(String entityId) => _activeDrafts.containsKey(entityId);

  void updateDraft(String entityId, Map<String, dynamic> updates) {
    final draft = _activeDrafts[entityId];
    if (draft != null) {
      draft.addAll(updates);
    }
  }

  Map<String, dynamic>? getDraft(String entityId) => _activeDrafts[entityId];

  void finishEditing(String entityId) {
    _activeDrafts.remove(entityId);
  }

  T mergeWithBackgroundRefresh<T>({
    required String entityId,
    required T remoteData,
    required T Function(T remote, Map<String, dynamic>? activeDraft)
    mergeStrategy,
  }) {
    if (isEditing(entityId)) {
      return mergeStrategy(remoteData, _activeDrafts[entityId]);
    }
    return remoteData;
  }

  // -------------------------------------------------------------
  // APP-009: Async Request Generation Guard / Flicker Prevention
  // -------------------------------------------------------------
  final Map<String, int> _requestGenerations = {};

  int nextGeneration(String key) {
    final next = (_requestGenerations[key] ?? 0) + 1;
    _requestGenerations[key] = next;
    return next;
  }

  bool isLatestGeneration(String key, int generation) {
    return _requestGenerations[key] == generation;
  }

  Future<T?> executeFenced<T>(
    String key,
    Future<T> Function(int generation) task,
  ) async {
    final currentGen = nextGeneration(key);
    final result = await task(currentGen);
    if (!isLatestGeneration(key, currentGen)) {
      AppLogger.info(
        _tag,
        'Discarded stale async result for $key (gen: $currentGen, latest: ${_requestGenerations[key]})',
      );
      return null;
    }
    return result;
  }

  // -------------------------------------------------------------
  // APP-010: Resource Cleanup & App Exit Hooks
  // -------------------------------------------------------------
  final Map<String, Future<void> Function()> _exitHooks = {};
  bool _isExited = false;

  bool get isExited => _isExited;

  void registerExitHook(String id, Future<void> Function() hook) {
    _exitHooks[id] = hook;
  }

  void unregisterExitHook(String id) {
    _exitHooks.remove(id);
  }

  Future<void> onAppExit() async {
    if (_isExited) return;
    _isExited = true;
    AppLogger.info(_tag, 'Initiating app exit cleanup...');

    // 1. Cancel all managed timers
    for (final timer in _managedTimers.values) {
      timer.cancel();
    }
    _managedTimers.clear();

    // 2. Cancel all stream subscriptions
    for (final sub in _managedSubscriptions.values) {
      unawaited(sub.cancel());
    }
    _managedSubscriptions.clear();

    // 3. Clear scoped listeners
    _scopedListeners.clear();

    // 4. Run registered hooks
    for (final entry in _exitHooks.entries) {
      try {
        await entry.value().timeout(const Duration(seconds: 3));
      } catch (e, st) {
        AppLogger.error(_tag, 'Exit hook failed for ${entry.key}', e, st);
      }
    }
  }

  // -------------------------------------------------------------
  // APP-011: Cold Boot & App-Wide State Machine
  // -------------------------------------------------------------
  BootPhase _currentBootPhase = BootPhase.uninitialized;
  final List<BootPhaseTransition> _bootHistory = [];

  BootPhase get currentBootPhase => _currentBootPhase;
  List<BootPhaseTransition> get bootHistory => List.unmodifiable(_bootHistory);

  bool transitionBootPhase(BootPhase next) {
    final current = _currentBootPhase;
    final isValid = _isValidBootTransition(current, next);
    if (!isValid) {
      AppLogger.warn(
        _tag,
        'Illegal boot phase transition requested: $current -> $next',
      );
      return false;
    }
    _currentBootPhase = next;
    _bootHistory.add(
      BootPhaseTransition(from: current, to: next, timestamp: DateTime.now()),
    );
    return true;
  }

  bool _isValidBootTransition(BootPhase from, BootPhase to) {
    switch (from) {
      case BootPhase.uninitialized:
        return to == BootPhase.bootstrapping;
      case BootPhase.bootstrapping:
        return to == BootPhase.platformReady || to == BootPhase.terminated;
      case BootPhase.platformReady:
        return to == BootPhase.stateHydrated || to == BootPhase.terminated;
      case BootPhase.stateHydrated:
        return to == BootPhase.ready || to == BootPhase.terminated;
      case BootPhase.ready:
        return to == BootPhase.active || to == BootPhase.terminated;
      case BootPhase.active:
        return to == BootPhase.backgrounded || to == BootPhase.terminated;
      case BootPhase.backgrounded:
        return to == BootPhase.active || to == BootPhase.terminated;
      case BootPhase.terminated:
        return false;
    }
  }

  // -------------------------------------------------------------
  // APP-012: Atomic State Transactions
  // -------------------------------------------------------------
  T runAtomicTransaction<T>({
    required T Function() readCurrent,
    required T Function(T current) mutate,
    required void Function(T result) commit,
    void Function(dynamic error, T original)? onRollback,
  }) {
    final original = readCurrent();
    final draft = readCurrent();

    try {
      final mutated = mutate(draft);
      commit(mutated);
      return mutated;
    } catch (e, st) {
      AppLogger.error(_tag, 'Transaction failed. Rolling back.', e, st);
      try {
        commit(original);
      } catch (rollbackError, rst) {
        AppLogger.error(_tag, 'Rollback commit failed', rollbackError, rst);
      }
      onRollback?.call(e, original);
      rethrow;
    }
  }

  // -------------------------------------------------------------
  // APP-013: Standardized Async Retry Flows
  // -------------------------------------------------------------
  Future<AsyncOperationState<T>> runWithRetry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
    Duration initialDelay = const Duration(milliseconds: 50),
    double backoffMultiplier = 2.0,
    bool Function(dynamic error)? shouldRetry,
  }) async {
    int attempts = 0;
    Duration currentDelay = initialDelay;

    while (attempts <= maxRetries) {
      try {
        final result = await operation();
        return AsyncOperationState<T>(
          status: AsyncStatus.success,
          data: result,
          retryCount: attempts,
        );
      } catch (e) {
        attempts++;
        final retryPermitted = shouldRetry?.call(e) ?? true;
        if (attempts > maxRetries || !retryPermitted) {
          return AsyncOperationState<T>(
            status: AsyncStatus.failure,
            error: e,
            retryCount: attempts - 1,
          );
        }
        await Future.delayed(currentDelay);
        currentDelay = Duration(
          milliseconds: (currentDelay.inMilliseconds * backoffMultiplier)
              .round(),
        );
      }
    }

    return AsyncOperationState<T>(
      status: AsyncStatus.failure,
      error: 'Max retries exceeded',
    );
  }

  // -------------------------------------------------------------
  // APP-014: Platform Service Degradation & Fallbacks
  // -------------------------------------------------------------
  final Map<String, bool> _platformServiceAvailability = {};
  final Map<String, String> _platformServiceFailureReasons = {};

  void updateServiceAvailability(
    String service,
    bool available, {
    String? failureReason,
  }) {
    _platformServiceAvailability[service] = available;
    if (failureReason != null) {
      _platformServiceFailureReasons[service] = failureReason;
    } else {
      _platformServiceFailureReasons.remove(service);
    }
  }

  bool isServiceAvailable(String service) =>
      _platformServiceAvailability[service] ?? true;
  String? getServiceFailureReason(String service) =>
      _platformServiceFailureReasons[service];

  Future<T> executeWithFallback<T>({
    required String service,
    required Future<T> Function() primary,
    required Future<T> Function() fallback,
  }) async {
    if (!isServiceAvailable(service)) {
      return fallback();
    }
    try {
      return await primary();
    } catch (e, st) {
      AppLogger.warn(
        _tag,
        'Primary platform service $service failed, executing fallback: $e',
      );
      updateServiceAvailability(service, false, failureReason: e.toString());
      AppLogger.info(_tag, 'Fallback invoked successfully for $service', st);
      return fallback();
    }
  }

  // -------------------------------------------------------------
  // APP-015: Cancellation Tokens & Stale Callback Fencing
  // -------------------------------------------------------------
  LifecycleCancellationToken createCancellationToken() =>
      LifecycleCancellationToken();

  // -------------------------------------------------------------
  // APP-016: Dependency Initialization Pipeline
  // -------------------------------------------------------------
  final List<DependencyNode> _dependencyNodes = [];

  void registerDependencyNode(DependencyNode node) {
    _dependencyNodes.add(node);
  }

  Future<bool> executeInitializationPipeline() async {
    // Sort strictly by priority tier ascending
    final sorted = List.of(_dependencyNodes)
      ..sort((a, b) => a.tier.priority.compareTo(b.tier.priority));

    for (final node in sorted) {
      try {
        await node.initAction();
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Failed initializing dependency: ${node.id} in ${node.tier}',
          e,
          st,
        );
        return false;
      }
    }
    return true;
  }

  // -------------------------------------------------------------
  // APP-017: Content Deduplication on Repeated Refresh
  // -------------------------------------------------------------
  List<T> mergeCollections<T, K>({
    required List<T> existing,
    required List<T> incoming,
    required K Function(T item) idSelector,
    bool prependNew = false,
  }) {
    final seen = <K>{};
    final incomingMap = <K, T>{};

    for (final item in incoming) {
      final id = idSelector(item);
      incomingMap[id] = item;
    }

    final merged = <T>[];

    if (prependNew) {
      for (final item in incoming) {
        final id = idSelector(item);
        if (!existing.any((e) => idSelector(e) == id)) {
          merged.add(item);
          seen.add(id);
        }
      }
    }

    for (final item in existing) {
      final id = idSelector(item);
      if (incomingMap.containsKey(id)) {
        merged.add(incomingMap[id] as T);
        seen.add(id);
      } else {
        merged.add(item);
        seen.add(id);
      }
    }

    if (!prependNew) {
      for (final item in incoming) {
        final id = idSelector(item);
        if (!seen.contains(id)) {
          merged.add(item);
          seen.add(id);
        }
      }
    }

    return merged;
  }

  // -------------------------------------------------------------
  // APP-018: Route Change State Resetter
  // -------------------------------------------------------------
  final Map<String, List<VoidCallback>> _routeResetHandlers = {};

  void registerRouteResetHandler(String routeName, VoidCallback onReset) {
    _routeResetHandlers.putIfAbsent(routeName, () => []).add(onReset);
  }

  void notifyRouteChange(String newRoute, {String? previousRoute}) {
    if (previousRoute != null &&
        _routeResetHandlers.containsKey(previousRoute)) {
      final handlers = _routeResetHandlers[previousRoute] ?? [];
      for (final h in handlers) {
        try {
          h();
        } catch (e, st) {
          AppLogger.error(
            _tag,
            'Error in route reset handler for $previousRoute',
            e,
            st,
          );
        }
      }
    }
  }

  // -------------------------------------------------------------
  // APP-019: Screen Lifecycle Disposal Auditor
  // -------------------------------------------------------------
  final Set<String> _activeScreenScopes = {};
  final Map<String, List<StreamSubscription<dynamic>>> _screenSubscriptions =
      {};
  final Map<String, List<Timer>> _screenTimers = {};

  Set<String> get activeScreenScopes => Set.unmodifiable(_activeScreenScopes);

  void registerScreenScope(String screenId) {
    _activeScreenScopes.add(screenId);
  }

  void bindSubscriptionToScreen(
    String screenId,
    StreamSubscription<dynamic> sub,
  ) {
    _screenSubscriptions.putIfAbsent(screenId, () => []).add(sub);
  }

  void bindTimerToScreen(String screenId, Timer timer) {
    _screenTimers.putIfAbsent(screenId, () => []).add(timer);
  }

  void disposeScreen(String screenId) {
    _activeScreenScopes.remove(screenId);

    final subs = _screenSubscriptions.remove(screenId);
    if (subs != null) {
      for (final s in subs) {
        unawaited(s.cancel());
      }
    }

    final timers = _screenTimers.remove(screenId);
    if (timers != null) {
      for (final t in timers) {
        t.cancel();
      }
    }

    disposeScope(screenId);
    AppLogger.info(
      _tag,
      'Disposed screen scope and cleaned up all tied resources: $screenId',
    );
  }

  // -------------------------------------------------------------
  // APP-020: Bounded Event Bus & Memory Capping
  // -------------------------------------------------------------
  final Map<String, List<void Function(dynamic)>> _boundedEventListeners = {};
  int _maxListenersPerEvent = 50;

  void setMaxListenersPerEvent(int limit) {
    _maxListenersPerEvent = limit;
  }

  bool addBoundedEventListener(
    String eventType,
    void Function(dynamic) listener,
  ) {
    final list = _boundedEventListeners.putIfAbsent(eventType, () => []);
    if (list.length >= _maxListenersPerEvent) {
      AppLogger.warn(
        _tag,
        'Listener capacity exceeded for $eventType (max: $_maxListenersPerEvent). Rejecting.',
      );
      return false;
    }
    list.add(listener);
    return true;
  }

  void removeBoundedEventListener(
    String eventType,
    void Function(dynamic) listener,
  ) {
    _boundedEventListeners[eventType]?.remove(listener);
  }

  void dispatchBoundedEvent(String eventType, dynamic payload) {
    final list = _boundedEventListeners[eventType];
    if (list == null || list.isEmpty) return;
    for (final listener in List.of(list)) {
      try {
        listener(payload);
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Error in bounded event listener for $eventType',
          e,
          st,
        );
      }
    }
  }

  int getBoundedListenerCount(String eventType) =>
      _boundedEventListeners[eventType]?.length ?? 0;

  // -------------------------------------------------------------
  // Diagnostics & Reset
  // -------------------------------------------------------------
  void reset() {
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    _lastActiveTime = null;
    _lastBackgroundTime = null;
    _isStateStale = false;
    _resumeHandledForBackground = false;
    _freshnessRefreshHandlers.clear();

    for (final t in _managedTimers.values) {
      t.cancel();
    }
    _managedTimers.clear();

    for (final s in _managedSubscriptions.values) {
      unawaited(s.cancel());
    }
    _managedSubscriptions.clear();

    _restorationSavers.clear();
    _restorationRestorers.clear();
    _isRestoredFromShutdown = false;

    _inFlightSyncs.clear();
    _lastSyncCompletedTimes.clear();
    _scopedListeners.clear();
    _activeDrafts.clear();
    _requestGenerations.clear();
    _exitHooks.clear();
    _isExited = false;

    _currentBootPhase = BootPhase.uninitialized;
    _bootHistory.clear();

    _platformServiceAvailability.clear();
    _platformServiceFailureReasons.clear();
    _dependencyNodes.clear();
    _routeResetHandlers.clear();

    for (final subs in _screenSubscriptions.values) {
      for (final s in subs) {
        unawaited(s.cancel());
      }
    }
    _screenSubscriptions.clear();

    for (final timers in _screenTimers.values) {
      for (final t in timers) {
        t.cancel();
      }
    }
    _screenTimers.clear();
    _activeScreenScopes.clear();
    _boundedEventListeners.clear();
  }
}
