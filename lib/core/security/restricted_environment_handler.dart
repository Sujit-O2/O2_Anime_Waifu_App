// C75 — Restricted environment behaviour.
//
// Detects Android work profiles and MDM-managed devices, then applies a
// policy that disables features inappropriate for enterprise environments.

library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel, PlatformException;

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'RestrictedEnvironmentHandler';
const MethodChannel _channel = MethodChannel('anime_waifu/platform_info');

// ---------------------------------------------------------------------------
// RestrictedEnvironmentPolicy
// ---------------------------------------------------------------------------

/// Feature keys that the policy may disable.
abstract final class _FeatureKeys {
  static const String voiceRecording = 'voice_recording';
  static const String contactAccess = 'contact_access';
  static const String locationAccess = 'location_access';
  static const String cloudSync = 'cloud_sync';
  static const String aiChatHistory = 'ai_chat_history';
}

/// Maps environment tiers to disabled feature lists.
abstract final class RestrictedEnvironmentPolicy {
  /// Features disabled in Android work profiles (basic enterprise restriction).
  static const List<String> workProfileDisabled = <String>[
    _FeatureKeys.voiceRecording,
    _FeatureKeys.contactAccess,
    _FeatureKeys.locationAccess,
  ];

  /// Features additionally disabled when the device is fully MDM-managed.
  ///
  /// Includes everything in [workProfileDisabled] plus cloud sync and
  /// AI chat history.
  static const List<String> managedDeviceDisabled = <String>[
    _FeatureKeys.voiceRecording,
    _FeatureKeys.contactAccess,
    _FeatureKeys.locationAccess,
    _FeatureKeys.cloudSync,
    _FeatureKeys.aiChatHistory,
  ];
}

// ---------------------------------------------------------------------------
// RestrictedEnvironmentHandler singleton
// ---------------------------------------------------------------------------

/// C75 — Adapts app behaviour for enterprise / restricted Android environments.
///
/// Usage:
/// ```dart
/// await RestrictedEnvironmentHandler.instance.applyPolicy();
/// if (!RestrictedEnvironmentHandler.instance.isFeatureAllowed('voice_recording')) {
///   // skip wake word init
/// }
/// ```
class RestrictedEnvironmentHandler {
  RestrictedEnvironmentHandler._();
  static final RestrictedEnvironmentHandler instance =
      RestrictedEnvironmentHandler._();

  List<String> _restrictedFeatures = <String>[];
  bool _policyApplied = false;

  // ─── Environment detection ───────────────────────────────────────────────

  /// Returns `true` when the app is running inside an Android work profile.
  ///
  /// Invokes `isWorkProfile` on the `anime_waifu/platform_info` channel.
  /// Returns `false` on non-Android or when the channel is unavailable.
  Future<bool> isWorkProfile() async {
    if (kIsWeb) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('isWorkProfile');
      return result ?? false;
    } on PlatformException catch (e) {
      AppLogger.debug(_tag, 'isWorkProfile channel error: ${e.message}');
      return false;
    } catch (e) {
      AppLogger.debug(_tag, 'isWorkProfile unavailable: $e');
      return false;
    }
  }

  /// Returns `true` when the device is under MDM / DevicePolicyManager control.
  ///
  /// Invokes `isManagedDevice` on the `anime_waifu/platform_info` channel.
  /// Returns `false` on non-Android or when the channel is unavailable.
  Future<bool> isManagedDevice() async {
    if (kIsWeb) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('isManagedDevice');
      return result ?? false;
    } on PlatformException catch (e) {
      AppLogger.debug(_tag, 'isManagedDevice channel error: ${e.message}');
      return false;
    } catch (e) {
      AppLogger.debug(_tag, 'isManagedDevice unavailable: $e');
      return false;
    }
  }

  // ─── Feature gate ────────────────────────────────────────────────────────

  /// The list of feature keys that are currently disabled by policy.
  ///
  /// Populated after [applyPolicy] is called.
  List<String> get restrictedFeatures =>
      List.unmodifiable(_restrictedFeatures);

  /// Returns `true` when [featureKey] is allowed in the current environment.
  bool isFeatureAllowed(String featureKey) {
    return !_restrictedFeatures.contains(featureKey);
  }

  // ─── Policy application ──────────────────────────────────────────────────

  /// Detects the current environment and applies the corresponding
  /// restriction policy.
  ///
  /// Call once during app bootstrap. Subsequent calls are idempotent —
  /// use [resetForTesting] in tests to force a re-evaluation.
  Future<void> applyPolicy() async {
    if (_policyApplied) return;

    final managed = await isManagedDevice();
    if (managed) {
      _restrictedFeatures =
          List.of(RestrictedEnvironmentPolicy.managedDeviceDisabled);
      AppLogger.warn(
          _tag, 'Managed device detected — restricted features: $_restrictedFeatures');
      _policyApplied = true;
      return;
    }

    final workProfile = await isWorkProfile();
    if (workProfile) {
      _restrictedFeatures =
          List.of(RestrictedEnvironmentPolicy.workProfileDisabled);
      AppLogger.info(
          _tag, 'Work profile detected — restricted features: $_restrictedFeatures');
      _policyApplied = true;
      return;
    }

    // No restrictions.
    _restrictedFeatures = <String>[];
    AppLogger.debug(_tag, 'Standard environment — no feature restrictions.');
    _policyApplied = true;
  }

  // ─── Testing helper ──────────────────────────────────────────────────────

  /// Resets the applied policy so [applyPolicy] can be called again.
  ///
  /// For use in unit/integration tests only.
  // ignore: avoid_positional_boolean_parameters
  void resetForTesting() {
    _restrictedFeatures = <String>[];
    _policyApplied = false;
  }
}

// ---------------------------------------------------------------------------
// Convenience feature key constants (re-exported for call sites)
// ---------------------------------------------------------------------------

/// Well-known feature keys understood by [RestrictedEnvironmentHandler].
abstract final class RestrictedFeatureKeys {
  static const String voiceRecording = _FeatureKeys.voiceRecording;
  static const String contactAccess = _FeatureKeys.contactAccess;
  static const String locationAccess = _FeatureKeys.locationAccess;
  static const String cloudSync = _FeatureKeys.cloudSync;
  static const String aiChatHistory = _FeatureKeys.aiChatHistory;
}
