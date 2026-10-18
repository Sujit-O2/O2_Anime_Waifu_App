import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Types of settings changes that trigger widget refresh (LAUNCH-013).
enum WidgetTriggerSetting {
  characterSwitched,
  previewPrivacyChanged,
  weatherCityChanged,
  affectionPointsEarned,
  themeChanged,
  appResumed,
}

/// LAUNCH-002, LAUNCH-013, LAUNCH-014: Manages coalesced widget updates and audits background work against platform rate limits.
class WidgetRefreshDebouncer {
  static final WidgetRefreshDebouncer instance = WidgetRefreshDebouncer();

  final Duration debounceWindow;
  final Duration minIntervalBetweenUpdates;
  final int maxUpdatesPerHour;

  Timer? _debounceTimer;
  Completer<void>? _pendingCompleter;
  DateTime? _lastExecutionTime;
  final List<DateTime> _recentUpdateTimestamps = [];
  final Set<WidgetTriggerSetting> _batchedTriggers = {};

  WidgetRefreshDebouncer({
    this.debounceWindow = const Duration(milliseconds: 350),
    this.minIntervalBetweenUpdates = const Duration(seconds: 5),
    this.maxUpdatesPerHour = 60,
  });

  int get pendingTriggerCount => _batchedTriggers.length;
  List<DateTime> get updateHistory => List.unmodifiable(_recentUpdateTimestamps);

  /// Requests a widget refresh coalesced with any other requests in [debounceWindow] (LAUNCH-002).
  Future<void> requestRefresh({
    required Future<void> Function() refreshCallback,
    WidgetTriggerSetting trigger = WidgetTriggerSetting.appResumed,
  }) {
    _batchedTriggers.add(trigger);
    _pendingCompleter ??= Completer<void>();

    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceWindow, () async {
      final completer = _pendingCompleter;
      _pendingCompleter = null;

      try {
        await _executeAuditCheckedRefresh(refreshCallback);
        completer?.complete();
      } catch (e, st) {
        completer?.completeError(e, st);
      } finally {
        _batchedTriggers.clear();
      }
    });

    return _pendingCompleter!.future;
  }

  /// Audits rate limits before dispatching widget update (LAUNCH-014).
  Future<void> _executeAuditCheckedRefresh(Future<void> Function() callback) async {
    final now = DateTime.now();

    // 1. Min interval check
    if (_lastExecutionTime != null) {
      final elapsed = now.difference(_lastExecutionTime!);
      if (elapsed < minIntervalBetweenUpdates) {
        AppLogger.info(
          'WidgetRefreshDebouncer',
          'Coalescing: throttling widget update, only ${elapsed.inMilliseconds}ms since last execution.',
        );
        return;
      }
    }

    // 2. Hourly rate limit check (LAUNCH-014)
    final oneHourAgo = now.subtract(const Duration(hours: 1));
    _recentUpdateTimestamps.removeWhere((t) => t.isBefore(oneHourAgo));

    if (_recentUpdateTimestamps.length >= maxUpdatesPerHour) {
      AppLogger.warn(
        'WidgetRefreshDebouncer',
        'Platform rate limit reached: ${_recentUpdateTimestamps.length} updates in past hour (limit $maxUpdatesPerHour). Skipping.',
      );
      return;
    }

    _lastExecutionTime = now;
    _recentUpdateTimestamps.add(now);

    AppLogger.info(
      'WidgetRefreshDebouncer',
      'Executing coalesced widget refresh for triggers: ${_batchedTriggers.map((t) => t.name).join(', ')}',
    );

    await callback();
  }

  /// Force reset for testing.
  @visibleForTesting
  void reset() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _pendingCompleter = null;
    _lastExecutionTime = null;
    _recentUpdateTimestamps.clear();
    _batchedTriggers.clear();
  }
}
