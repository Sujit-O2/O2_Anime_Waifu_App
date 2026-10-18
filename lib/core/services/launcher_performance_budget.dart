/// C46 — Launcher Widget Performance Budget
///
/// Android home-screen widgets run inside a [RemoteViews] container and are
/// heavily constrained. This service tracks the estimated frame cost (in ms)
/// of each registered launcher widget and warns when the total exceeds the
/// 8ms budget (half of a 60fps frame — leaving the other half for OS work).
///
/// ### Usage
/// ```dart
/// // Register on widget creation
/// LauncherBudget.instance.register('ClockWidget', 0.5);
/// LauncherBudget.instance.register('WeatherWidget', 2.0);
/// LauncherBudget.instance.register('HabitWidget', 3.5);
///
/// // Unregister on widget removal
/// LauncherBudget.instance.unregister('WeatherWidget');
///
/// // Debug report
/// debugPrint(LauncherBudget.instance.budgetReport());
/// ```
library;

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// BudgetEntry  (internal)
// ─────────────────────────────────────────────────────────────────────────────

class _BudgetEntry {
  final String widgetName;
  final double estimatedMs;

  const _BudgetEntry(this.widgetName, this.estimatedMs);
}

// ─────────────────────────────────────────────────────────────────────────────
// LauncherBudget
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton that tracks and enforces the launcher widget frame budget.
class LauncherBudget {
  // ── Singleton ──────────────────────────────────────────────────────────
  LauncherBudget._();
  static final LauncherBudget instance = LauncherBudget._();

  static const String _tag = 'LauncherBudget';

  /// Maximum allowed total frame cost in milliseconds.
  ///
  /// 8ms = half a 60fps frame (16.67ms). The other half is reserved for
  /// the Android system compositor and RemoteViews marshalling.
  static const double maxBudgetMs = 8.0;

  // ── State ──────────────────────────────────────────────────────────────
  final Map<String, _BudgetEntry> _entries = {};

  // ── Public API ─────────────────────────────────────────────────────────

  /// Registers [widgetName] with an [estimatedMs] frame cost.
  ///
  /// If [widgetName] is already registered its cost is updated.
  void register(String widgetName, double estimatedMs) {
    _entries[widgetName] = _BudgetEntry(widgetName, estimatedMs);
    _checkBudget();
  }

  /// Removes [widgetName] from the budget tracking.
  void unregister(String widgetName) {
    _entries.remove(widgetName);
    AppLogger.debug(_tag, 'Unregistered $widgetName. Total: ${totalBudgetMs.toStringAsFixed(2)}ms');
  }

  /// Sum of all registered widget estimated costs in milliseconds.
  double get totalBudgetMs =>
      _entries.values.fold(0.0, (sum, e) => sum + e.estimatedMs);

  /// `true` when [totalBudgetMs] exceeds [maxBudgetMs].
  bool get isOverBudget => totalBudgetMs > maxBudgetMs;

  /// Returns a human-readable sorted list of widget costs for debugging.
  ///
  /// Sorted by estimated cost descending (most expensive first).
  String budgetReport() {
    if (_entries.isEmpty) return 'LauncherBudget: no widgets registered';
    final sorted = _entries.values.toList()
      ..sort((a, b) => b.estimatedMs.compareTo(a.estimatedMs));

    final lines = StringBuffer()
      ..writeln(
          '═══ LauncherBudget Report ═══ total=${totalBudgetMs.toStringAsFixed(2)}ms / budget=${maxBudgetMs}ms [${isOverBudget ? "OVER ⚠️" : "OK ✅"}]');
    for (final e in sorted) {
      lines.writeln('  ${e.widgetName.padRight(30)} ${e.estimatedMs.toStringAsFixed(2)}ms');
    }
    return lines.toString().trimRight();
  }

  /// Returns all registered entries sorted by cost descending.
  List<({String name, double estimatedMs})> get sortedEntries {
    final sorted = _entries.values.toList()
      ..sort((a, b) => b.estimatedMs.compareTo(a.estimatedMs));
    return sorted.map((e) => (name: e.widgetName, estimatedMs: e.estimatedMs)).toList();
  }

  // ── Internal ───────────────────────────────────────────────────────────

  void _checkBudget() {
    final total = totalBudgetMs;
    if (total > maxBudgetMs) {
      AppLogger.warn(
        _tag,
        'BUDGET EXCEEDED: ${total.toStringAsFixed(2)}ms > ${maxBudgetMs}ms. '
        'Use budgetReport() to identify heavy widgets.',
      );
    } else {
      AppLogger.debug(_tag, 'Budget OK: ${total.toStringAsFixed(2)}ms / ${maxBudgetMs}ms');
    }
  }
}
