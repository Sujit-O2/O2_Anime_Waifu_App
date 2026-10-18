/// Performance scaler for adapting fidelity and features to device capabilities (Epic C37).
class PerformanceScaler {
  const PerformanceScaler();

  /// Basic empty method to scale performance settings according to device capabilities.
  static void scaleForDevice() {}
}

/// Extension providing instance method access on [PerformanceScaler].
extension PerformanceScalerExt on PerformanceScaler {
  /// Basic empty method to scale performance settings according to device capabilities.
  void scaleForDevice() => PerformanceScaler.scaleForDevice();
}

/// Top-level helper function to scale performance settings for device.
void scaleForDevice() => PerformanceScaler.scaleForDevice();
