// AI2: Centralized MethodChannel mock setup for the test suite.
//
// Usage:
//   import 'package:anime_waifu_test/utils/method_channel_mocks.dart';
//
//   void main() {
//     setUp(MethodChannelMocks.setUp);
//     tearDown(MethodChannelMocks.tearDown);
//     ...
//   }
//
// This file wires up TestDefaultBinaryMessengerBinding handlers for every
// platform channel that would otherwise throw MissingPluginException in the
// headless test environment.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registers test-safe no-op / stub handlers for all platform channels used
/// by the app, so unit/widget tests don't crash with MissingPluginException.
class MethodChannelMocks {
  MethodChannelMocks._();

  // ── channel names ──────────────────────────────────────────────────────────
  static const String _flutterLocalNotifications =
      'dexterous.com/flutter/local_notifications';
  static const String _permissionHandler = 'flutter.baseflow.com/permissions/methods';
  static const String _flutterSecureStorage = 'plugins.it_nomads.com/flutter_secure_storage';
  static const String _pathProvider = 'plugins.flutter.io/path_provider';
  static const String _packageInfo = 'dev.fluttercommunity.plus/package_info';
  static const String _sharedPreferences = 'plugins.flutter.io/shared_preferences';
  static const String _sensors = 'dev.fluttercommunity.plus/sensors/accelerometer';
  static const String _assistantMode = 'anime_waifu/assistant_mode';

  // In-memory store used by the secure-storage mock so callers can assert on
  // written values.
  static final Map<String, String> _secureStorageStore = {};

  // ── public API ─────────────────────────────────────────────────────────────

  /// Call this in [setUp] (or [setUpAll]) to activate all channel mocks.
  static void setUp() {
    _mockFlutterLocalNotifications();
    _mockPermissionHandler();
    _mockFlutterSecureStorage();
    _mockPathProvider();
    _mockPackageInfo();
    _mockSharedPreferences();
    _mockAssistantMode();
  }

  /// Call this in [tearDown] to restore real handlers and clear state.
  static void tearDown() {
    _secureStorageStore.clear();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in [
      _flutterLocalNotifications,
      _permissionHandler,
      _flutterSecureStorage,
      _pathProvider,
      _packageInfo,
      _sharedPreferences,
      _sensors,
      _assistantMode,
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(ch),
        null,
      );
    }
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  /// Reads back a value stored by the fake [flutter_secure_storage] mock.
  static String? readSecureStore(String key) => _secureStorageStore[key];

  // ── private mock registrations ─────────────────────────────────────────────

  static void _mockFlutterLocalNotifications() {
    _setHandler(_flutterLocalNotifications, (call) async {
      switch (call.method) {
        case 'initialize':
        case 'show':
        case 'cancel':
        case 'cancelAll':
        case 'pendingNotificationRequests':
          return null;
        case 'getNotificationAppLaunchDetails':
          return <String, dynamic>{'notificationLaunchedApp': false};
        default:
          return null;
      }
    });
  }

  static void _mockPermissionHandler() {
    _setHandler(_permissionHandler, (call) async {
      switch (call.method) {
        case 'checkPermissionStatus':
          // Return "granted" (value 1) for every permission in tests.
          return 1;
        case 'requestPermissions':
          final permissions = call.arguments as List<dynamic>;
          return {for (final p in permissions) p: 1};
        case 'shouldShowRequestPermissionRationale':
          return false;
        case 'openAppSettings':
          return true;
        default:
          return null;
      }
    });
  }

  static void _mockFlutterSecureStorage() {
    _setHandler(_flutterSecureStorage, (call) async {
      final args = call.arguments as Map<dynamic, dynamic>?;
      final key = args?['key'] as String? ?? '';
      switch (call.method) {
        case 'write':
          _secureStorageStore[key] = args?['value'] as String? ?? '';
          return null;
        case 'read':
          return _secureStorageStore[key];
        case 'readAll':
          return Map<String, String>.from(_secureStorageStore);
        case 'delete':
          _secureStorageStore.remove(key);
          return null;
        case 'deleteAll':
          _secureStorageStore.clear();
          return null;
        case 'containsKey':
          return _secureStorageStore.containsKey(key);
        default:
          return null;
      }
    });
  }

  static void _mockPathProvider() {
    _setHandler(_pathProvider, (call) async {
      switch (call.method) {
        case 'getTemporaryDirectory':
          return '/tmp';
        case 'getApplicationDocumentsDirectory':
          return '/tmp/docs';
        case 'getApplicationSupportDirectory':
          return '/tmp/support';
        default:
          return '/tmp';
      }
    });
  }

  static void _mockPackageInfo() {
    _setHandler(_packageInfo, (call) async {
      return <String, dynamic>{
        'appName': 'O2 Waifu Test',
        'packageName': 'com.test.anime_waifu',
        'version': '1.0.0',
        'buildNumber': '1',
        'buildSignature': '',
        'installerStore': null,
      };
    });
  }

  static void _mockSharedPreferences() {
    _setHandler(_sharedPreferences, (call) async {
      if (call.method == 'getAll') return <String, dynamic>{};
      if (call.method == 'setBool' ||
          call.method == 'setDouble' ||
          call.method == 'setInt' ||
          call.method == 'setString' ||
          call.method == 'setStringList' ||
          call.method == 'remove' ||
          call.method == 'clear') return true;
      return null;
    });
  }

  static void _mockAssistantMode() {
    _setHandler(_assistantMode, (call) async {
      switch (call.method) {
        case 'openAppByName':
          return 'com.test.mock';
        case 'switchLauncherIcon':
        case 'setLauncherAppName':
          return true;
        case 'getActiveLauncherIcon':
          return 'zero_two';
        default:
          return null;
      }
    });
  }

  static void _setHandler(
    String channelName,
    Future<dynamic> Function(MethodCall) handler,
  ) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(channelName), handler);
  }
}
