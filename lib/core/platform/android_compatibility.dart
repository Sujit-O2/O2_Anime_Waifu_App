// C73 — Android version & device compatibility.
//
// Provides a single source of truth for the device's SDK version so
// feature gates elsewhere in the app don't scatter Platform.version checks.

library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'AndroidCompatibility';
const MethodChannel _channel = MethodChannel('anime_waifu/platform_info');

// ---------------------------------------------------------------------------
// AndroidCompatibility singleton
// ---------------------------------------------------------------------------

/// C73 — Centralised Android SDK version queries.
///
/// Call [init] once during app bootstrap. All boolean getters are then
/// synchronous.
class AndroidCompatibility {
  AndroidCompatibility._();
  static final AndroidCompatibility instance = AndroidCompatibility._();

  int _sdkVersion = 0;
  bool _initialised = false;

  // ─── Initialisation ──────────────────────────────────────────────────────

  /// Reads the SDK version via the `anime_waifu/platform_info` method channel.
  ///
  /// Falls back to 0 if the channel is unavailable (e.g. on iOS or Web).
  Future<void> init() async {
    if (_initialised) return;

    if (kIsWeb) {
      _sdkVersion = 0;
      _initialised = true;
      return;
    }

    try {
      final version =
          await _channel.invokeMethod<int>('getAndroidSdkVersion');
      _sdkVersion = version ?? 0;
      AppLogger.info(_tag, 'Android SDK version: $_sdkVersion');
    } on Exception catch (e) {
      AppLogger.warn(_tag, 'getAndroidSdkVersion unavailable: $e');
      _sdkVersion = 0;
    }

    _initialised = true;
  }

  // ─── Properties ──────────────────────────────────────────────────────────

  /// The cached Android SDK version integer (e.g. 33 for Android 13).
  ///
  /// Returns 0 on non-Android or before [init] completes.
  int get sdkVersion => _sdkVersion;

  /// Android 12+ (SDK ≥ 31 — SCHEDULE_EXACT_ALARM required).
  bool get isAndroid12Plus => _sdkVersion >= 31;

  /// Android 13+ (SDK ≥ 33 — POST_NOTIFICATIONS, predictive back).
  bool get isAndroid13Plus => _sdkVersion >= 33;

  /// Android 14+ (SDK ≥ 34 — photos/video permissions split).
  bool get isAndroid14Plus => _sdkVersion >= 34;

  /// On SDK ≥ 31 the `SCHEDULE_EXACT_ALARM` permission must be explicitly
  /// granted by the user before exact alarms can be scheduled.
  bool get supportsExactAlarms => isAndroid12Plus;

  /// On SDK ≥ 33 the system supports the predictive back gesture.
  bool get supportsPredictiveBack => isAndroid13Plus;

  /// On SDK ≥ 33 `POST_NOTIFICATIONS` must be requested at runtime before
  /// the app can show any notifications.
  bool get supportsNotificationPermission => isAndroid13Plus;

  // ─── Debug helpers ────────────────────────────────────────────────────────

  @override
  String toString() =>
      'AndroidCompatibility('
      'sdk=$_sdkVersion, '
      'A12+=$isAndroid12Plus, '
      'A13+=$isAndroid13Plus, '
      'A14+=$isAndroid14Plus'
      ')';
}
