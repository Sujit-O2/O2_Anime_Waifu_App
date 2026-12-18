import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';

Uint8List? _decodeUint8List(Object? value) {
  if (value is Uint8List) return value;
  if (value is List) {
    final bytes = <int>[];
    for (final item in value) {
      if (item is int) {
        bytes.add(item & 0xFF);
      } else {
        return null;
      }
    }
    return Uint8List.fromList(bytes);
  }
  return null;
}

/// Android Bridge — Flutter ↔ Kotlin MethodChannel communication.
///
/// Provides a unified API for controlling native Android features
/// that Flutter cannot access directly: WiFi, Bluetooth, volume,
/// brightness, flashlight, clipboard, battery, alarms, etc.
class AndroidBridge {
  AndroidBridge._();
  static final AndroidBridge instance = AndroidBridge._();

  static const _channel = MethodChannel('com.o2launcher/bridge');
  static const _eventChannel = EventChannel('com.o2launcher/bridge_events');

  StreamSubscription<dynamic>? _eventSub;
  final _eventController = StreamController<BridgeEvent>.broadcast();

  /// Stream of native → Flutter events (notifications, battery changes, etc.)
  Stream<BridgeEvent> get events => _eventController.stream;

  bool _initialized = false;

  // ── Initialization ──────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler(_handleMethodCall);

    try {
      _eventSub = _eventChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event is Map) {
            final type = event['type'] as String? ?? '';
            final data = Map<String, dynamic>.from(event['data'] ?? {});
            _eventController.add(BridgeEvent(type: type, data: data));
          }
        },
        onError: (Object e) {
          // Event channel not available — non-critical
        },
      );
    } catch (e) {
      // Event channel not registered in Kotlin side yet
    }
  }

  Future<void> dispose() async {
    await _eventSub?.cancel();
    await _eventController.close();
  }

  // ── Method Call Handler (Kotlin → Flutter) ──────────────────────────────

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onNotificationReceived':
        final data = Map<String, dynamic>.from(call.arguments ?? {});
        _eventController.add(BridgeEvent(type: 'notification', data: data));
        return null;
      default:
        throw MissingPluginException('Unknown method: ${call.method}');
    }
  }

  // ── App Control ─────────────────────────────────────────────────────────

  /// Open an app by package name or friendly name.
  Future<bool> openApp(String packageName) async {
    try {
      final result = await _channel.invokeMethod<bool>('openApp', {
        'packageName': packageName,
      });
      return result ?? false;
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'openApp($packageName) failed: $e\n$st');
      return false;
    }
  }

  /// Get list of all installed applications.
  /// Defaults to including launchable system apps (Play Store, Settings, etc.).
  Future<List<InstalledApp>> getInstalledApps({
    bool includeSystem = true,
    bool includeIcons = false,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getInstalledApps',
        {'includeSystem': includeSystem, 'includeIcons': includeIcons},
      );
      if (result == null) return [];
      return result
          .map((e) => InstalledApp.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ── Device Control ──────────────────────────────────────────────────────

  /// Toggle flashlight on/off. Returns new state.
  Future<bool> toggleFlashlight() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleFlashlight');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Set flashlight on or off explicitly.
  Future<void> setFlashlight(bool on) async {
    try {
      await _channel.invokeMethod('setFlashlight', {'on': on});
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Get current WiFi status.
  Future<bool> isWifiEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isWifiEnabled');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Toggle WiFi on/off.
  Future<bool> toggleWifi() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleWifi');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Get current Bluetooth status.
  Future<bool> isBluetoothEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isBluetoothEnabled');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Toggle Bluetooth on/off.
  Future<bool> toggleBluetooth() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleBluetooth');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Get current volume level (0–100).
  Future<int> getVolume() async {
    try {
      final result = await _channel.invokeMethod<int>('getVolume');
      return result ?? 50;
    } catch (e) {
      return 50;
    }
  }

  /// Set volume level (0–100).
  Future<void> setVolume(int level) async {
    try {
      await _channel.invokeMethod('setVolume', {'level': level});
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Get current screen brightness (0.0–1.0).
  Future<double> getBrightness() async {
    try {
      final result = await _channel.invokeMethod<double>('getBrightness');
      return result ?? 0.5;
    } catch (e) {
      return 0.5;
    }
  }

  /// Set screen brightness (0.0–1.0).
  Future<void> setBrightness(double level) async {
    try {
      await _channel.invokeMethod('setBrightness', {'level': level});
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  // ── Battery ─────────────────────────────────────────────────────────────

  /// Get battery level (0–100).
  Future<int> getBatteryLevel() async {
    try {
      final result = await _channel.invokeMethod<int>('getBatteryLevel');
      return result ?? -1;
    } catch (e) {
      return -1;
    }
  }

  /// Get battery status info.
  Future<BatteryInfo> getBatteryInfo() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getBatteryInfo',
      );
      if (result == null)
        return const BatteryInfo(level: -1, isCharging: false);
      return BatteryInfo.fromMap(Map<String, dynamic>.from(result));
    } catch (e) {
      return const BatteryInfo(level: -1, isCharging: false);
    }
  }

  // ── Clipboard ───────────────────────────────────────────────────────────

  /// Read clipboard content.
  Future<String> getClipboard() async {
    try {
      final result = await _channel.invokeMethod<String>('getClipboard');
      return result ?? '';
    } catch (e) {
      return '';
    }
  }

  /// Set clipboard content.
  Future<void> setClipboard(String text) async {
    try {
      await _channel.invokeMethod('setClipboard', {'text': text});
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  // ── Calendar ────────────────────────────────────────────────────────────

  /// Get today's calendar events.
  Future<List<CalendarEvent>> getTodayEvents() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getTodayEvents',
      );
      if (result == null) return [];
      return result
          .map((e) => CalendarEvent.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Add a calendar event.
  Future<bool> addCalendarEvent({
    required String title,
    required DateTime start,
    DateTime? end,
    String? description,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('addCalendarEvent', {
        'title': title,
        'start': start.millisecondsSinceEpoch,
        'end': end?.millisecondsSinceEpoch,
        'description': description ?? '',
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // ── Contacts ────────────────────────────────────────────────────────────

  /// Look up a contact by name.
  Future<List<ContactInfo>> lookupContact(String name) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'lookupContact',
        {'name': name},
      );
      if (result == null) return [];
      return result
          .map((e) => ContactInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ── Notifications ───────────────────────────────────────────────────────

  /// Read recent notifications.
  Future<List<NotificationInfo>> getRecentNotifications({
    int limit = 20,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getRecentNotifications',
        {'limit': limit},
      );
      if (result == null) return [];
      return result
          .map((e) => NotificationInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ── Alarm ───────────────────────────────────────────────────────────────

  /// Set an alarm.
  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String? label,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('setAlarm', {
        'hour': hour,
        'minute': minute,
        'label': label ?? '',
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // ── Media Controls ──────────────────────────────────────────────────────

  /// Play media.
  Future<void> mediaPlay() async {
    try {
      await _channel.invokeMethod('mediaPlay');
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Pause media.
  Future<void> mediaPause() async {
    try {
      await _channel.invokeMethod('mediaPause');
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Next track.
  Future<void> mediaNext() async {
    try {
      await _channel.invokeMethod('mediaNext');
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Previous track.
  Future<void> mediaPrevious() async {
    try {
      await _channel.invokeMethod('mediaPrevious');
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  // ── SMS / Call ──────────────────────────────────────────────────────────

  /// Send an SMS and return its local tracking id when Android created one.
  Future<SmsSendReceipt> sendSmsTracked({
    required String number,
    required String body,
    String templateId = 'balanced',
  }) async {
    try {
      final result = await _channel.invokeMethod<Object?>('sendSms', {
        'number': number,
        'body': body,
        'templateId': templateId,
      });
      if (result is Map) {
        final requestId = result['requestId'];
        return SmsSendReceipt(
          requestId: requestId is num ? requestId.toInt() : null,
          accepted: result['sent'] == true,
        );
      }
      // Supports older native builds while an app upgrade is in progress.
      return SmsSendReceipt(requestId: null, accepted: result == true);
    } catch (e) {
      return const SmsSendReceipt(requestId: null, accepted: false);
    }
  }

  /// Send an SMS. True means Android's send callback accepted every part.
  Future<bool> sendSms({required String number, required String body}) async =>
      (await sendSmsTracked(number: number, body: body)).accepted;

  /// Returns the saved status of recent SIM SMS sends.
  Future<List<Map<String, dynamic>>> getSmsTracking() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getSmsTracking',
      );
      return (result ?? const <dynamic>[])
          .whereType<Map<dynamic, dynamic>>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(growable: false);
    } catch (e, st) {
      AppLogger.warn(
        'AndroidBridge',
        'Could not load SMS tracking history: $e',
        e,
        st,
      );
      return const <Map<String, dynamic>>[];
    }
  }

  /// Make a phone call.
  Future<bool> makeCall(String number) async {
    try {
      final result = await _channel.invokeMethod<bool>('makeCall', {
        'number': number,
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // ── Call Monitor ───────────────────────────────────────────────────────

  /// Syncs the enabled/disabled pref to native SharedPreferences so the
  /// native CallMonitorService respects user preference at boot time.
  Future<void> setCallMonitorEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod('setCallMonitorEnabled', {
        'enabled': enabled,
      });
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Requests the runtime permissions required for call monitoring
  /// (READ_PHONE_STATE, READ_CALL_LOG, SEND_SMS, POST_NOTIFICATIONS).
  /// Returns a map of permission name -> granted.
  Future<Map<String, bool>> requestCallMonitorPermissions() async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'requestCallMonitorPermissions',
      );
      return result?.map((k, v) => MapEntry(k.toString(), v == true)) ?? {};
    } catch (e) {
      return {};
    }
  }

  /// Returns the current call-monitor permission grant state WITHOUT prompting.
  Future<Map<String, bool>> checkCallMonitorPermissions() async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'checkCallMonitorPermissions',
      );
      return result?.map((k, v) => MapEntry(k.toString(), v == true)) ?? {};
    } catch (e) {
      return {};
    }
  }

  /// (Re)starts the native CallMonitorService so it re-registers its
  /// listeners/observers after permissions are granted.
  Future<bool> restartCallMonitor() async {
    try {
      return await _channel.invokeMethod<bool>('restartCallMonitor') ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Opens the app's system settings so the user can manually grant restricted
  /// permissions (e.g. READ_CALL_LOG on Android 11+).
  Future<bool> openAppSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openCallMonitorSettings') ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Whether the user has granted Notification Listener access (needed for the
  /// missed-call notification fallback).
  Future<bool> isNotificationListenerEnabled() async {
    try {
      return await _channel.invokeMethod<bool>(
            'isNotificationListenerEnabled',
          ) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Opens the system Notification Access settings screen.
  Future<bool> openNotificationListenerSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openNotificationListenerSettings',
          ) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Whether the Auto-Answer Accessibility Service is enabled in system settings.
  Future<bool> isAccessibilityServiceEnabled() async {
    try {
      return await _channel.invokeMethod<bool>(
            'isAccessibilityServiceEnabled',
          ) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Opens the system Accessibility settings screen.
  Future<bool> openAccessibilitySettings() async {
    try {
      return await _channel.invokeMethod<bool>('openAccessibilitySettings') ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Enables/disables the app-level auto-answer toggle (the Accessibility
  /// Service itself must also be enabled by the user in system settings).
  Future<bool> setAutoAnswerEnabled(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>('setAutoAnswerEnabled', {
            'enabled': enabled,
          }) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Sets the auto-answer delay in milliseconds.
  Future<bool> setAutoAnswerDelayMs(int ms) async {
    try {
      return await _channel.invokeMethod<bool>('setAutoAnswerDelayMs', {
            'ms': ms,
          }) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Enables/disables the "contacts only" auto-answer filter.
  Future<bool> setAutoAnswerContactsOnly(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>('setAutoAnswerContactsOnly', {
            'enabled': enabled,
          }) ??
          false;
    } catch (e) {
      return false;
    }
  }

  /// Requests READ_PHONE_NUMBERS + READ_CONTACTS (+ notifications) for the
  /// auto-answer contacts-only filter. Returns a map of permission -> granted.
  Future<Map<String, bool>> requestAutoAnswerPermissions() async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'requestAutoAnswerPermissions',
      );
      return result?.map((k, v) => MapEntry(k.toString(), v == true)) ?? {};
    } catch (e) {
      return {};
    }
  }

  /// Runs the real auto-answer matching logic against a list of simulated nodes
  /// (used by the in-app self-test). Each node: {text, contentDescription,
  /// viewIdResourceName, clickable}. Returns {isIncomingCallScreen, wouldAnswer,
  /// answerIndex}.
  Future<Map<String, dynamic>> simulateAutoAnswerMatch(
    List<Map<String, dynamic>> nodes,
  ) async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'simulateAutoAnswerMatch',
        {'nodes': nodes},
      );
      return result?.map((k, v) => MapEntry(k.toString(), v)) ?? {};
    } catch (e) {
      return {};
    }
  }

  // ── DND ─────────────────────────────────────────────────────────────────

  /// Returns true if Do Not Disturb is currently active.
  Future<bool> isDndActive() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDndActive');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Toggle Do Not Disturb on/off. Returns new state.
  Future<bool> toggleDnd() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleDnd');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Toggle Airplane Mode on/off. Returns new state.
  Future<bool> toggleAirplaneMode() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleAirplaneMode');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // ── System Stats ────────────────────────────────────────────────────────

  /// Get RAM usage info.
  Future<Map<String, dynamic>> getRamInfo() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getRamInfo',
      );
      return Map<String, dynamic>.from(
        result ?? {'totalMb': 0, 'usedMb': 0, 'usedPercent': 0.0},
      );
    } catch (e) {
      return {'totalMb': 0, 'usedMb': 0, 'usedPercent': 0.0};
    }
  }

  /// Get storage usage info.
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getStorageInfo',
      );
      return Map<String, dynamic>.from(
        result ?? {'totalGb': 0, 'usedGb': 0.0, 'usedPercent': 0.0},
      );
    } catch (e) {
      return {'totalGb': 0, 'usedGb': 0.0, 'usedPercent': 0.0};
    }
  }

  // ── WiFi Check ──────────────────────────────────────────────────────────

  /// Check WiFi/internet connectivity.
  Future<ConnectivityInfo> getConnectivityInfo() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getConnectivityInfo',
      );
      if (result == null) {
        return const ConnectivityInfo(isConnected: false, type: 'unknown');
      }
      return ConnectivityInfo.fromMap(Map<String, dynamic>.from(result));
    } catch (e) {
      return const ConnectivityInfo(isConnected: false, type: 'unknown');
    }
  }

  // ── Focus Mode ───────────────────────────────────────────────────────────

  /// Stores the list of packages to block during focus mode.
  Future<void> setFocusModeBlockedApps(List<String> packages) async {
    try {
      await _channel.invokeMethod('setFocusModeBlockedApps', {
        'packages': packages,
      });
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Returns true if the given package is currently blocked by focus mode.
  Future<bool> isAppBlockedByFocus(String packageName) async {
    try {
      final result = await _channel.invokeMethod<bool>('isAppBlockedByFocus', {
        'packageName': packageName,
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Returns the current list of blocked app packages.
  Future<List<String>> getFocusModeBlockedApps() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getFocusModeBlockedApps',
      );
      return result?.cast<String>() ?? [];
    } catch (e) {
      return [];
    }
  }

  // ── Screen Time / Usage Stats ────────────────────────────────────────────

  /// Whether the user has granted usage-access (PACKAGE_USAGE_STATS).
  Future<bool> hasUsageAccess() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasUsageAccess');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Open the system Usage Access settings screen so the user can grant it.
  Future<void> openUsageAccessSettings() async {
    try {
      await _channel.invokeMethod('openUsageAccessSettings');
    } catch (e, st) {
      AppLogger.warn('AndroidBridge', 'Caught: $e', e, st);
    }
  }

  /// Get real screen-time usage stats (7-day history + per-app today,
  /// sorted most-used first). Returns [UsageStatsData.empty] on failure.
  Future<UsageStatsData> getUsageStats() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getUsageStats',
      );
      if (result == null) return UsageStatsData.empty();
      return UsageStatsData.fromMap(Map<String, dynamic>.from(result));
    } catch (e) {
      return UsageStatsData.empty();
    }
  }

  /// Get the most recently used launchable apps (most recent first).
  /// Returns an empty list when usage access isn't granted.
  Future<List<RecentAppInfo>> getRecentApps({int limit = 8}) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getRecentApps',
        {'limit': limit},
      );
      if (result == null) return [];
      return result
          .map((e) => RecentAppInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get an app's launcher icon as PNG bytes, or null if unavailable.
  Future<Uint8List?> getAppIcon(String packageName) async {
    try {
      final result = await _channel.invokeMethod<dynamic>('getAppIcon', {
        'packageName': packageName,
      });
      return _decodeUint8List(result);
    } catch (e) {
      return null;
    }
  }

  /// Cumulative device step count since last boot, or -1 if the hardware
  /// step-counter sensor is unavailable / permission not granted.
  Future<int> getStepCount() async {
    try {
      final result = await _channel.invokeMethod<int>('getStepCount');
      return result ?? -1;
    } catch (e) {
      return -1;
    }
  }

  // ── Phone Black Box ────────────────────────────────────────────────────────

  /// Start the foreground telemetry-recording service.
  Future<bool> startBlackBox() async {
    try {
      return await _channel.invokeMethod<bool>('startBlackBox') ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Stop the foreground telemetry-recording service.
  Future<bool> stopBlackBox() async {
    try {
      await _channel.invokeMethod('stopBlackBox');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Whether the telemetry-recording service is currently running.
  Future<bool> isBlackBoxRunning() async {
    try {
      return await _channel.invokeMethod<bool>('isBlackBoxRunning') ?? false;
    } catch (e) {
      return false;
    }
  }

  /// The most recent snapshot, or an empty map if nothing is recorded yet.
  Future<Map<String, dynamic>> getBlackBoxLast() async {
    try {
      final r = await _channel.invokeMethod('getBlackBoxLast');
      return Map<String, dynamic>.from(r ?? {});
    } catch (e) {
      return {};
    }
  }

  /// Query snapshots in [fromMs, toMs], downsampled to at most [maxPoints].
  Future<List<Map<String, dynamic>>> queryBlackBox({
    required int fromMs,
    required int toMs,
    int maxPoints = 600,
  }) async {
    try {
      final r = await _channel.invokeMethod<List<dynamic>>('queryBlackBox', {
        'from': fromMs,
        'to': toMs,
        'maxPoints': maxPoints,
      });
      if (r == null) return [];
      return r.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Delete the local telemetry log.
  Future<bool> clearBlackBox() async {
    try {
      await _channel.invokeMethod('clearBlackBox');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Number of calls the Auto-Answer accessibility service has auto-answered.
  Future<int> getAutoAnswerAnsweredCount() async {
    try {
      return await _channel.invokeMethod<int>('getAutoAnswerAnsweredCount') ??
          0;
    } catch (e) {
      return 0;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Data Models
// ═══════════════════════════════════════════════════════════════════════════

class BridgeEvent {
  final String type;
  final Map<String, dynamic> data;
  const BridgeEvent({required this.type, required this.data});
}

class SmsSendReceipt {
  final int? requestId;
  final bool accepted;

  const SmsSendReceipt({required this.requestId, required this.accepted});
}

class InstalledApp {
  final String packageName;
  final String name;
  final String version;
  final bool isSystemApp;
  final Uint8List? iconBytes;

  const InstalledApp({
    required this.packageName,
    required this.name,
    this.version = '',
    this.isSystemApp = false,
    this.iconBytes,
  });

  factory InstalledApp.fromMap(Map<String, dynamic> m) => InstalledApp(
    packageName: m['packageName'] ?? '',
    name: m['name'] ?? '',
    version: m['version'] ?? '',
    isSystemApp: m['isSystemApp'] ?? false,
    iconBytes: _decodeUint8List(m['iconBytes']),
  );

  InstalledApp copyWith({Uint8List? iconBytes}) => InstalledApp(
    packageName: packageName,
    name: name,
    version: version,
    isSystemApp: isSystemApp,
    iconBytes: iconBytes ?? this.iconBytes,
  );
}

class BatteryInfo {
  final int level;
  final bool isCharging;

  const BatteryInfo({required this.level, required this.isCharging});

  factory BatteryInfo.fromMap(Map<String, dynamic> m) => BatteryInfo(
    level: m['level'] ?? -1,
    isCharging: m['isCharging'] ?? false,
  );
}

class CalendarEvent {
  final String title;
  final DateTime start;
  final DateTime? end;
  final String description;

  const CalendarEvent({
    required this.title,
    required this.start,
    this.end,
    this.description = '',
  });

  factory CalendarEvent.fromMap(Map<String, dynamic> m) => CalendarEvent(
    title: m['title'] ?? '',
    start: DateTime.fromMillisecondsSinceEpoch(m['start'] ?? 0),
    end: m['end'] != null
        ? DateTime.fromMillisecondsSinceEpoch(m['end'])
        : null,
    description: m['description'] ?? '',
  );
}

class ContactInfo {
  final String name;
  final String phone;
  final String email;

  const ContactInfo({required this.name, this.phone = '', this.email = ''});

  factory ContactInfo.fromMap(Map<String, dynamic> m) => ContactInfo(
    name: m['name'] ?? '',
    phone: m['phone'] ?? '',
    email: m['email'] ?? '',
  );
}

class NotificationInfo {
  final String appName;
  final String title;
  final String body;
  final DateTime timestamp;

  const NotificationInfo({
    required this.appName,
    required this.title,
    required this.body,
    required this.timestamp,
  });

  factory NotificationInfo.fromMap(Map<String, dynamic> m) {
    String text(String key) => (m[key] ?? '').toString();
    final rawTimestamp = m['timestamp'] ?? m['time'] ?? 0;
    final timestampMs = rawTimestamp is int
        ? rawTimestamp
        : int.tryParse(rawTimestamp.toString()) ?? 0;
    return NotificationInfo(
      appName: text('appName').isNotEmpty
          ? text('appName')
          : text('app').isNotEmpty
          ? text('app')
          : text('packageName'),
      title: text('title'),
      body: text('body').isNotEmpty ? text('body') : text('text'),
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestampMs),
    );
  }
}

class ConnectivityInfo {
  final bool isConnected;
  final String type;

  const ConnectivityInfo({required this.isConnected, required this.type});

  factory ConnectivityInfo.fromMap(Map<String, dynamic> m) => ConnectivityInfo(
    isConnected: m['isConnected'] ?? false,
    type: m['type'] ?? 'unknown',
  );
}

/// A single app's foreground usage today.
class AppUsageInfo {
  final String name;
  final String packageName;
  final int ms;

  const AppUsageInfo({
    required this.name,
    required this.packageName,
    required this.ms,
  });

  /// Foreground time in minutes.
  double get minutes => ms / 60000.0;

  /// Foreground time in hours.
  double get hours => ms / 3600000.0;

  factory AppUsageInfo.fromMap(Map<String, dynamic> m) => AppUsageInfo(
    name: m['name'] ?? '',
    packageName: m['packageName'] ?? '',
    ms: (m['ms'] as num?)?.toInt() ?? 0,
  );
}

/// Real screen-time usage: permission state, today's total, 7-day history,
/// and per-app breakdown (sorted most-used first by the native layer).
class UsageStatsData {
  final bool hasPermission;
  final int todayMs;

  /// 7 entries in ms: index 0 = 6 days ago … index 6 = today.
  final List<int> dailyMs;
  final List<AppUsageInfo> apps;

  const UsageStatsData({
    required this.hasPermission,
    required this.todayMs,
    required this.dailyMs,
    required this.apps,
  });

  factory UsageStatsData.empty() => UsageStatsData(
    hasPermission: false,
    todayMs: 0,
    dailyMs: List<int>.filled(7, 0),
    apps: const [],
  );

  double get todayHours => todayMs / 3600000.0;

  List<double> get dailyHours => dailyMs.map((ms) => ms / 3600000.0).toList();

  double get weeklyHours => dailyMs.fold<int>(0, (a, b) => a + b) / 3600000.0;

  factory UsageStatsData.fromMap(Map<String, dynamic> m) {
    final rawDaily = (m['daily'] as List?) ?? const [];
    final daily = rawDaily.map((e) => (e as num).toInt()).toList();
    final rawApps = (m['apps'] as List?) ?? const [];
    return UsageStatsData(
      hasPermission: m['hasPermission'] ?? false,
      todayMs: (m['todayMs'] as num?)?.toInt() ?? 0,
      dailyMs: daily.length == 7 ? daily : List<int>.filled(7, 0),
      apps: rawApps
          .map((e) => AppUsageInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

/// A recently used app (most-recent-first ordering provided by native layer).
class RecentAppInfo {
  final String name;
  final String packageName;
  final int lastUsed;

  const RecentAppInfo({
    required this.name,
    required this.packageName,
    this.lastUsed = 0,
  });

  factory RecentAppInfo.fromMap(Map<String, dynamic> m) => RecentAppInfo(
    name: m['name'] ?? '',
    packageName: m['packageName'] ?? '',
    lastUsed: (m['lastUsed'] as num?)?.toInt() ?? 0,
  );
}
