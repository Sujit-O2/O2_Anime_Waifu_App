import 'package:shared_preferences/shared_preferences.dart';

/// Cached SharedPreferences singleton — avoids repeated disk reads.
/// Call [PrefsCache.instance] once, then reuse everywhere.
class PrefsCache {
  PrefsCache._();

  static SharedPreferences? _prefs;

  static SharedPreferences get instance {
    if (_prefs == null) {
      throw StateError(
        'PrefsCache not initialized — call PrefsCache.ensureInitialized() first',
      );
    }
    return _prefs!;
  }

  static Future<SharedPreferences> ensureInitialized() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  static void reset() {
    _prefs = null;
  }

  static bool? getBool(String key) => _prefs?.getBool(key);
  static int? getInt(String key) => _prefs?.getInt(key);
  static double? getDouble(String key) => _prefs?.getDouble(key);
  static String? getString(String key) => _prefs?.getString(key);
  static List<String>? getStringList(String key) => _prefs?.getStringList(key);

  static Future<bool> setBool(String key, bool value) async {
    return _prefs != null ? _prefs!.setBool(key, value) : false;
  }

  static Future<bool> setInt(String key, int value) async {
    return _prefs != null ? _prefs!.setInt(key, value) : false;
  }

  static Future<bool> setDouble(String key, double value) async {
    return _prefs != null ? _prefs!.setDouble(key, value) : false;
  }

  static Future<bool> setString(String key, String value) async {
    return _prefs != null ? _prefs!.setString(key, value) : false;
  }

  static Future<bool> setStringList(String key, List<String> value) async {
    return _prefs != null ? _prefs!.setStringList(key, value) : false;
  }

  static Future<bool> remove(String key) async {
    return _prefs != null ? _prefs!.remove(key) : false;
  }

  /// Returns a stable per-device anonymous ID. Generated once, stored in prefs.
  static String get anonymousDeviceId {
    const key = 'anonymous_device_id_v1';
    var id = _prefs?.getString(key);
    if (id == null || id.isEmpty) {
      id =
          'device_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
      _prefs?.setString(key, id);
    }
    return id;
  }
}
