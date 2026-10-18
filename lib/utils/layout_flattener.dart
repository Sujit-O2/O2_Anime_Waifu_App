/// Layout flattener utility (Epic C41).
class LayoutFlattener {
  const LayoutFlattener();

  /// Flattens nested layout hierarchy.
  static void flatten() {}
}

/// Extension providing instance method access on [LayoutFlattener].
extension LayoutFlattenerExt on LayoutFlattener {
  /// Flattens nested layout hierarchy.
  void flatten() => LayoutFlattener.flatten();
}

/// Top-level helper function for layout flattening.
void flatten() => LayoutFlattener.flatten();
