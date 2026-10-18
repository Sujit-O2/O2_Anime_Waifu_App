// lib/utils/shared_prefs_cache.dart
// AC7 — In-memory cache layer over SharedPreferences.
//
// Hot values are cached in a Dart [Map] so repeated reads inside tight
// loops never hit the disk.  The cache is invalidated on every write and
// can be cleared manually.
//
// Usage:
//   await PrefsCache.instance.init();
//   final theme = PrefsCache.instance.getInt(PrefsKeys.appThemeIndex) ?? 0;
//   await PrefsCache.instance.setInt(PrefsKeys.appThemeIndex, 3);

import 'package:shared_preferences/shared_preferences.dart';
import 'app_logger.dart';

const String _tag = 'PrefsCache';

/// Singleton in-memory cache over [SharedPreferences].
///
/// Call [init] once during app bootstrap before accessing any values.
class PrefsCache {
  PrefsCache._();

  static final PrefsCache instance = PrefsCache._();

  SharedPreferences? _prefs;
  final Map<String, Object?> _cache = {};

  bool get isInitialized => _prefs != null;

  /// Initialises the underlying [SharedPreferences] and warms the cache.
  ///
  /// Safe to call multiple times — subsequent calls are no-ops.
  Future<void> init() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    AppLogger.debug(_tag, 'Initialised SharedPreferences cache');
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'PrefsCache.init() must be called before use');
    return _prefs!;
  }

  // ─── Typed getters ────────────────────────────────────────────────────────

  /// Returns the cached [String] for [key], reading from disk on cache miss.
  String? getString(String key) {
    if (_cache.containsKey(key)) return _cache[key] as String?;
    final v = _p.getString(key);
    _cache[key] = v;
    return v;
  }

  /// Returns the cached [int] for [key], reading from disk on cache miss.
  int? getInt(String key) {
    if (_cache.containsKey(key)) return _cache[key] as int?;
    final v = _p.getInt(key);
    _cache[key] = v;
    return v;
  }

  /// Returns the cached [double] for [key], reading from disk on cache miss.
  double? getDouble(String key) {
    if (_cache.containsKey(key)) return _cache[key] as double?;
    final v = _p.getDouble(key);
    _cache[key] = v;
    return v;
  }

  /// Returns the cached [bool] for [key], reading from disk on cache miss.
  bool? getBool(String key) {
    if (_cache.containsKey(key)) return _cache[key] as bool?;
    final v = _p.getBool(key);
    _cache[key] = v;
    return v;
  }

  /// Returns the cached [List<String>] for [key].
  List<String>? getStringList(String key) {
    if (_cache.containsKey(key)) return _cache[key] as List<String>?;
    final v = _p.getStringList(key);
    _cache[key] = v;
    return v;
  }

  // ─── Typed setters ────────────────────────────────────────────────────────

  Future<bool> setString(String key, String value) async {
    _cache[key] = value;
    return _p.setString(key, value);
  }

  Future<bool> setInt(String key, int value) async {
    _cache[key] = value;
    return _p.setInt(key, value);
  }

  Future<bool> setDouble(String key, double value) async {
    _cache[key] = value;
    return _p.setDouble(key, value);
  }

  Future<bool> setBool(String key, bool value) async {
    _cache[key] = value;
    return _p.setBool(key, value);
  }

  Future<bool> setStringList(String key, List<String> value) async {
    _cache[key] = value;
    return _p.setStringList(key, value);
  }

  // ─── Removal / clearing ───────────────────────────────────────────────────

  Future<bool> remove(String key) async {
    _cache.remove(key);
    return _p.remove(key);
  }

  Future<bool> clear() async {
    _cache.clear();
    return _p.clear();
  }

  /// Invalidates the in-memory cache entry for [key] without touching disk.
  ///
  /// The next read for this key will go to disk and re-warm the cache.
  void invalidate(String key) => _cache.remove(key);

  /// Clears the in-memory cache without touching disk.
  void invalidateAll() => _cache.clear();

  /// Returns [true] if the key exists on disk.
  bool containsKey(String key) => _p.containsKey(key);
}
