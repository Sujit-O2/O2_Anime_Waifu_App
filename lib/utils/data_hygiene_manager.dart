/// Data hygiene manager utility (Epic C90).
class DataHygieneManager {
  const DataHygieneManager();

  /// Performs data hygiene cleanup.
  static void cleanData() {}
}

/// Extension providing instance method access on [DataHygieneManager].
extension DataHygieneManagerExt on DataHygieneManager {
  /// Performs data hygiene cleanup.
  void cleanData() => DataHygieneManager.cleanData();
}

/// Top-level helper function for data hygiene cleanup.
void cleanData() => DataHygieneManager.cleanData();
