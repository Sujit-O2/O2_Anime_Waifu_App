import 'dart:ui';

import 'package:flutter/material.dart';

/// FEAT-SEC-004 — lock screen + in-app privacy blur.
///
/// Shown while the app is locked: the content behind is blurred
/// ([PrivacyBlurOverlay]) so nothing readable leaks over the shoulder or
/// in screenshots taken from inside the app. The Android recent-apps
/// thumbnail needs the native `FLAG_SECURE` window flag — follow-up:
/// add a platform channel in `MainActivity` (no channel exists yet).
class AppLockScreen extends StatelessWidget {
  const AppLockScreen({
    super.key,
    required this.onUnlock,
    this.onDisable,
    this.isAuthenticating = false,
    this.errorText,
  });

  /// Called when the user taps Unlock (biometric prompt is driven by
  /// [AppLockService.authenticate] in the caller / wrapper).
  final VoidCallback onUnlock;

  /// Optional escape hatch (mirrors the wrapper's "Disable App Lock").
  final VoidCallback? onDisable;

  final bool isAuthenticating;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Privacy blur: conceals whatever is underneath while locked.
          const PrivacyBlurOverlay(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_rounded,
                          size: 72, color: Colors.white),
                      const SizedBox(height: 20),
                      const Text(
                        'App Locked',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Authenticate to continue',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      if (errorText case final err?) ...[
                        const SizedBox(height: 14),
                        Text(
                          err,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: isAuthenticating ? null : onUnlock,
                        icon: isAuthenticating
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.fingerprint),
                        label: Text(
                            isAuthenticating ? 'Checking...' : 'Unlock'),
                      ),
                      if (onDisable != null)
                        TextButton(
                          onPressed: onDisable,
                          child: const Text('Disable App Lock',
                              style: TextStyle(color: Colors.white38)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blurred, darkened overlay placed over [child] while locked.
///
/// `visible: false` returns [child] untouched (zero cost when unlocked).
class PrivacyBlurOverlay extends StatelessWidget {
  const PrivacyBlurOverlay({super.key, this.child, this.visible = true});

  final Widget? child;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child ?? const SizedBox.shrink();
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        child: child,
      ),
    );
  }
}
