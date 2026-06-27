import 'dart:async';
import 'package:flutter/services.dart';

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
    } catch (_) {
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
        _eventController.add(BridgeEvent(
          type: 'notification',
          data: data,
        ));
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
    } catch (e) {
      return false;
    }
  }

  /// Get list of all installed applications.
  Future<List<InstalledApp>> getInstalledApps({
    bool includeSystem = false,
  }) async {
    try {
      final result = await _channel.invokeMethod<List>('getInstalledApps', {
        'includeSystem': includeSystem,
      });
      if (result == null) return [];
      return result
          .map((e) => InstalledApp.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Device Control ──────────────────────────────────────────────────────

  /// Toggle flashlight on/off. Returns new state.
  Future<bool> toggleFlashlight() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleFlashlight');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Set flashlight on or off explicitly.
  Future<void> setFlashlight(bool on) async {
    try {
      await _channel.invokeMethod('setFlashlight', {'on': on});
    } catch (_) {}
  }

  /// Get current WiFi status.
  Future<bool> isWifiEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isWifiEnabled');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Toggle WiFi on/off.
  Future<bool> toggleWifi() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleWifi');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Get current Bluetooth status.
  Future<bool> isBluetoothEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isBluetoothEnabled');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Toggle Bluetooth on/off.
  Future<bool> toggleBluetooth() async {
    try {
      final result = await _channel.invokeMethod<bool>('toggleBluetooth');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Get current volume level (0–100).
  Future<int> getVolume() async {
    try {
      final result = await _channel.invokeMethod<int>('getVolume');
      return result ?? 50;
    } catch (_) {
      return 50;
    }
  }

  /// Set volume level (0–100).
  Future<void> setVolume(int level) async {
    try {
      await _channel.invokeMethod('setVolume', {'level': level});
    } catch (_) {}
  }

  /// Get current screen brightness (0.0–1.0).
  Future<double> getBrightness() async {
    try {
      final result = await _channel.invokeMethod<double>('getBrightness');
      return result ?? 0.5;
    } catch (_) {
      return 0.5;
    }
  }

  /// Set screen brightness (0.0–1.0).
  Future<void> setBrightness(double level) async {
    try {
      await _channel.invokeMethod('setBrightness', {'level': level});
    } catch (_) {}
  }

  // ── Battery ─────────────────────────────────────────────────────────────

  /// Get battery level (0–100).
  Future<int> getBatteryLevel() async {
    try {
      final result = await _channel.invokeMethod<int>('getBatteryLevel');
      return result ?? -1;
    } catch (_) {
      return -1;
    }
  }

  /// Get battery status info.
  Future<BatteryInfo> getBatteryInfo() async {
    try {
      final result = await _channel.invokeMethod<Map>('getBatteryInfo');
      if (result == null) return const BatteryInfo(level: -1, isCharging: false);
      return BatteryInfo.fromMap(Map<String, dynamic>.from(result));
    } catch (_) {
      return const BatteryInfo(level: -1, isCharging: false);
    }
  }

  // ── Clipboard ───────────────────────────────────────────────────────────

  /// Read clipboard content.
  Future<String> getClipboard() async {
    try {
      final result = await _channel.invokeMethod<String>('getClipboard');
      return result ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Set clipboard content.
  Future<void> setClipboard(String text) async {
    try {
      await _channel.invokeMethod('setClipboard', {'text': text});
    } catch (_) {}
  }

  // ── Calendar ────────────────────────────────────────────────────────────

  /// Get today's calendar events.
  Future<List<CalendarEvent>> getTodayEvents() async {
    try {
      final result = await _channel.invokeMethod<List>('getTodayEvents');
      if (result == null) return [];
      return result
          .map((e) => CalendarEvent.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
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
    } catch (_) {
      return false;
    }
  }

  // ── Contacts ────────────────────────────────────────────────────────────

  /// Look up a contact by name.
  Future<List<ContactInfo>> lookupContact(String name) async {
    try {
      final result = await _channel.invokeMethod<List>('lookupContact', {
        'name': name,
      });
      if (result == null) return [];
      return result
          .map((e) => ContactInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Notifications ───────────────────────────────────────────────────────

  /// Read recent notifications.
  Future<List<NotificationInfo>> getRecentNotifications({int limit = 20}) async {
    try {
      final result = await _channel.invokeMethod<List>('getRecentNotifications', {
        'limit': limit,
      });
      if (result == null) return [];
      return result
          .map((e) => NotificationInfo.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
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
    } catch (_) {
      return false;
    }
  }

  // ── Media Controls ──────────────────────────────────────────────────────

  /// Play media.
  Future<void> mediaPlay() async {
    try {
      await _channel.invokeMethod('mediaPlay');
    } catch (_) {}
  }

  /// Pause media.
  Future<void> mediaPause() async {
    try {
      await _channel.invokeMethod('mediaPause');
    } catch (_) {}
  }

  /// Next track.
  Future<void> mediaNext() async {
    try {
      await _channel.invokeMethod('mediaNext');
    } catch (_) {}
  }

  /// Previous track.
  Future<void> mediaPrevious() async {
    try {
      await _channel.invokeMethod('mediaPrevious');
    } catch (_) {}
  }

  // ── SMS / Call ──────────────────────────────────────────────────────────

  /// Send an SMS.
  Future<bool> sendSms({required String number, required String body}) async {
    try {
      final result = await _channel.invokeMethod<bool>('sendSms', {
        'number': number,
        'body': body,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Make a phone call.
  Future<bool> makeCall(String number) async {
    try {
      final result = await _channel.invokeMethod<bool>('makeCall', {
        'number': number,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  // ── System Stats ────────────────────────────────────────────────────────

  /// Get RAM usage info.
  Future<Map<String, dynamic>> getRamInfo() async {
    try {
      final result = await _channel.invokeMethod<Map>('getRamInfo');
      return Map<String, dynamic>.from(result ?? {'totalMb': 0, 'usedMb': 0, 'usedPercent': 0.0});
    } catch (_) {
      return {'totalMb': 0, 'usedMb': 0, 'usedPercent': 0.0};
    }
  }

  /// Get storage usage info.
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      final result = await _channel.invokeMethod<Map>('getStorageInfo');
      return Map<String, dynamic>.from(result ?? {'totalGb': 0, 'usedGb': 0.0, 'usedPercent': 0.0});
    } catch (_) {
      return {'totalGb': 0, 'usedGb': 0.0, 'usedPercent': 0.0};
    }
  }

  // ── WiFi Check ──────────────────────────────────────────────────────────

  /// Check WiFi/internet connectivity.
  Future<ConnectivityInfo> getConnectivityInfo() async {
    try {
      final result = await _channel.invokeMethod<Map>('getConnectivityInfo');
      if (result == null) {
        return const ConnectivityInfo(isConnected: false, type: 'unknown');
      }
      return ConnectivityInfo.fromMap(Map<String, dynamic>.from(result));
    } catch (_) {
      return const ConnectivityInfo(isConnected: false, type: 'unknown');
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

class InstalledApp {
  final String packageName;
  final String name;
  final String version;
  final bool isSystemApp;

  const InstalledApp({
    required this.packageName,
    required this.name,
    this.version = '',
    this.isSystemApp = false,
  });

  factory InstalledApp.fromMap(Map<String, dynamic> m) => InstalledApp(
        packageName: m['packageName'] ?? '',
        name: m['name'] ?? '',
        version: m['version'] ?? '',
        isSystemApp: m['isSystemApp'] ?? false,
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

  const ContactInfo({
    required this.name,
    this.phone = '',
    this.email = '',
  });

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

  factory NotificationInfo.fromMap(Map<String, dynamic> m) => NotificationInfo(
        appName: m['appName'] ?? '',
        title: m['title'] ?? '',
        body: m['body'] ?? '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(m['timestamp'] ?? 0),
      );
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
