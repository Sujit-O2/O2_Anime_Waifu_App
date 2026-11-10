/// Subscription Renewal Radar — pure, testable renewal computation.
///
/// Reads stored subscription maps (from SubscriptionTrackerPage) and
/// computes upcoming renewals. A subscription map may carry an explicit
/// renewal date under any of: `nextRenewal`, `renewalDate`, `nextBilling`,
/// `expiresAt` (ISO-8601 string or epoch ms). If none is present but a
/// `lastRenewed`/`startDate` exists, the next renewal is approximated as
/// lastRenewed + billing cycle (default: 30 days, `cycleDays` overrides).
library;

/// One upcoming renewal, derived from a stored subscription map.
class SubscriptionRenewal {
  const SubscriptionRenewal({
    required this.name,
    required this.date,
    required this.daysUntil,
    required this.urgent,
  });
  final String name;
  final DateTime date;
  final int daysUntil;
  final bool urgent; // renews within 3 days
}

abstract final class SubscriptionRenewalRadar {
  /// Urgency window in days.
  static const int urgentWindowDays = 3;

  static const _dateKeys = [
    'nextRenewal',
    'renewalDate',
    'nextBilling',
    'expiresAt',
  ];

  /// Parse a date value (ISO string or epoch ms) — null if unparseable.
  static DateTime? parseDate(dynamic value) {
    if (value == null) return null;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  /// Next renewal date for one subscription map, or null if undeterminable.
  static DateTime? nextRenewalFor(Map<String, dynamic> sub, {int? cycleDays}) {
    for (final k in _dateKeys) {
      final d = parseDate(sub[k]);
      if (d != null) return d;
    }
    for (final k in const ['lastRenewed', 'startDate', 'addedAt']) {
      final d = parseDate(sub[k]);
      if (d != null) {
        final cycle = cycleDays ?? (sub['cycleDays'] as int?) ?? 30;
        return d.add(Duration(days: cycle));
      }
    }
    return null;
  }

  /// All upcoming renewals (active subs only), soonest first.
  /// [now] is injectable for tests.
  static List<SubscriptionRenewal> upcoming(
    List<Map<String, dynamic>> subs, {
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final out = <SubscriptionRenewal>[];
    for (final s in subs) {
      if (s['active'] == false) continue;
      final date = nextRenewalFor(s);
      if (date == null) continue;
      // Normalize to date-only for day math.
      final day = DateTime(date.year, date.month, date.day);
      final today = DateTime(at.year, at.month, at.day);
      final days = day.difference(today).inDays;
      out.add(SubscriptionRenewal(
        name: s['name']?.toString() ?? 'Subscription',
        date: day,
        daysUntil: days,
        urgent: days >= 0 && days <= urgentWindowDays,
      ));
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  /// Only the urgent ones (renew within 3 days, not past due).
  static List<SubscriptionRenewal> urgentOnly(
    List<Map<String, dynamic>> subs, {
    DateTime? now,
  }) =>
      upcoming(subs, now: now).where((r) => r.urgent).toList();
}
