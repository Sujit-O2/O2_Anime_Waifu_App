import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';

/// ─────────────────────────────────────────────────────────────
/// LauncherIconService — switches the home screen launcher icon
/// and app label per waifu via platform channel.
///
/// Android only: uses activity-aliases + PackageManager.
/// iOS: not supported at runtime (Apple restriction).
/// ─────────────────────────────────────────────────────────────
class LauncherIconService {
  const LauncherIconService._();

  static const _channel = MethodChannel('anime_waifu/assistant_mode');

  /// Switch the launcher icon to the given waifu id.
  /// Returns true on success (Android only).
  static Future<bool> switchIcon(String waifuId) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'switchLauncherIcon',
        {'waifuId': waifuId},
      );
      return result ?? false;
    } catch (_, st) {
      return false;
    }
  }

  /// Get the currently active launcher icon waifu id.
  static Future<String> getActiveIcon() async {
    try {
      final result = await _channel.invokeMethod<String>(
        'getActiveLauncherIcon',
      );
      return result ?? 'zero_two';
    } catch (_, st) {
      return 'zero_two';
    }
  }

  /// Change the app label shown under the launcher icon.
  /// Android only — some launchers cache the label.
  static Future<bool> setAppName(String name) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setLauncherAppName',
        {'name': name},
      );
      return result ?? false;
    } catch (_, st) {
      return false;
    }
  }
}
