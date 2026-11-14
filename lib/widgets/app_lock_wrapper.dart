import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/services/asset_precache_service.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:ui';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:crypto/crypto.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';

class AppLockWrapper extends StatefulWidget {
  final Widget child;
  const AppLockWrapper({super.key, required this.child});

  @override
  State<AppLockWrapper> createState() => AppLockWrapperState();
}

String _hashPin(String pin) {
  final bytes = utf8.encode(pin);
  final digest = sha256.convert(bytes);
  return digest.toString();
}

class AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  static const MethodChannel _appLockChannel =
      MethodChannel('com.animewaifu/app_lock');

  bool _isAuthenticated = false;
  bool _isLockEnabled = false;
  bool _usePinFallback = false;
  bool _isAuthenticating = false;
  bool _didPrecacheBackground = false;
  int _authGeneration = 0;
  String? _authError;
  final LocalAuthentication _auth = LocalAuthentication();
  final _pinController = TextEditingController();
  bool _showPinPad = false;

  Future<void> _setPrivacyBlur(bool enabled) async {
    try {
      await _appLockChannel.invokeMethod<bool>(
        'setPrivacyBlur',
        <String, Object>{'enabled': enabled},
      );
    } catch (_) { /* platform channel may be unavailable */ }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLockStatus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheBackground) return;
    _didPrecacheBackground = true;
    // AL16: bounded pre-cache of the persona outfit + companion art so
    // animations never decode on first paint (failures are swallowed).
    safeUnawaited(
      () => AssetPrecacheService.precacheCoreAssets(context),
      context: 'AppLock.precache',
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pinController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      if (_isLockEnabled && _isAuthenticated && mounted) {
        unawaited(_setPrivacyBlur(true));
        setState(() {
          _isAuthenticated = false;
          _showPinPad = false;
          _pinController.clear();
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isLockEnabled && !_isAuthenticated) {
        unawaited(_setPrivacyBlur(true));
        unawaited(_authenticate());
      }
    }
  }

  Future<void> _checkLockStatus() async {
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    setState(() {
      _isLockEnabled = prefs.getBool('app_lock_enabled') ?? false;
      _usePinFallback = prefs.getBool('app_lock_pin_fallback') ?? false;
      if (!_isLockEnabled) {
        _isAuthenticated = true;
      }
    });

    if (_isLockEnabled && !_isAuthenticated) {
      unawaited(_setPrivacyBlur(true));
      unawaited(_authenticate());
    } else {
      unawaited(_setPrivacyBlur(false));
    }
  }

  void updateLockStatus(bool enabled, {bool usePin = false}) {
    if (_isLockEnabled == enabled && _usePinFallback == usePin) return;
    _authGeneration++;
    setState(() {
      _isLockEnabled = enabled;
      _usePinFallback = usePin;
      if (!enabled) {
        _isAuthenticated = true;
        _isAuthenticating = false;
        _authError = null;
        _showPinPad = false;
        _pinController.clear();
      } else {
        _isAuthenticated = false;
        _isAuthenticating = false;
        _authError = null;
        _showPinPad = false;
        _pinController.clear();
      }
    });
    unawaited(_setPrivacyBlur(enabled));
    if (enabled) unawaited(_authenticate());
  }

  Future<void> _disableAppLock() async {
    final prefs = PrefsCache.instance;
    await prefs.setBool('app_lock_enabled', false);
    await prefs.setBool(PrefsKeys.appLockPinFallback, false);
    await _setPrivacyBlur(false);
    if (!mounted) return;
    _authGeneration++;
    setState(() {
      _isLockEnabled = false;
      _isAuthenticated = true;
      _usePinFallback = false;
      _isAuthenticating = false;
      _authError = null;
      _showPinPad = false;
      _pinController.clear();
    });
  }

  Future<void> setPin(String pin) async {
    final prefs = PrefsCache.instance;
    await prefs.setString(PrefsKeys.appLockPin, _hashPin(pin));
    await prefs.setBool(PrefsKeys.appLockPinFallback, true);
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    final generation = ++_authGeneration;

    setState(() {
      _isAuthenticating = true;
      _authError = null;
      _showPinPad = false;
    });

    if (_usePinFallback) {
      if (!mounted || generation != _authGeneration || !_isLockEnabled) return;
      setState(() {
        _isAuthenticating = false;
        _showPinPad = true;
      });
      return;
    }

    var authenticated = false;
    try {
      final isSupported = await _auth.isDeviceSupported();
      if (!isSupported) {
        authenticated = false;
        _authError = 'Set up device authentication or use your App Lock PIN.';
      } else {
        authenticated = await _auth.authenticate(
          localizedReason:
              'Please authenticate to access ${WaifuProfiles.current.name}',
        );
      }
    } on PlatformException catch (e) {
      _authError = _friendlyAuthError(e);
      if (kDebugMode) AppLogger.debug('Auto', 'AppLock auth error: $e');
    } catch (e) {
      _authError = 'Authentication was interrupted. Try again.';
      if (kDebugMode) AppLogger.debug('Auto', 'AppLock auth error: $e');
      authenticated = false;
    }

    if (!mounted || generation != _authGeneration || !_isLockEnabled) return;
    setState(() {
      _isAuthenticated = authenticated;
      _isAuthenticating = false;
      if (authenticated) _authError = null;
    });
    if (authenticated) unawaited(_setPrivacyBlur(false));
  }

  Future<void> _verifyPin() async {
    final prefs = PrefsCache.instance;
    final savedPin = prefs.getString(PrefsKeys.appLockPin) ?? '';
    final enteredPin = _pinController.text.trim();
    final enteredPinHash = _hashPin(enteredPin);

    if (savedPin.isEmpty) {
      if (!mounted) return;
      setState(() {
        _authError = 'No PIN set — use Disable App Lock below.';
        _pinController.clear();
      });
      return;
    }

    if (enteredPin.isEmpty || savedPin != enteredPinHash) {
      if (!mounted) return;
      setState(() {
        _authError = 'Incorrect credentials. Try again.';
        _pinController.clear();
      });
      return;
    }

    setState(() {
      _isAuthenticated = true;
      _showPinPad = false;
      _authError = null;
      _pinController.clear();
    });
    unawaited(_setPrivacyBlur(false));
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLockEnabled || _isAuthenticated) {
      return widget.child;
    }

    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final entranceDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 720);
    final wallpaperDecodeWidth = fullBleedImageCacheWidth(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Image.asset(
              WaifuProfiles.current.outfit,
              cacheWidth: wallpaperDecodeWidth,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppPalette.cFF14040A,
                      theme.colorScheme.surface,
                      AppPalette.cFF250014,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withValues(alpha: 0.5)),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _showPinPad
                      ? _buildPinPad(context)
                      : _buildBiometricLock(context, entranceDuration),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiometricLock(BuildContext context, Duration entranceDuration) {
    final tokens = context.appTokens;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: entranceDuration,
          curve: Curves.easeOutBack,
          builder: (_, val, child) => Transform.scale(
            scale: 0.72 + val * 0.28,
            child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
          ),
          child: Semantics(
            label: 'App locked',
            image: true,
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [tokens.glowColor, tokens.tertiary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: tokens.glowColor.withValues(alpha: 0.38),
                    blurRadius: 34,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 48,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'App Locked',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Authenticate to continue, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _authError == null
              ? const SizedBox(height: 34)
              : Padding(
                  key: ValueKey(_authError),
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    _authError ?? '',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _isAuthenticating ? null : _authenticate,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _isAuthenticating
                ? const SizedBox.square(
                    key: ValueKey('loading'),
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.fingerprint, key: ValueKey('fingerprint')),
          ),
          label: Text(
            _isAuthenticating ? 'Checking...' : 'Unlock',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.glowColor,
            foregroundColor: Colors.white,
            disabledBackgroundColor: tokens.glowColor.withValues(alpha: 0.55),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
            setState(() {
              _showPinPad = true;
            });
          },
          child: Text(
            'Use PIN instead',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ),
        TextButton(
          onPressed: _disableAppLock,
          child: Text(
            'Disable App Lock',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.35),
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinPad(BuildContext context) {
    final tokens = context.appTokens;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Enter PIN',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_authError case final err?)
          Text(
            err,
            style: GoogleFonts.outfit(color: Colors.redAccent, fontSize: 12),
          ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () {
                setState(() {
                  _showPinPad = false;
                  _pinController.clear();
                });
              },
              child: Text(
                'Back',
                style: GoogleFonts.outfit(color: Colors.white54),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: _disableAppLock,
              child: Text(
                'Disable',
                style: GoogleFonts.outfit(color: Colors.white38),
              ),
            ),
            ElevatedButton(
              onPressed: _verifyPin,
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.glowColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Unlock',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _friendlyAuthError(PlatformException error) {
    switch (error.code) {
      case 'LockedOut':
      case 'PermanentlyLockedOut':
        return 'Too many attempts. Use your device passcode or try again later.';
      case 'NotAvailable':
      case 'NotEnrolled':
      case 'PasscodeNotSet':
        return 'Set up a device screen lock to protect the app.';
      default:
        return 'Authentication failed. Try again.';
    }
  }
}
