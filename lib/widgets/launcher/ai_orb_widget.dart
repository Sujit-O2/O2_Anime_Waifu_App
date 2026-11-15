import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class AiOrbWidget extends StatelessWidget {
  final AnimationController orbSpinController;
  final AnimationController orbPulseController;
  final AnimationController ringController;
  final AnimationController visualizerController;
  final bool isListening;
  final bool isAutoListening;
  final VoidCallback? onOrbTap;
  final VoidCallback? onOrbLongPress;
  final Function(String)? onCommand;

  const AiOrbWidget({
    super.key,
    required this.orbSpinController,
    required this.orbPulseController,
    required this.ringController,
    required this.visualizerController,
    required this.isListening,
    required this.isAutoListening,
    this.onOrbTap,
    this.onOrbLongPress,
    this.onCommand,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildAiOrb(context),
        if (isAutoListening) ...[
          const SizedBox(height: 12),
          _buildAudioVisualizer(),
        ],
      ],
    );
  }

  Widget _buildAudioVisualizer() {
    return AnimatedBuilder(
      animation: visualizerController,
      builder: (context, _) {
        final t = visualizerController.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(7, (i) {
            final phase = (i * 0.3 + t * 2) % 1.0;
            final height = 4.0 + (math.sin(phase * math.pi) * 12 + 12);
            return Container(
              width: 3,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    LauncherColors.accent.withValues(alpha: 0.6),
                    LauncherColors.secondary.withValues(alpha: 0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildAiOrb(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onOrbTap,
        onLongPress: onOrbLongPress,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            orbSpinController,
            orbPulseController,
            ringController,
          ]),
          builder: (context, _) {
            final pulse = orbPulseController.value;
            final ring = ringController.value;
            final orbSize = 130.0 + (pulse * 10);

            return SizedBox(
              width: orbSize + 50,
              height: orbSize + 50,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow halo
                  Container(
                    width: orbSize + 40,
                    height: orbSize + 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          LauncherColors.accent.withValues(
                            alpha: 0.08 + pulse * 0.06,
                          ),
                          LauncherColors.secondary.withValues(
                            alpha: 0.04 + pulse * 0.03,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  // Rotating accent ring 1
                  Transform.rotate(
                    angle: ring * 2 * math.pi,
                    child: Container(
                      width: orbSize + 28,
                      height: orbSize + 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: LauncherColors.accent.withValues(alpha: 0.12),
                          width: 1,
                        ),
                      ),
                    ),
                  ),

                  // Rotating accent ring 2 (counter)
                  Transform.rotate(
                    angle: -ring * 1.5 * math.pi,
                    child: Container(
                      width: orbSize + 18,
                      height: orbSize + 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: LauncherColors.secondary.withValues(
                            alpha: 0.1,
                          ),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),

                  // Main orb body
                  Container(
                    width: orbSize,
                    height: orbSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          LauncherColors.accent.withValues(
                            alpha: 0.7 + pulse * 0.15,
                          ),
                          AppPalette.cFF9333EA.withValues(alpha: 0.5),
                          AppPalette.cFF1E0030.withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: LauncherColors.accent.withValues(
                            alpha: 0.35 + pulse * 0.15,
                          ),
                          blurRadius: 50 + pulse * 20,
                          spreadRadius: -5,
                        ),
                        BoxShadow(
                          color: LauncherColors.secondary.withValues(
                            alpha: 0.25 + pulse * 0.1,
                          ),
                          blurRadius: 70 + pulse * 25,
                          spreadRadius: -10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: orbSize * 0.42,
                        height: orbSize * 0.42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.9),
                              LauncherColors.accentSoft.withValues(alpha: 0.6),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(
                                alpha: 0.2 + pulse * 0.1,
                              ),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Icon(
                          isListening
                              ? Icons.mic_rounded
                              : Icons.favorite_rounded,
                          color: Colors.white.withValues(alpha: 0.95),
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static void showContextMenu({
    required BuildContext context,
    required VoidCallback? onOpenChat,
    required Function(String)? onCommand,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              LauncherColors.surface.withValues(alpha: 0.95),
              AppPalette.cFF0A0012.withValues(alpha: 0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: LauncherColors.secondary.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              _orbMenuItem(
                context: context,
                icon: Icons.mic_rounded,
                label: 'Voice Command',
                color: LauncherColors.accent,
                onTap: () {
                  Navigator.pop(context);
                  context.read<VoiceProvider>().startManualMicCallback?.call();
                },
              ),
              _orbMenuItem(
                context: context,
                icon: Icons.chat_rounded,
                label: 'Quick Chat',
                color: LauncherColors.secondary,
                onTap: () {
                  Navigator.pop(context);
                  onOpenChat?.call();
                },
              ),
              _orbMenuItem(
                context: context,
                icon: Icons.camera_alt_rounded,
                label: 'Open Camera',
                color: LauncherColors.cyan,
                onTap: () {
                  Navigator.pop(context);
                  AndroidBridge.instance.openApp('com.android.camera');
                },
              ),
              _orbMenuItem(
                context: context,
                icon: Icons.dark_mode_rounded,
                label: 'Night Mode',
                color: LauncherColors.gold,
                onTap: () {
                  Navigator.pop(context);
                  onCommand?.call('toggle night mode');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _orbMenuItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.9),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    );
  }
}
