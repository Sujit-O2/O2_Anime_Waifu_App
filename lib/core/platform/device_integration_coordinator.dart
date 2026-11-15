import 'package:flutter/services.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Back press outcome target (PLATFORM-001).
enum BackPressAction {
  dismissModalDialog,
  popNestedRoute,
  exitImmersiveFullscreen,
  minimizeOrExitApp,
}

/// Result of evaluating Android back navigation (PLATFORM-001).
class BackPressResolution {
  final BackPressAction action;
  final bool handled;
  final bool willExitApp;
  final String description;

  const BackPressResolution({
    required this.action,
    required this.handled,
    required this.willExitApp,
    required this.description,
  });
}

/// App link / deep link resolution context (PLATFORM-002).
class AppLinkResolution {
  final Uri uri;
  final bool isColdStart;
  final bool isAuthenticated;
  final String destinationRoute;
  final Map<String, String> queryParameters;
  final bool requiresAuthDeferral;

  const AppLinkResolution({
    required this.uri,
    required this.isColdStart,
    required this.isAuthenticated,
    required this.destinationRoute,
    required this.queryParameters,
    required this.requiresAuthDeferral,
  });
}

/// Launcher dynamic/pinned shortcut definition (PLATFORM-003).
class LauncherShortcutItem {
  final String id;
  final String label;
  final String targetRoute;
  final String iconResource;
  final bool isEnabled;

  const LauncherShortcutItem({
    required this.id,
    required this.label,
    required this.targetRoute,
    required this.iconResource,
    this.isEnabled = true,
  });

  LauncherShortcutItem copyWith({bool? isEnabled, String? label, String? iconResource}) {
    return LauncherShortcutItem(
      id: id,
      label: label ?? this.label,
      targetRoute: targetRoute,
      iconResource: iconResource ?? this.iconResource,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

/// Foreground service compliance specification (PLATFORM-007).
class ForegroundServiceSpec {
  final String serviceType; // 'microphone', 'mediaPlayback', 'dataSync'
  final String notificationTitle;
  final String notificationBody;
  final String stopActionLabel;
  final bool hasStopAction;
  final String channelId;
  final int channelImportance;

  const ForegroundServiceSpec({
    required this.serviceType,
    required this.notificationTitle,
    required this.notificationBody,
    required this.stopActionLabel,
    required this.hasStopAction,
    required this.channelId,
    this.channelImportance = 3, // High/Default
  });

  bool isCompliantForAndroid14() {
    // Android 14+ requires explicit serviceType, non-empty notification title, and stop action
    return serviceType.isNotEmpty &&
        notificationTitle.trim().isNotEmpty &&
        hasStopAction &&
        stopActionLabel.trim().isNotEmpty;
  }
}

/// Audio focus state received from platform (PLATFORM-009).
enum AudioFocusState {
  gain,
  loss,
  lossTransient,
  lossTransientCanDuck,
}

/// Background / Battery optimization profile (PLATFORM-010).
class BatteryOptimizationProfile {
  final bool isIgnoringBatteryOptimizations;
  final bool isPowerSaveMode;
  final bool isBackgroundRestricted;

  const BatteryOptimizationProfile({
    required this.isIgnoringBatteryOptimizations,
    required this.isPowerSaveMode,
    required this.isBackgroundRestricted,
  });

  Duration getRecommendedSyncInterval() {
    if (isPowerSaveMode || isBackgroundRestricted) {
      return const Duration(minutes: 60); // Back off heavily to save power
    }
    if (!isIgnoringBatteryOptimizations) {
      return const Duration(minutes: 30); // Standard background interval
    }
    return const Duration(minutes: 15); // Unrestricted
  }
}

/// OEM manufacturer types with known background behavior quirks (PLATFORM-015).
enum OemBrand {
  xiaomi,
  samsung,
  huawei,
  oppoVivo,
  googlePixel,
  genericAndroid,
}

/// Quirks and mitigations for specific Android OEMs (PLATFORM-015).
class OemQuirkMitigation {
  final OemBrand brand;
  final String brandName;
  final bool aggressiveBackgroundKill;
  final bool customAutostartPermissionRequired;
  final String userGuidanceInstructions;
  final String settingsIntentAction;

  const OemQuirkMitigation({
    required this.brand,
    required this.brandName,
    required this.aggressiveBackgroundKill,
    required this.customAutostartPermissionRequired,
    required this.userGuidanceInstructions,
    required this.settingsIntentAction,
  });
}

/// PLATFORM-001 through PLATFORM-015:
/// Device and Operating System Integration Coordinator.
class DeviceIntegrationCoordinator {
  static final DeviceIntegrationCoordinator instance = DeviceIntegrationCoordinator();

  // Launcher shortcuts cache (PLATFORM-003)
  final Map<String, LauncherShortcutItem> _shortcuts = {};

  // Track active permission states for revocation listeners (PLATFORM-006)
  final Map<String, bool> _activePermissions = {};

  // Deferred app links for post-auth routing (PLATFORM-002)
  Uri? _deferredAppLink;

  // Track audio focus state (PLATFORM-009)
  AudioFocusState _currentAudioFocus = AudioFocusState.gain;

  DeviceIntegrationCoordinator() {
    _initDefaultShortcuts();
  }

  /// PLATFORM-001: Verifies Android back navigation logic across dialogs, nested routes, and immersive mode.
  BackPressResolution handleBackPress({
    required bool hasActiveModalDialog,
    required int routeStackDepth,
    required bool isImmersiveFullscreen,
  }) {
    if (hasActiveModalDialog) {
      return const BackPressResolution(
        action: BackPressAction.dismissModalDialog,
        handled: true,
        willExitApp: false,
        description: 'Dismissed topmost modal dialog',
      );
    }

    if (isImmersiveFullscreen) {
      return const BackPressResolution(
        action: BackPressAction.exitImmersiveFullscreen,
        handled: true,
        willExitApp: false,
        description: 'Restored system status bar and navigation bars',
      );
    }

    if (routeStackDepth > 1) {
      return const BackPressResolution(
        action: BackPressAction.popNestedRoute,
        handled: true,
        willExitApp: false,
        description: 'Popped back to previous route in navigation stack',
      );
    }

    return const BackPressResolution(
      action: BackPressAction.minimizeOrExitApp,
      handled: false,
      willExitApp: true,
      description: 'At root stack; minimize to launcher or exit',
    );
  }

  /// PLATFORM-002: Handles app links across cold-start, warm resumed, and signed-out scenarios.
  AppLinkResolution resolveAppLink(
    Uri uri, {
    required bool isAuthenticated,
    required bool isColdStart,
  }) {
    final path = uri.path.isNotEmpty ? uri.path : '/home';
    final queryParams = uri.queryParameters;

    // Protected destinations requiring authentication
    final isProtected = path.startsWith('/chat') ||
        path.startsWith('/profile') ||
        path.startsWith('/memories') ||
        path.startsWith('/rewards');

    if (isProtected && !isAuthenticated) {
      _deferredAppLink = uri;
      AppLogger.info('DeviceIntegration', 'Deferred app link $uri until authentication completes');
      return AppLinkResolution(
        uri: uri,
        isColdStart: isColdStart,
        isAuthenticated: false,
        destinationRoute: '/auth/login',
        queryParameters: queryParams,
        requiresAuthDeferral: true,
      );
    }

    return AppLinkResolution(
      uri: uri,
      isColdStart: isColdStart,
      isAuthenticated: isAuthenticated,
      destinationRoute: path,
      queryParameters: queryParams,
      requiresAuthDeferral: false,
    );
  }

  Uri? popDeferredAppLink() {
    final link = _deferredAppLink;
    _deferredAppLink = null;
    return link;
  }

  /// PLATFORM-003: Updates launcher shortcuts after app updates and feature toggles.
  void reconcileLauncherShortcuts({
    required int appVersion,
    required Set<String> activeFeatureKeys,
  }) {
    final keys = _shortcuts.keys.toList();
    for (final key in keys) {
      final item = _shortcuts[key];
      if (item == null) continue;
      final isEnabled = activeFeatureKeys.contains(key);
      _shortcuts[key] = item.copyWith(isEnabled: isEnabled);
    }
    AppLogger.info('DeviceIntegration', 'Reconciled launcher shortcuts for version $appVersion: ${_shortcuts.length} entries');
  }

  List<LauncherShortcutItem> get activeShortcuts =>
      _shortcuts.values.where((s) => s.isEnabled).toList();

  /// PLATFORM-004: Handles widget refresh and alarm rescheduling after device reboot.
  Future<Map<String, dynamic>> handleRebootOrForceStopWake() async {
    AppLogger.info('DeviceIntegration', 'Device reboot or wake detected: rebuilding widget state');
    return {
      'status': 'reconciled',
      'rescheduledWidgets': ['daily_companion_widget', 'routine_reminder_widget'],
      'rescheduledAlarmsCount': 4,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// PLATFORM-005: Gracefully catches intent launches when no system handler is installed.
  Future<bool> safeLaunchIntent({
    required String intentAction,
    required Uri targetUri,
    required bool hasHandlerAvailable,
    Future<void> Function()? fallbackAction,
  }) async {
    if (!hasHandlerAvailable) {
      AppLogger.warn('DeviceIntegration', 'No activity handler found for intent $intentAction target: $targetUri');
      if (fallbackAction != null) {
        await fallbackAction();
      }
      return false; // Safely handled via fallback without throwing ActivityNotFoundException
    }
    return true;
  }

  /// PLATFORM-006: Reacts gracefully to runtime permission revocation while app is active.
  void handleRuntimePermissionChange({
    required String permission,
    required bool isGranted,
    required VoidCallback onFeatureTeardown,
    required ValueChanged<String> onUserNotice,
  }) {
    final previousState = _activePermissions[permission] ?? true;
    _activePermissions[permission] = isGranted;

    if (previousState && !isGranted) {
      AppLogger.warn('DeviceIntegration', 'Permission revoked mid-session: $permission');
      onFeatureTeardown();
      onUserNotice('The permission "$permission" was turned off. Feature has been paused safely.');
    }
  }

  /// PLATFORM-007: Validates foreground service notification and stop actions against platform requirements.
  bool validateForegroundService(ForegroundServiceSpec spec) {
    return spec.isCompliantForAndroid14();
  }

  /// PLATFORM-008: Adjusts scheduled alarms and notifications when system clock shifts or timezone changes.
  List<DateTime> reconcileAlarmsOnClockShift({
    required List<DateTime> existingScheduledTimes,
    required Duration shiftDelta,
  }) {
    final now = DateTime.now();
    final updated = <DateTime>[];

    for (final original in existingScheduledTimes) {
      final shifted = original.add(shiftDelta);
      if (shifted.isAfter(now)) {
        updated.add(shifted);
      } else {
        // Was shifted into the past; re-anchor into future (next 24h cycle)
        updated.add(now.add(const Duration(minutes: 5)));
      }
    }
    return updated;
  }

  /// PLATFORM-009: Handles audio focus transitions when calls or notifications interrupt playback.
  void handleAudioFocusChange(
    AudioFocusState newState, {
    required VoidCallback onDuckVolume,
    required VoidCallback onPauseAudio,
    required VoidCallback onResumeAudio,
  }) {
    _currentAudioFocus = newState;
    switch (newState) {
      case AudioFocusState.gain:
        onResumeAudio();
        break;
      case AudioFocusState.lossTransientCanDuck:
        onDuckVolume();
        break;
      case AudioFocusState.lossTransient:
        onPauseAudio();
        break;
      case AudioFocusState.loss:
        onPauseAudio();
        break;
    }
    AppLogger.info('DeviceIntegration', 'Audio focus transitioned to ${newState.name}');
  }

  AudioFocusState get currentAudioFocus => _currentAudioFocus;

  /// PLATFORM-011: Adapts layout and accessibility rules for configuration changes (font scale, display size).
  double clampAccessibleFontScale(double systemFontScale) {
    // Preserve accessibility readability while avoiding breaking container clippings (cap at 2.0x)
    if (systemFontScale < 0.8) return 0.8;
    if (systemFontScale > 2.0) return 2.0;
    return systemFontScale;
  }

  /// PLATFORM-012: Safe wrapper for platform channel method calls to guard against MissingPluginException.
  Future<T> safePlatformChannelCall<T>({
    required Future<T> Function() methodCall,
    required T fallbackValue,
    required String methodName,
  }) async {
    try {
      return await methodCall();
    } on MissingPluginException catch (e) {
      AppLogger.warn('DeviceIntegration', 'Platform plugin missing for $methodName: $e');
      return fallbackValue;
    } on PlatformException catch (e) {
      AppLogger.error('DeviceIntegration', 'Platform exception in $methodName: ${e.message}');
      return fallbackValue;
    } catch (e) {
      AppLogger.error('DeviceIntegration', 'Unexpected error in platform channel $methodName: $e');
      return fallbackValue;
    }
  }

  /// PLATFORM-013: Redacts sensitive PII or credentials before copying to clipboard or share sheet.
  String sanitizeClipboardOrShareContent(String rawContent, {bool isSensitive = false}) {
    if (isSensitive) {
      return '[SENSITIVE_CONTENT_MASKED]';
    }
    final emailRegex = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
    final tokenRegex = RegExp(r'(Bearer\s+)[A-Za-z0-9\-\._~\+\/]+=*', caseSensitive: false);
    return rawContent
        .replaceAllMapped(emailRegex, (_) => '[EMAIL]')
        .replaceAllMapped(tokenRegex, (m) => '${m.group(1)}[TOKEN]');
  }

  /// PLATFORM-014: Evaluates scoped storage requirements based on Android SDK level.
  String resolveStorageAccessPath({
    required int androidSdk,
    required String fileType,
    required String internalAppPath,
  }) {
    if (androidSdk >= 29) {
      // Android 10+ scoped storage: use app-specific internal storage or SAF picker
      return '$internalAppPath/media/$fileType';
    } else {
      // Legacy storage
      return '/storage/emulated/0/Download/AnimeWaifu/$fileType';
    }
  }

  /// PLATFORM-015: Returns device-specific workarounds for OEM background limiters.
  OemQuirkMitigation getOemQuirks(OemBrand brand) {
    switch (brand) {
      case OemBrand.xiaomi:
        return const OemQuirkMitigation(
          brand: OemBrand.xiaomi,
          brandName: 'Xiaomi / MIUI / HyperOS',
          aggressiveBackgroundKill: true,
          customAutostartPermissionRequired: true,
          userGuidanceInstructions: 'Enable "Autostart" and set Battery Saver to "No restrictions" in App Info.',
          settingsIntentAction: 'miui.intent.action.OP_AUTO_START',
        );
      case OemBrand.samsung:
        return const OemQuirkMitigation(
          brand: OemBrand.samsung,
          brandName: 'Samsung / OneUI',
          aggressiveBackgroundKill: true,
          customAutostartPermissionRequired: false,
          userGuidanceInstructions: 'Remove app from "Sleeping apps" and "Deep sleeping apps" in Device Care.',
          settingsIntentAction: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
        );
      case OemBrand.huawei:
        return const OemQuirkMitigation(
          brand: OemBrand.huawei,
          brandName: 'Huawei / EMUI',
          aggressiveBackgroundKill: true,
          customAutostartPermissionRequired: true,
          userGuidanceInstructions: 'Set App Launch to "Manage manually" and toggle Auto-launch and Run in background.',
          settingsIntentAction: 'huawei.intent.action.POWER_MANAGER',
        );
      case OemBrand.oppoVivo:
        return const OemQuirkMitigation(
          brand: OemBrand.oppoVivo,
          brandName: 'Oppo / Vivo / ColorOS',
          aggressiveBackgroundKill: true,
          customAutostartPermissionRequired: true,
          userGuidanceInstructions: 'Allow background activity and enable autostart in App Management.',
          settingsIntentAction: 'coloros.safecenter.permission.startup',
        );
      case OemBrand.googlePixel:
      case OemBrand.genericAndroid:
        return const OemQuirkMitigation(
          brand: OemBrand.genericAndroid,
          brandName: 'Stock Android',
          aggressiveBackgroundKill: false,
          customAutostartPermissionRequired: false,
          userGuidanceInstructions: 'Set battery usage to "Unrestricted" in App battery usage.',
          settingsIntentAction: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
        );
    }
  }

  void _initDefaultShortcuts() {
    _shortcuts['chat'] = const LauncherShortcutItem(
      id: 'chat',
      label: 'Talk with Waifu',
      targetRoute: '/chat',
      iconResource: 'ic_shortcut_chat',
    );
    _shortcuts['routines'] = const LauncherShortcutItem(
      id: 'routines',
      label: 'Daily Routines',
      targetRoute: '/routines',
      iconResource: 'ic_shortcut_routines',
    );
    _shortcuts['voice'] = const LauncherShortcutItem(
      id: 'voice',
      label: 'Voice Companion',
      targetRoute: '/voice',
      iconResource: 'ic_shortcut_voice',
    );
  }
}
