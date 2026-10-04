import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/utils/app_logger.dart';

abstract class IUserSettingsRepository {
  String get defaultCity;
  Future<void> setDefaultCity(String city);
}

class UserSettingsRepository implements IUserSettingsRepository {
  static const String _fallbackCity = 'Bhubaneswar';

  @override
  String get defaultCity {
    final envCity = dotenv.env['DEFAULT_CITY']?.trim();
    if (envCity != null && envCity.isNotEmpty) return envCity;
    try {
      final stored = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(PrefsKeys.defaultCityPrefs);
      if (stored != null && stored.trim().isNotEmpty) return stored.trim();
    } catch (e, st) {
      AppLogger.warn(
        'UserSettings',
        'Failed to read default city, using fallback: $e',
      );
    }
    return _fallbackCity;
  }

  @override
  Future<void> setDefaultCity(String city) async {
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(
        PrefsKeys.defaultCityPrefs,
        city.trim(),
      );
    } catch (e, st) {
      AppLogger.warn('UserSettings', 'Failed to persist default city: $e');
    }
  }
}
