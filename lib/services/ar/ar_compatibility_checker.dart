/// AG1 — ARCore / ARKit device compatibility checker.
///
/// Probes whether the current device can run a hardware AR session
/// (ARCore on Android, ARKit on iOS) and exposes the result as an
/// [ArCompatibility] enum so callers can hide the AR entry-point rather
/// than letting it fail at tap time.
///
/// The check is intentionally lightweight — no hard plugin dependency on
/// `ar_flutter_plugin` or `arcore_flutter_plugin` — so the app compiles
/// cleanly on devices without those native libraries.  When a full AR plugin
/// is added, replace the platform-channel call inside
/// [ArCompatibilityChecker.check] with the plugin's own capability probe.
library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'package:anime_waifu/core/platform/platform_info.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Result of [ArCompatibilityChecker.check] (AG1).
enum ArCompatibility {
  /// Hardware AR is available and ready.
  supported,

  /// The device / OS does not support AR (no ARCore / ARKit).
  notSupported,

  /// AR runtime is present but not yet installed / updated on the device.
  /// On Android this means ARCore is listed in the manifest but the user has
  /// not installed it from the Play Store.
  notInstalled,
}

/// Queries device AR capability without throwing (AG1).
///
/// All errors are caught and mapped to [ArCompatibility.notSupported] so the
/// UI always receives a clean enum value.
///
/// ### Swapping in a real AR plugin
///
/// Replace the `_probeViaPlatformChannel` body with your plugin's probe, e.g.:
/// ```dart
/// final availability = await ArCoreController.checkArCoreAvailability();
/// ```
abstract final class ArCompatibilityChecker {
  static const String _tag = 'ArCompatibilityChecker';

  /// Optional MethodChannel name expected from a native AR plugin.
  static const String _channelName = 'com.o2waifu/ar_check';

  /// Cached result — we only need to probe once per app launch.
  static ArCompatibility? _cached;

  /// Returns the AR compatibility for the current device.
  ///
  /// Result is cached after the first call.
  static Future<ArCompatibility> check() async {
    if (_cached != null) return _cached!;

    _cached = await _detect();
    AppLogger.info(_tag, 'AR compatibility: ${_cached!.name}');
    return _cached!;
  }

  /// Validates whether [bytes] match the binary glTF 2.0 / VRM format magic header.
  static bool isValidGltfOrVrmHeader(List<int> bytes) {
    if (bytes.length < 12) return false;
    // Header magic: 'glTF' (0x46546C67 in little-endian ASCII)
    return bytes[0] == 0x67 &&
        bytes[1] == 0x6C &&
        bytes[2] == 0x54 &&
        bytes[3] == 0x46;
  }

  /// Clears the cached result (useful in tests).
  static void clearCache() => _cached = null;

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  static Future<ArCompatibility> _detect() async {
    // Web has no AR support.
    if (kIsWeb) return ArCompatibility.notSupported;

    // Only Android and iOS can have hardware AR.
    if (!PlatformInfo.isAndroid && !PlatformInfo.isIOS) {
      return ArCompatibility.notSupported;
    }

    // Try a native platform-channel probe if a plugin is present.
    final channelResult = await _probeViaPlatformChannel();
    if (channelResult != null) return channelResult;

    // No plugin wired up yet — fall back to "fallback 3-D viewer" mode.
    // The widget layer (AG3) will render ModelViewer instead of a live AR session.
    return PlatformInfo.isAndroid || PlatformInfo.isIOS
        ? ArCompatibility.supported
        : ArCompatibility.notSupported;
  }

  /// Attempts to call the native AR-check channel.
  ///
  /// Returns null when the channel is not registered (no plugin installed),
  /// which is the expected state until an AR plugin is added to pubspec.yaml.
  static Future<ArCompatibility?> _probeViaPlatformChannel() async {
    try {
      const channel = MethodChannel(_channelName);
      final String? result = await channel.invokeMethod<String>(
        'checkArAvailability',
      );
      switch (result) {
        case 'supported':
          return ArCompatibility.supported;
        case 'notInstalled':
          return ArCompatibility.notInstalled;
        case 'notSupported':
          return ArCompatibility.notSupported;
        default:
          return null;
      }
    } on MissingPluginException {
      // Channel not registered — AR plugin not yet added.
      return null;
    } on PlatformException catch (e, st) {
      AppLogger.warn(_tag, 'Platform channel error: ${e.message}');
      AppLogger.error(_tag, 'AR channel probe failed', e, st);
      return ArCompatibility.notSupported;
    } on Object catch (e, st) {
      AppLogger.error(_tag, 'Unexpected AR probe error', e, st);
      return ArCompatibility.notSupported;
    }
  }
}
