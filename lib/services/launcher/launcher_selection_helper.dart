// TODO(#133): Widget code in services — _LauncherSelectionDialog is a
// StatelessWidget. Move to lib/widgets/launcher_selection_dialog.dart.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// LauncherSelectionHelper — Prompts user to set O2 Launcher as default.
///
/// Shows a one-time dialog on first launch explaining that O2 Launcher
/// can be set as the default home screen. Opens Android home settings
/// when the user taps "Set as Default".
class LauncherSelectionHelper {
  LauncherSelectionHelper._();
  static final LauncherSelectionHelper instance = LauncherSelectionHelper._();

  static const _shownKey = 'o2_launcher_selection_shown';
  bool _shown = false;

  /// Check if we should show the launcher selection prompt.
  Future<bool> shouldShow() async {
    if (_shown) return false;
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_shownKey) ?? false);
  }

  /// Mark the prompt as shown (permanently).
  Future<void> markShown() async {
    _shown = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shownKey, true);
  }

  /// Show the launcher selection dialog.
  /// Returns true if user acknowledged, false if dismissed.
  Future<bool> showIfNeeded(BuildContext context) async {
    if (!await shouldShow()) return false;
    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _LauncherSelectionDialog(),
    );

    await markShown();
    return result ?? false;
  }

  /// Open Android home settings directly.
  static const _channel = MethodChannel('com.o2launcher/bridge');

  Future<void> openHomeSettings() async {
    try {
      await _channel.invokeMethod('openHomeSettings');
    } catch (_) {
      // Fallback: try via Settings intent
      try {
        await _channel.invokeMethod('openApp', {
          'packageName': 'com.android.settings',
        });
      } catch (_) {}
    }
  }
}

// TODO(#133): Move to lib/widgets/ — see file header.
class _LauncherSelectionDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF120024),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: LauncherColors.accent.withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // AI Orb icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [LauncherColors.accent, LauncherColors.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.accent.withValues(alpha: 0.4),
                    blurRadius: 30,
                    spreadRadius: -5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Set O2 Launcher as Default?',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Make O2 your home screen for a voice-first AI experience. '
              'Your AI assistant will be one tap away, always.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            // Set as Default button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  LauncherSelectionHelper.instance.openHomeSettings();
                  Navigator.of(context).pop(true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: LauncherColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Set as Default',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Skip button
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Maybe Later',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
