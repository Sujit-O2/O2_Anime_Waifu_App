import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier, kDebugMode;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'settings_provider.dart';

/// B6: explicit first-launch gate state machine.
///
/// The gate used to keep a `bool?` plus four "checked" booleans in a
/// `State` object and mutate them through `setState`. Every intermediate
/// combination was representable, so the rendering rules lived in the widget.
/// This enum collapses the same information into a single, mutually
/// exclusive value that the notifier below owns and publishes.
enum AuthGateState {
  /// Async auth/profile check is still running — show the splash/loading UI.
  loading,

  /// No signed-in user — show the login screen.
  unauthenticated,

  /// Signed in but onboarding has not been completed yet.
  onboarding,

  /// Signed in but the profile setup step is still pending.
  profileSetup,

  /// Signed in and set up, but no companion/persona has been selected.
  personaSelection,

  /// Every gate passed — the app shell can render.
  ready,
}

/// B6: owns the first-launch gate decision ([AuthGateState]) and the auth
/// stream that re-evaluates it. All previously-local booleans (`_ready`,
/// `_onboardingNeeded`, `_profileSetupNeeded`, `_needsPersona`, the four
/// `*Checked` flags and the `_checkingAuth` re-entrancy guard) live here now,
/// so widgets only ever read one enum value.
class AuthGateProvider extends ChangeNotifier {
  AuthGateProvider({required SettingsProvider settingsProvider})
      : _settingsProvider = settingsProvider;

  final SettingsProvider _settingsProvider;
  StreamSubscription<User?>? _authSub;

  /// Single-flight guard: mirrors the previous `_checkingAuth` flag so a burst
  /// of auth events cannot start overlapping profile loads.
  bool _checkingAuth = false;

  /// Replaces the previous `mounted` checks: an in-flight check that lands
  /// after the gate is disposed must not notify anyone.
  bool _disposed = false;

  AuthGateState _state = AuthGateState.loading;

  /// Pending gate requirements, kept so a failed check preserves whatever the
  /// last successful check produced (previous behaviour).
  bool _onboardingNeeded = false;
  bool _profileSetupNeeded = false;
  bool _personaNeeded = false;

  /// The single, explicit gate state. `loading` until the first check lands.
  AuthGateState get state => _state;

  /// True while the splash/loading screen should be visible.
  bool get isLoading => _state == AuthGateState.loading;

  /// Subscribes to auth changes and runs the first check. Idempotent.
  void start() {
    _authSub ??= // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.authStateChanges().listen((user) {
      unawaited(checkAuth());
    });
    unawaited(checkAuth());
  }

  /// Re-runs the async auth/profile check. Safe to call from callbacks; a
  /// concurrent call is dropped (same behaviour as before the refactor).
  Future<void> checkAuth() async {
    if (_checkingAuth) return;
    _checkingAuth = true;
    try {
      final user = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser;
      if (user == null) {
        _onboardingNeeded = false;
        _profileSetupNeeded = false;
        _personaNeeded = false;
        _resolve();
        return;
      }
      // Load profile from Firestore/local cache BEFORE checking setup status
      await UserProfileService.instance.load();
      // Check if profile setup is needed
      final setupComplete = await UserProfileService.instance.isSetupComplete();
      AppLogger.info(
        'Profile',
        'Profile setup complete: $setupComplete, name: "${UserProfileService.instance.name}"',
      );
      final onboardingDone = _settingsProvider.onboardingCompleted;
      // Check if a persona/companion has been selected
      final selectedPersona =
          // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(PrefsKeys.selectedPersona) ?? '';
      _profileSetupNeeded = !setupComplete;
      _onboardingNeeded = !onboardingDone;
      _personaNeeded = selectedPersona.isEmpty;
      _resolve();
    } catch (e, st) {
      AppLogger.info('Auth', 'Auth check error: $e');
      // Previous behaviour: the check is considered finished and the flags
      // keep whatever the last successful check produced.
      _resolve();
    } finally {
      _checkingAuth = false;
    }
  }

  /// Collapses the individual requirements into [AuthGateState] using the
  /// same precedence the widget previously used in `build`.
  void _resolve() {
    final AuthGateState next;
    if (!_isSignedIn) {
      next = AuthGateState.unauthenticated;
    } else if (_onboardingNeeded) {
      next = AuthGateState.onboarding;
    } else if (_profileSetupNeeded) {
      next = AuthGateState.profileSetup;
    } else if (_personaNeeded) {
      next = AuthGateState.personaSelection;
    } else {
      next = AuthGateState.ready;
    }
    if (next == _state || _disposed) return;
    _state = next;
    notifyListeners();
  }

  /// Defensive read of the current user: `FirebaseAuth` throws when no
  /// Firebase app is available, and the gate must degrade to the login
  /// screen rather than throw inside `build`.
  bool get _isSignedIn {
    try {
      return // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser != null;
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Auth', 'FirebaseAuth unavailable: $e');
      }
      return false;
    }
  }

  /// Called once the login screen reports success (re-runs the check).
  void onLoginComplete() {
    unawaited(checkAuth());
  }

  /// Called when onboarding completes.
  void onOnboardingComplete() {
    unawaited(_settingsProvider.completeOnboarding());
    _onboardingNeeded = false;
    _resolve();
  }

  /// Called when the profile setup step completes.
  void onProfileSetupComplete() {
    _profileSetupNeeded = false;
    _resolve();
  }

  /// Called when a companion/persona has been selected.
  void onPersonaComplete() {
    _personaNeeded = false;
    _resolve();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_authSub?.cancel());
    _authSub = null;
    super.dispose();
  }
}
