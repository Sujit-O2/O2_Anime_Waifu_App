typedef BackgroundTaskHandler = Future<bool> Function(String taskName, Map<String, dynamic>? inputData);

enum ExistingWorkPolicy { append, replace, keep }
enum ExistingPeriodicWorkPolicy { update, keep, replace }
enum BackoffPolicy { exponential, linear }
enum NetworkType { notRequired, connected, unmetered, notRoaming }

class Constraints {
  final NetworkType? networkType;
  final bool? requiresBatteryNotLow;
  final bool? requiresCharging;
  final bool? requiresStorageNotLow;
  final bool? requiresDeviceIdle;
  const Constraints({this.networkType, this.requiresBatteryNotLow, this.requiresCharging, this.requiresStorageNotLow, this.requiresDeviceIdle});
}

class Workmanager {
  static const Workmanager _instance = Workmanager._();
  factory Workmanager() => _instance;
  const Workmanager._();
  Future<void> initialize(dynamic handler, {bool isInDebugMode = false}) async {}
  Future<void> registerOneOffTask(String uniqueName, String taskName, {String? tag, Duration? initialDelay, Map<String, dynamic>? inputData, Constraints? constraints, ExistingWorkPolicy? existingWorkPolicy, BackoffPolicy? backoffPolicy, Duration? backoffDelay, Duration? backoffPolicyDelay}) async {}
  Future<void> registerPeriodicTask(String uniqueName, String taskName, {String? tag, Duration? frequency, Duration? initialDelay, Map<String, dynamic>? inputData, Constraints? constraints, ExistingPeriodicWorkPolicy? existingWorkPolicy, BackoffPolicy? backoffPolicy, Duration? backoffDelay, Duration? flexInterval, Duration? backoffPolicyDelay}) async {}
  Future<void> cancelByTag(String tag) async {}
  Future<void> cancelByUniqueName(String uniqueName) async {}
  Future<void> cancelAll() async {}
  @pragma('vm:entry-point')
  static Future<void> _staticExecuteTask(String taskName, Map<String, dynamic>? inputData) async {}
  Future<bool> executeTask(dynamic callback) async => true;
}
