import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatStorageRepository {
  final SharedPreferences _prefs;

  ChatStorageRepository({SharedPreferences? prefs})
    : _prefs = prefs ?? PrefsCache.instance;

  Future<Map<String, dynamic>> loadChatPersistedState() async {
    return {
      'idle_timer_enabled': _prefs.getBool('idle_timer_enabled') ?? true,
      'idle_duration_seconds': _prefs.getInt('idle_duration_seconds') ?? 600,
      'proactive_interval_seconds':
          _prefs.getInt('proactive_interval_seconds') ?? 1800,
      'proactive_enabled': _prefs.getBool('proactive_enabled') ?? true,
      'proactive_random_enabled':
          _prefs.getBool('proactive_random_enabled') ?? true,
      'selected_persona_v1':
          _prefs.getString('selected_persona_v1') ?? 'Default',
      'sleep_mode_enabled_v1': _prefs.getBool('sleep_mode_enabled_v1') ?? false,
    };
  }
}
