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
