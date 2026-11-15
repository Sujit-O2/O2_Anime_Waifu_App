import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';

/// FEAT-SEC-004 — Biometric App Lock & Privacy Blur.
///
/// Canonical service behind the app lock. The in-shell lock UI lives in
/// `lib/widgets/app_lock_wrapper.dart` (it already challenges on lifecycle
/// resume); this service owns the persisted lock state, the biometric
/// prompt, and the PIN fallback so any screen can drive the same policy.
///
/// Keys reuse the existing [PrefsKeys.appLock*] entries so the wrapper, the
/// settings toggle, and this service never drift apart.
///
/// Privacy blur in the Android recent-apps switcher needs the native
/// `FLAG_SECURE` window flag. No platform channel exists in the repo yet,
/// so this feature ships an in-app [PrivacyBlurOverlay] (see
/// `lib/widgets/app_lock_screen.dart`) and the native flag is a documented
/// follow-up (add a `MethodChannel` in `MainActivity` calling
/// `window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)`).
abstract final class AppLockPolicy {
  /// Lock (conceal content) when the app goes to the background.
  static bool shouldLockOnPause({
    required bool enabled,
    required bool authenticated,
  }) =>
      enabled && authenticated;

  /// Challenge with biometrics/PIN when the app comes to the foreground.
  static bool shouldChallengeOnResume({
    required bool enabled,
    required bool authenticated,
  }) =>
      enabled && !authenticated;

  /// SHA-256 of a PIN — the same scheme the wrapper has always used.
  static String hashPin(String pin) =>
      sha256.convert(utf8.encode(pin)).toString();

  static bool verifyPin({
    required String pin,
    required String storedHash,
  }) =>
      pin.isNotEmpty &&
      storedHash.isNotEmpty &&
      hashPin(pin) == storedHash;
}

/// Injectable biometric prompt — production uses [LocalAuthentication],
/// tests substitute a fake via [AppLockService.authenticatorOverride].
typedef BiometricAuthenticator =
    Future<bool> Function({required String localizedReason});

class AppLockService {
  AppLockService._();
  static final AppLockService instance = AppLockService._();

  /// Persisted "content is currently concealed" flag (survives restarts).
  static const String lockedKey = 'app_lock_locked';

  /// Test seam: replace the platform biometric prompt.
  BiometricAuthenticator? authenticatorOverride;

  bool get isEnabled => PrefsCache.getBool(PrefsKeys.appLockEnabled) ?? false;

  bool get isLocked => PrefsCache.getBool(lockedKey) ?? false;

  Future<void> setEnabled(bool enabled) =>
      PrefsCache.setBool(PrefsKeys.appLockEnabled, enabled);

  Future<void> markLocked() => PrefsCache.setBool(lockedKey, true);

  Future<void> markUnlocked() => PrefsCache.setBool(lockedKey, false);

  /// Runs the platform biometric/device-credential prompt.
  Future<bool> authenticate({required String localizedReason}) async {
    final override = authenticatorOverride;
    if (override != null) return override(localizedReason: localizedReason);
    try {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) return false;
      return await auth.authenticate(localizedReason: localizedReason);
    } catch (_) {
      return false;
    }
  }

  /// Enables the lock only after a successful biometric challenge.
  Future<bool> enableWithBiometrics({
    String localizedReason = 'Authenticate to enable App Lock',
  }) async {
    final ok = await authenticate(localizedReason: localizedReason);
    if (!ok) return false;
    await setEnabled(true);
    await markLocked();
    return true;
  }

  /// Disables the lock and clears the PIN fallback + concealed flag.
  Future<void> disable() async {
    await setEnabled(false);
    await PrefsCache.setBool(PrefsKeys.appLockPinFallback, false);
    await markUnlocked();
  }

  Future<void> setPin(String pin) async {
    await PrefsCache.setString(PrefsKeys.appLockPin, AppLockPolicy.hashPin(pin));
    await PrefsCache.setBool(PrefsKeys.appLockPinFallback, true);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = PrefsCache.getString(PrefsKeys.appLockPin) ?? '';
    if (!AppLockPolicy.verifyPin(pin: pin, storedHash: stored)) return false;
    await markUnlocked();
    return true;
  }

  /// Lifecycle entry point — call from a [WidgetsBindingObserver].
  ///
  /// Returns true when the UI should challenge the user (resume while
  /// enabled and locked). The challenge UI itself stays with
  /// `AppLockWrapper`, which already observes resume; this keeps the
  /// persisted concealed-flag in sync for any other consumer.
  Future<bool> handleAppLifecycleState(AppLifecycleState state) async {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        if (isEnabled) await markLocked();
        return false;
      case AppLifecycleState.resumed:
        return AppLockPolicy.shouldChallengeOnResume(
          enabled: isEnabled,
          authenticated: !isLocked,
        );
      case AppLifecycleState.inactive:
        return false;
    }
  }
}

/// [WidgetsBindingObserver] that forwards lifecycle changes to
/// [AppLockService.handleAppLifecycleState]. Attach once at the app root
/// (see `_AppLockScopeState` in `lib/app.dart`).
class AppLockLifecycleTracker extends WidgetsBindingObserver {
  AppLockLifecycleTracker({AppLockService? service})
      : _service = service ?? AppLockService.instance;

  final AppLockService _service;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Fire-and-forget: persistence only, never blocks the lifecycle.
    _service.handleAppLifecycleState(state);
  }

  void attach() => WidgetsBinding.instance.addObserver(this);

  void detach() => WidgetsBinding.instance.removeObserver(this);
}
