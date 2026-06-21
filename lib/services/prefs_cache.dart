import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

class PrefsCache {
  static PrefsCache? _instance;
  static PrefsCache get instance {
    _instance ??= PrefsCache._();
    return _instance!;
  }

  PrefsCache._();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('PrefsCache not initialized. Call await PrefsCache.instance.init() first.');
    }
    return _prefs!;
  }

  // Convenience getters
  String? getString(String key) => _prefs?.getString(key);
  int? getInt(String key) => _prefs?.getInt(key);
  double? getDouble(String key) => _prefs?.getDouble(key);
  bool? getBool(String key) => _prefs?.getBool(key);
  List<String>? getStringList(String key) => _prefs?.getStringList(key);

  Future<bool> setString(String key, String value) => prefs.setString(key, value);
  Future<bool> setInt(String key, int value) => prefs.setInt(key, value);
  Future<bool> setDouble(String key, double value) => prefs.setDouble(key, value);
  Future<bool> setBool(String key, bool value) => prefs.setBool(key, value);
  Future<bool> setStringList(String key, List<String> value) => prefs.setStringList(key, value);
  Future<bool> remove(String key) => prefs.remove(key);
}
