import 'package:flutter/foundation.dart';

/// Centralized Feature Toggle Service
/// Handles feature flags for rolling out new capabilities gracefully.
/// Future: Integrate with Firebase Remote Config
class FeatureToggleService {
  static final FeatureToggleService instance = FeatureToggleService._internal();

  FeatureToggleService._internal();

  // Master switches
  bool get enableTrueBackgroundProactive => true;
  bool get enableWebRtcVoiceCalling => false; // Wait for stable STT
  bool get enableGroqImageUnderstanding => true;
  bool get enableGodMode => kDebugMode;
  bool get enableMemoryCompression => true;

  // UI Toggles
  bool get showDebugOverlays => kDebugMode;
  bool get enablePremiumAnimations => true;

  Future<void> initialize() async {
    // In the future, fetch remote config here
    // await // TODO(Architecture): Migrate FirebaseRemoteConfig.instance to DI
FirebaseRemoteConfig.instance.fetchAndActivate();
  }
}
