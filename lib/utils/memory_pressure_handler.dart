/// Memory pressure handler utility (Epic C48).
class MemoryPressureHandler {
  const MemoryPressureHandler();

  /// Handles memory pressure events.
  static void handlePressure() {}
}

/// Extension providing instance method access on [MemoryPressureHandler].
extension MemoryPressureHandlerExt on MemoryPressureHandler {
  /// Handles memory pressure events.
  void handlePressure() => MemoryPressureHandler.handlePressure();
}

/// Top-level helper function for handling memory pressure.
void handlePressure() => MemoryPressureHandler.handlePressure();
