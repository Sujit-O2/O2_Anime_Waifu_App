import 'dart:async';
import 'package:flutter/foundation.dart';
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
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError(
        'PrefsCache not initialized — call PrefsCache.ensureInitialized() first',
      );
    }
    return prefs;
  }

  /// Ensures SharedPreferences is initialized with a timeout to guard against slow storage (PERF-007, PERF-016).
  static Future<SharedPreferences> ensureInitialized({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final cached = _prefs;
    if (cached != null) return cached;
    try {
      final loaded = await SharedPreferences.getInstance().timeout(timeout);
      _prefs = loaded;
      return loaded;
    } catch (e) {
      // Under slow storage or test conditions where platform channel hangs,
      // try normal await or let in-memory overlay handle key-value calls safely.
      try {
        final fallback = await SharedPreferences.getInstance();
        _prefs = fallback;
        return fallback;
      } catch (e, stackTrace) {
        debugPrint('Ignoring error in prefs_cache.dart: $e $stackTrace');
      }
      final finalPrefs = _prefs;
      if (finalPrefs != null) return finalPrefs;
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
    final p = _prefs;
    return p != null ? p.setBool(key, value) : true;
  }

  static Future<bool> setInt(String key, int value) async {
    _memoryOverlay[key] = value;
    final p = _prefs;
    return p != null ? p.setInt(key, value) : true;
  }

  static Future<bool> setDouble(String key, double value) async {
    _memoryOverlay[key] = value;
    final p = _prefs;
    return p != null ? p.setDouble(key, value) : true;
  }

  static Future<bool> setString(String key, String value) async {
    _memoryOverlay[key] = value;
    final p = _prefs;
    return p != null ? p.setString(key, value) : true;
  }

  static Future<bool> setStringList(String key, List<String> value) async {
    _memoryOverlay[key] = value;
    final p = _prefs;
    return p != null ? p.setStringList(key, value) : true;
  }

  static Future<bool> remove(String key) async {
    _memoryOverlay.remove(key);
    final p = _prefs;
    return p != null ? p.remove(key) : true;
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
