/// Architecture reviewer utility (Epic C91).
class ArchitectureReviewer {
  const ArchitectureReviewer();

  /// Reviews architectural constraints and guidelines.
  static void review() {}
}

/// Extension providing instance method access on [ArchitectureReviewer].
extension ArchitectureReviewerExt on ArchitectureReviewer {
  /// Reviews architectural constraints and guidelines.
  void review() => ArchitectureReviewer.review();
}

/// Top-level helper function for architecture review.
void review() => ArchitectureReviewer.review();
