/// Analytics hygiene utility (Epic C115).
class AnalyticsHygiene {
  const AnalyticsHygiene();

  /// Cleans analytics events.
  static void cleanEvents() {}
}

/// Extension providing instance method access on [AnalyticsHygiene].
extension AnalyticsHygieneExt on AnalyticsHygiene {
  /// Cleans analytics events.
  void cleanEvents() => AnalyticsHygiene.cleanEvents();
}

/// Top-level helper function for cleaning analytics events.
void cleanEvents() => AnalyticsHygiene.cleanEvents();
