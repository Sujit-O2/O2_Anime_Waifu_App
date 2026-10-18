import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

/// Cached SharedPreferences singleton — avoids repeated disk reads.
/// Hardened with in-memory overlay and timeout fallback for slow storage (PERF-007, PERF-016).
class PrefsCache {
  PrefsCache._();

  static SharedPreferences? _prefs;
  static final Map<String, Object> _memoryOverlay = <String, Object>{};

  /// Returns true if SharedPreferences has completed initialization.
  static bool get isInitialized => _prefs != null;

  static SharedPreferences get instance {
    if (_prefs == null) {
      throw StateError(
        'PrefsCache not initialized — call PrefsCache.ensureInitialized() first',
      );
    }
    return _prefs!;
  }

  /// Ensures SharedPreferences is initialized with a timeout to guard against slow storage (PERF-007, PERF-016).
  static Future<SharedPreferences> ensureInitialized({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    if (_prefs != null) return _prefs!;
    try {
      _prefs = await SharedPreferences.getInstance().timeout(timeout);
      return _prefs!;
    } catch (_) {
      // Under slow storage or test conditions where platform channel hangs,
      // try normal await or let in-memory overlay handle key-value calls safely.
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {}
      if (_prefs != null) return _prefs!;
      throw TimeoutException('SharedPreferences failed to initialize within $timeout');
    }
  }

  static void reset() {
    _prefs = null;
    _memoryOverlay.clear();
  }

  static bool? getBool(String key) {
    if (_memoryOverlay.containsKey(key)) {
      final val = _memoryOverlay[key];
      return val is bool ? val : null;
    }
    return _prefs?.getBool(key);
  }

  static int? getInt(String key) {
    if (_memoryOverlay.containsKey(key)) {
      final val = _memoryOverlay[key];
      return val is int ? val : null;
    }
    return _prefs?.getInt(key);
  }

  static double? getDouble(String key) {
    if (_memoryOverlay.containsKey(key)) {
      final val = _memoryOverlay[key];
      return val is double ? val : null;
    }
    return _prefs?.getDouble(key);
  }

  static String? getString(String key) {
    if (_memoryOverlay.containsKey(key)) {
      final val = _memoryOverlay[key];
      return val is String ? val : null;
    }
    return _prefs?.getString(key);
  }

  static List<String>? getStringList(String key) {
    if (_memoryOverlay.containsKey(key)) {
      final val = _memoryOverlay[key];
      return val is List<String> ? val : null;
    }
    return _prefs?.getStringList(key);
  }

  static Future<bool> setBool(String key, bool value) async {
    _memoryOverlay[key] = value;
    return _prefs != null ? _prefs!.setBool(key, value) : true;
  }

  static Future<bool> setInt(String key, int value) async {
    _memoryOverlay[key] = value;
    return _prefs != null ? _prefs!.setInt(key, value) : true;
  }

  static Future<bool> setDouble(String key, double value) async {
    _memoryOverlay[key] = value;
    return _prefs != null ? _prefs!.setDouble(key, value) : true;
  }

  static Future<bool> setString(String key, String value) async {
    _memoryOverlay[key] = value;
    return _prefs != null ? _prefs!.setString(key, value) : true;
  }

  static Future<bool> setStringList(String key, List<String> value) async {
    _memoryOverlay[key] = value;
    return _prefs != null ? _prefs!.setStringList(key, value) : true;
  }

  static Future<bool> remove(String key) async {
    _memoryOverlay.remove(key);
    return _prefs != null ? _prefs!.remove(key) : true;
  }

  /// Returns a stable per-device anonymous ID. Generated once, stored in prefs.
  static String get anonymousDeviceId {
    const key = 'anonymous_device_id_v1';
    var id = getString(key);
    if (id == null || id.isEmpty) {
      id =
          'device_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
      setString(key, id);
    }
    return id;
  }
}
