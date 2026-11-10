import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Prompt asking the user to set O2 Launcher as the default home screen.
///
/// Moved out of `lib/services/launcher/launcher_selection_helper.dart`
/// per completed issue #133 so the service stays pure logic. Presentation only:
/// the caller supplies [onSetDefault] (the service opens Android home
/// settings) and this dialog only reports the user's choice via
/// `Navigator.pop(true/false)`.
class LauncherSelectionDialog extends StatelessWidget {
  /// Called when the user taps "Set as Default", before the dialog pops.
  final VoidCallback? onSetDefault;

  const LauncherSelectionDialog({super.key, this.onSetDefault});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.cFF120024,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: LauncherColors.accent.withValues(alpha: 0.3)),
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
                  HapticGate.run(HapticFeedback.mediumImpact);
                  onSetDefault?.call();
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
