import 'dart:collection';

import 'package:anime_waifu/services/notifications/notification_grouping_service.dart'
    show NotifCategory;
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AF4 — Notification Rate Limiter
//
// Enforces a hard limit of [maxPerMinute] notifications per category in any
// rolling 60-second window.  Integrate with NotificationGroupingService by
// calling [isAllowed] before [NotificationGroupingService.show].
//
// Usage:
// ```dart
// final limiter = NotificationRateLimiter.instance;
// if (limiter.isAllowed(NotifCategory.chat)) {
//   await NotificationGroupingService.instance.show(payload);
// }
// ```
// ─────────────────────────────────────────────────────────────────────────────

/// Per-category sliding-window rate limiter.
///
/// Default limit: 3 notifications per 60-second window per category.
class NotificationRateLimiter {
  NotificationRateLimiter._({
    int maxPerMinute = 3,
    Duration window = const Duration(minutes: 1),
  })  : _maxPerMinute = maxPerMinute,
        _window = window;

  static final NotificationRateLimiter instance = NotificationRateLimiter._();

  /// Exposed for tests — allows creating an instance with custom limits.
  factory NotificationRateLimiter.withLimits({
    int maxPerMinute = 3,
    Duration window = const Duration(minutes: 1),
  }) =>
      NotificationRateLimiter._(
        maxPerMinute: maxPerMinute,
        window: window,
      );

  static const String _tag = 'NotifRateLimiter';

  final int _maxPerMinute;
  final Duration _window;

  // Per-category queue of timestamps of past dispatches.
  final Map<NotifCategory, Queue<DateTime>> _timestamps = {};

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Returns `true` if a notification for [category] is allowed right now.
  ///
  /// Calling this method is **non-mutating** — it only checks the limit.
  /// Call [record] after you actually dispatch the notification.
  bool isAllowed(NotifCategory category) {
    _evict(category);
    final count = _timestamps[category]?.length ?? 0;
    final allowed = count < _maxPerMinute;
    if (!allowed) {
      AppLogger.warn(
        _tag,
        'Rate limit hit for category=${category.name} '
        '($count/${{_maxPerMinute}} in last ${_window.inSeconds}s) — suppressed',
      );
    }
    return allowed;
  }

  /// Records that a notification for [category] was dispatched right now.
  ///
  /// Call this after a successful dispatch so the timestamp contributes to
  /// the rolling window.
  void record(NotifCategory category) {
    _timestamps[category] ??= Queue<DateTime>();
    _timestamps[category]!.addLast(DateTime.now());
    _evict(category); // keep the queue clean immediately after recording
    AppLogger.info(
      _tag,
      'Recorded dispatch for category=${category.name} '
      '(${_timestamps[category]!.length}/${{_maxPerMinute}} in window)',
    );
  }

  /// Convenience method: returns `true` **and** records the timestamp if the
  /// dispatch is allowed.  Returns `false` without recording if rate-limited.
  ///
  /// Prefer this over calling [isAllowed] + [record] separately when you make
  /// the dispatch decision and the actual send in the same synchronous step.
  bool checkAndRecord(NotifCategory category) {
    if (!isAllowed(category)) return false;
    record(category);
    return true;
  }

  /// Returns how many notifications have been dispatched for [category] in
  /// the current rolling window (useful for UI / diagnostics).
  int countInWindow(NotifCategory category) {
    _evict(category);
    return _timestamps[category]?.length ?? 0;
  }

  /// Returns how many more notifications [category] may dispatch before
  /// hitting the rate limit.
  int remainingQuota(NotifCategory category) {
    final used = countInWindow(category);
    final remaining = _maxPerMinute - used;
    return remaining < 0 ? 0 : remaining;
  }

  /// Returns the [DateTime] at which the oldest in-window timestamp will
  /// expire, giving headroom for one more notification — `null` if quota is
  /// not exhausted.
  DateTime? nextAllowedAt(NotifCategory category) {
    if (isAllowed(category)) return null;
    _evict(category);
    final q = _timestamps[category];
    if (q == null || q.isEmpty) return null;
    // Oldest timestamp + window = when it leaves the window.
    return q.first.add(_window);
  }

  /// Resets the rate-limit state for [category] (useful for testing or
  /// after a user manually clears notifications).
  void reset(NotifCategory category) {
    _timestamps.remove(category);
    AppLogger.info(_tag, 'Reset rate-limit state for category=${category.name}');
  }

  /// Resets rate-limit state for every category.
  void resetAll() {
    _timestamps.clear();
    AppLogger.info(_tag, 'Reset all rate-limit state');
  }

  // ── Private ────────────────────────────────────────────────────────────────

  /// Removes timestamps that have fallen outside the rolling window.
  void _evict(NotifCategory category) {
    final q = _timestamps[category];
    if (q == null || q.isEmpty) return;
    final cutoff = DateTime.now().subtract(_window);
    while (q.isNotEmpty && q.first.isBefore(cutoff)) {
      q.removeFirst();
    }
  }
}
