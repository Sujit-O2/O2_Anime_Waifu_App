import 'package:flutter/services.dart';

/// FEAT-OS-002 — Live Wallpaper bridge.
///
/// Talks to the native `WaifuWallpaperService` (Kotlin `WallpaperService`)
/// over the `com.animewaifu/live_wallpaper` MethodChannel registered in
/// `MainActivity`. All calls degrade gracefully (return `false`) on
/// non-Android platforms or when the channel is unavailable.
class LiveWallpaperService {
  LiveWallpaperService._();
  static final LiveWallpaperService instance = LiveWallpaperService._();

  static const _channel = MethodChannel('com.animewaifu/live_wallpaper');

  /// Whether the device supports live wallpapers.
  Future<bool> isWallpaperSupported() async {
    try {
      final result = await _channel.invokeMethod<bool>('isWallpaperSupported');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Sets the system wallpaper to the waifu live wallpaper.
  /// Returns `true` if the native side accepted the request.
  Future<bool> setWallpaperToWaifu() async {
    try {
      final result = await _channel.invokeMethod<bool>('setWallpaperToWaifu');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
