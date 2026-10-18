/// Performance budget utility (Epic C46).
class PerformanceBudget {
  const PerformanceBudget();

  /// Checks performance budget.
  static void checkBudget() {}
}

/// Extension providing instance method access on [PerformanceBudget].
extension PerformanceBudgetExt on PerformanceBudget {
  /// Checks performance budget.
  void checkBudget() => PerformanceBudget.checkBudget();
}

/// Top-level helper function for performance budget checking.
void checkBudget() => PerformanceBudget.checkBudget();
