/// FEAT-LIFE-007 — Subscription Renewal Radar (pure, testable logic).
///
/// Subscriptions are stored as `Map<String, dynamic>` with an optional
/// `nextRenewal` ISO date string (yyyy-MM-dd). The radar surfaces renewals
/// due within [defaultWindowDays] and projects annual cost.
library;

/// A renewal due soon: service name + days until renewal.
class UpcomingRenewal {
  final String name;
  final int price;
  final DateTime date;
  final int daysLeft;

  const UpcomingRenewal({
    required this.name,
    required this.price,
    required this.date,
    required this.daysLeft,
  });
}

abstract final class SubscriptionRadar {
  static const int defaultWindowDays = 3;

  /// Parse `nextRenewal` (yyyy-MM-dd or full ISO). Null if missing/invalid.
  static DateTime? parseRenewal(dynamic raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  /// Whole days from [now] until [date] (date-only comparison).
  static int daysUntil(DateTime date, DateTime now) {
    final d = DateTime(date.year, date.month, date.day);
    final n = DateTime(now.year, now.month, now.day);
    return d.difference(n).inDays;
  }

  /// Active subscriptions renewing within [windowDays] (inclusive),
  /// sorted soonest-first. Past-due (negative) renewals are included
  /// first so they are not missed.
  static List<UpcomingRenewal> upcomingWithin(
    List<Map<String, dynamic>> subs, {
    int windowDays = defaultWindowDays,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final out = <UpcomingRenewal>[];
    for (final s in subs) {
      if (s['active'] != true) continue;
      final date = parseRenewal(s['nextRenewal']);
      if (date == null) continue;
      final left = daysUntil(date, at);
      if (left <= windowDays) {
        out.add(UpcomingRenewal(
          name: '${s['name'] ?? ''}',
          price: (s['price'] as num?)?.toInt() ?? 0,
          date: date,
          daysLeft: left,
        ));
      }
    }
    out.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return out;
  }

  /// Projected annual cost across active subscriptions.
  static int annualProjection(List<Map<String, dynamic>> subs) {
    var monthly = 0;
    for (final s in subs) {
      if (s['active'] != true) continue;
      monthly += (s['price'] as num?)?.toInt() ?? 0;
    }
    return monthly * 12;
  }
}
