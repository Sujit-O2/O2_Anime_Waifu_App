import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

/// ORB 2.0 extracted verbatim from `O2LauncherHome._buildAiOrb*`.
///
/// Compact 108px orb: 2 rings, inner glow, pulsing halo, 5-bar visualizer.
/// Animation is driven by the caller's [orbPulseController]; listening state
/// is passed in (raw `isListening`, combined with [VoiceProvider] inside
/// [LauncherAiOrbWithVisualizer] exactly as the original did). No logic
/// changes — pure move.
class LauncherAiOrbWithVisualizer extends StatelessWidget {
  final AnimationController orbPulseController;
  final bool isListening;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const LauncherAiOrbWithVisualizer({
    super.key,
    required this.orbPulseController,
    required this.isListening,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final combinedListening =
        isListening || context.watch<VoiceProvider>().isAutoListening;
    return RepaintBoundary(
      child: Column(
        children: [
          LauncherAiOrb(
            orbPulseController: orbPulseController,
            isListening: combinedListening,
            onTap: onTap,
            onLongPress: onLongPress,
          ),
          if (combinedListening) ...[
            const SizedBox(height: 14),
            LauncherAudioVisualizer5(orbPulseController: orbPulseController),
            const SizedBox(height: 4),
            Text(
              'Listening… ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}',
              style: GoogleFonts.outfit(
                color: LauncherColors.accent.withValues(alpha: 0.75),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ] else ...[
            const SizedBox(height: 5),
            Text(
              'TAP FOR ACTIONS  ·  HOLD FOR OPTIONS',
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.48),
                fontSize: 7,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LauncherAudioVisualizer5 extends StatelessWidget {
  final AnimationController orbPulseController;

  const LauncherAudioVisualizer5({super.key, required this.orbPulseController});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: orbPulseController,
      builder: (context, _) {
        final t = orbPulseController.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final phase = (i * 0.22 + t) % 1.0;
            final h = 6 + (math.sin(phase * 2 * math.pi) + 1) * 10;
            return Container(
              width: 4,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    LauncherColors.accent.withValues(alpha: 0.9),
                    LauncherColors.secondary.withValues(alpha: 0.6),
                  ],
                ),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.accent.withValues(alpha: 0.35),
                    blurRadius: 6,
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}

class LauncherAiOrb extends StatelessWidget {
  final AnimationController orbPulseController;
  final bool isListening;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const LauncherAiOrb({
    super.key,
    required this.orbPulseController,
    required this.isListening,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    const double orbSize = 108;
    return Center(
      child: Semantics(
        label:
            '${WaifuProfiles.current.name} AI orb, tap to open actions, long press for options',
        button: true,
        hint: 'Choose chat, voice, camera, or apps',
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
          child: AnimatedBuilder(
            animation: orbPulseController,
            builder: (context, _) {
              final v = orbPulseController.value;
              final pulse =
                  (math.sin(v * 2 * math.pi) + 1) / 2; // 0..1 smooth pulse
              final haloSize = orbSize + 32 + pulse * 10;
              final rotation = v * 2 * math.pi;
              return SizedBox(
                width: haloSize + 20,
                height: haloSize + 20,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pulsing halo
                    Container(
                      width: haloSize,
                      height: haloSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            LauncherColors.accent.withValues(
                              alpha: 0.10 + pulse * 0.07,
                            ),
                            LauncherColors.secondary.withValues(
                              alpha: 0.05 + pulse * 0.04,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    // Outer ring — slow spin
                    Transform.rotate(
                      angle: rotation,
                      child: Container(
                        width: orbSize + 22,
                        height: orbSize + 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LauncherColors.accent.withValues(
                              alpha: 0.14,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: LauncherColors.accent.withValues(
                                alpha: 0.7,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Inner ring — counter spin
                    Transform.rotate(
                      angle: -rotation * 0.8,
                      child: Container(
                        width: orbSize + 10,
                        height: orbSize + 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LauncherColors.secondary.withValues(
                              alpha: 0.12,
                            ),
                            width: 0.9,
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: LauncherColors.secondary.withValues(
                                alpha: 0.6,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Rotating conic accent ring
                    Transform.rotate(
                      angle: rotation,
                      child: Container(
                        width: orbSize + 14,
                        height: orbSize + 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              LauncherColors.accent.withValues(alpha: 0.0),
                              LauncherColors.accent.withValues(alpha: 0.55),
                              LauncherColors.secondary.withValues(alpha: 0.45),
                              LauncherColors.accent.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Main orb body (pulsing scale)
                    Transform.scale(
                      scale: 1.0 + pulse * 0.06,
                      child: Container(
                        width: orbSize,
                        height: orbSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              LauncherColors.accent.withValues(
                                alpha: 0.72 + pulse * 0.12,
                              ),
                              AppPalette.cFF9333EA.withValues(alpha: 0.55),
                              AppPalette.cFF1A0030.withValues(alpha: 0.95),
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: LauncherColors.accent.withValues(
                                alpha: 0.32 + pulse * 0.14,
                              ),
                              blurRadius: 36 + pulse * 16,
                              spreadRadius: -6,
                            ),
                            BoxShadow(
                              color: LauncherColors.secondary.withValues(
                                alpha: 0.22 + pulse * 0.10,
                              ),
                              blurRadius: 48 + pulse * 12,
                              spreadRadius: -10,
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: orbSize * 0.42,
                              height: orbSize * 0.42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.92),
                                    LauncherColors.accentSoft.withValues(
                                      alpha: 0.65,
                                    ),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withValues(
                                      alpha: 0.18 + pulse * 0.10,
                                    ),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                              child: Icon(
                                isListening
                                    ? Icons.mic_rounded
                                    : Icons.favorite_rounded,
                                color: Colors.white.withValues(alpha: 0.96),
                                size: 22,
                              ),
                            ),
                            Positioned(
                              top: 14,
                              left: 28,
                              child: Transform.rotate(
                                angle: -0.5,
                                child: Container(
                                  width: 11,
                                  height: 25,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.55),
                                        Colors.white.withValues(alpha: 0.02),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
