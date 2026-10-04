/// AM11 — Local draft persistence for recovery on app restart.
///
/// Thin SharedPreferences wrapper keyed per screen/field. Callers debounce
/// writes via [Debouncer] and restore in `initState`.
library;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/app_ui_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class DraftStore {
  static const String _prefix = 'draft_v1_';
  static const String _tag = 'DraftStore';

  static String _key(String scope) => '$_prefix$scope';

  /// Load a saved draft for [scope], or null when absent.
  static Future<String?> load(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_key(scope));
    } catch (e, st) {
      AppLogger.warn(_tag, 'load($scope) failed: $e', e, st);
      return null;
    }
  }

  /// Save [text] (empty text clears the entry).
  static Future<void> save(String scope, String text) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _key(scope);
      final clipped = text.length > AppLimits.draftMaxChars
          ? text.substring(0, AppLimits.draftMaxChars)
          : text;
      if (clipped.isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, clipped);
      }
    } catch (e, st) {
      AppLogger.warn(_tag, 'save($scope) failed: $e', e, st);
    }
  }

  static Future<void> clear(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(scope));
    } catch (e, st) {
      AppLogger.warn(_tag, 'clear($scope) failed: $e', e, st);
    }
  }
}
