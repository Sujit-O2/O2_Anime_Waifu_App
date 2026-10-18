/// AL10 — Client-side achievement integrity guard.
///
/// Server-authoritative scoring belongs in Cloud Functions (the rules snippet
/// below); until the function ships, [AchievementGuard] makes client-side
/// manipulation measurably harder: unknown badge ids are rejected, unlock
/// bursts are throttled (scripted unlock-all loops trip the rate limit), and
/// every unlock is logged with a monotonic sequence number for server
/// reconciliation.
///
/// Recommended Firestore rules (deploy alongside the Cloud Function):
/// ```firestore
/// match /users/{uid}/achievements/{doc} {
///   // Clients may READ badges and REQUEST unlocks via the `requests`
///   // subcollection; only the Cloud Function may WRITE `badges`.
///   allow read: if request.auth.uid == uid;
///   allow write: if false;
/// }
/// match /users/{uid}/achievement_requests/{req} {
///   allow create: if request.auth.uid == uid
///     && request.resource.data.keys().hasOnly(['badge', 'at'])
///     && request.resource.data.badge is string;
/// }
/// ```
library;

import 'package:anime_waifu/utils/app_logger.dart';

/// Client-side tamper guard for achievement unlocks (AL10).
abstract final class AchievementGuard {
  /// Maximum unlocks accepted inside [burstWindow] before throttling.
  static const int maxUnlocksPerWindow = 5;

  /// Burst window for [maxUnlocksPerWindow].
  static const Duration burstWindow = Duration(minutes: 1);

  /// Badge ids the client is allowed to request. Everything else is
  /// rejected before it reaches Firestore.
  static Set<String> _allowedIds = <String>{};

  static final List<DateTime> _recentUnlocks = <DateTime>[];
  static int _sequence = 0;

  /// Number of unlocks the guard has approved since the last reset. Doubles as
  /// the monotonic sequence number written into the reconciliation log and as
  /// the observable proof that an unlock request went through this choke point.
  static int get approvedUnlocks => _sequence;

  /// Registers the known badge catalog (call once at boot from
  /// `AchievementsService.all`).
  static void registerCatalog(Iterable<String> ids) {
    _allowedIds = Set<String>.of(ids);
  }

  /// Validates an unlock request. Returns true when the request may proceed.
  ///
  /// A `false` result is terminal for that call: the caller drops the unlock
  /// rather than queueing it (see `AchievementsService.unlock`). Every badge
  /// is a monotonic threshold re-evaluated by its owning service on the next
  /// natural event, so dropping is self-healing, whereas queueing would let a
  /// scripted burst build an unbounded backlog of writes.
  static bool check(String badgeId, {DateTime? now}) {
    if (_allowedIds.isNotEmpty && !_allowedIds.contains(badgeId)) {
      AppLogger.warn('AchievementGuard', 'Rejected unknown badge id: $badgeId');
      return false;
    }
    final at = now ?? DateTime.now();
    _recentUnlocks.removeWhere((t) => at.difference(t) > burstWindow);
    if (_recentUnlocks.length >= maxUnlocksPerWindow) {
      AppLogger.warn(
        'AchievementGuard',
        'Unlock burst throttled for badge: $badgeId',
      );
      return false;
    }
    _recentUnlocks.add(at);
    _sequence++;
    AppLogger.info('AchievementGuard', 'Unlock #$_sequence approved: $badgeId');
    return true;
  }

  /// Test-only reset.
  static void resetForTests() {
    _recentUnlocks.clear();
    _sequence = 0;
    _allowedIds = <String>{};
  }
}
