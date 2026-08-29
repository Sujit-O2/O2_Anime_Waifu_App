/// Snapshot of phone signals used by the Why Engine to explain battery drain.
class WhySnapshot {
  final DateTime timestamp;
  final int batteryLevel;

  /// Battery level change since the previous snapshot (negative = drained).
  final int batteryDelta;
  final double cpuLoad; // 0..1
  final double networkMbps;
  final double screenOnRatio; // 0..1
  final int backgroundProcCount;
  final bool bluetoothOn;
  final bool gpsOn;
  final double temperatureC;

  const WhySnapshot({
    required this.timestamp,
    required this.batteryLevel,
    this.batteryDelta = 0,
    this.cpuLoad = 0,
    this.networkMbps = 0,
    this.screenOnRatio = 0,
    this.backgroundProcCount = 0,
    this.bluetoothOn = false,
    this.gpsOn = false,
    this.temperatureC = 0,
  });

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.toIso8601String(),
        'batteryLevel': batteryLevel,
        'batteryDelta': batteryDelta,
        'cpuLoad': cpuLoad,
        'networkMbps': networkMbps,
        'screenOnRatio': screenOnRatio,
        'backgroundProcCount': backgroundProcCount,
        'bluetoothOn': bluetoothOn ? 1 : 0,
        'gpsOn': gpsOn ? 1 : 0,
        'temperatureC': temperatureC,
      };

  factory WhySnapshot.fromMap(Map<String, dynamic> m) => WhySnapshot(
        timestamp: DateTime.tryParse(m['timestamp'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        batteryLevel: (m['batteryLevel'] as num? ?? 0).toInt(),
        batteryDelta: (m['batteryDelta'] as num? ?? 0).toInt(),
        cpuLoad: (m['cpuLoad'] as num? ?? 0).toDouble(),
        networkMbps: (m['networkMbps'] as num? ?? 0).toDouble(),
        screenOnRatio: (m['screenOnRatio'] as num? ?? 0).toDouble(),
        backgroundProcCount: (m['backgroundProcCount'] as num? ?? 0).toInt(),
        bluetoothOn: (m['bluetoothOn'] as num? ?? 0) == 1,
        gpsOn: (m['gpsOn'] as num? ?? 0) == 1,
        temperatureC: (m['temperatureC'] as num? ?? 0).toDouble(),
      );

  /// Signal columns the correlation engine ranks.
  static const List<String> signals = [
    'cpuLoad',
    'networkMbps',
    'screenOnRatio',
    'backgroundProcCount',
    'bluetoothOn',
    'gpsOn',
    'temperatureC',
  ];

  double signal(String name) => switch (name) {
        'cpuLoad' => cpuLoad,
        'networkMbps' => networkMbps,
        'screenOnRatio' => screenOnRatio,
        'backgroundProcCount' => backgroundProcCount.toDouble(),
        'bluetoothOn' => bluetoothOn ? 1 : 0,
        'gpsOn' => gpsOn ? 1 : 0,
        'temperatureC' => temperatureC,
        _ => 0,
      };
}
