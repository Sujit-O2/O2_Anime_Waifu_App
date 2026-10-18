import 'package:anime_waifu/core/cache/prefs_cache.dart';

/// Repository that delegates raw disk I/O to [PrefsCache].
/// Separates UI state logic from disk persistence.
class SettingsRepository {
  bool? getBool(String key) => PrefsCache.getBool(key);
  Future<bool> setBool(String key, bool value) => PrefsCache.setBool(key, value);

  String? getString(String key) => PrefsCache.getString(key);
  Future<bool> setString(String key, String value) => PrefsCache.setString(key, value);

  int? getInt(String key) => PrefsCache.getInt(key);
  Future<bool> setInt(String key, int value) => PrefsCache.setInt(key, value);

  double? getDouble(String key) => PrefsCache.getDouble(key);
  Future<bool> setDouble(String key, double value) => PrefsCache.setDouble(key, value);

  List<String>? getStringList(String key) => PrefsCache.getStringList(key);
  Future<bool> setStringList(String key, List<String> value) => PrefsCache.setStringList(key, value);

  Future<bool> remove(String key) => PrefsCache.remove(key);
}
