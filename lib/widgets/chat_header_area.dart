import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/reactive_pulse.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';

import '../config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ChatHeaderArea extends StatelessWidget {
  final bool isSpeaking;
  final bool isListening;
  final bool wakeWordEnabledByUser;
  final bool wakeWordRunning;
  final String apiKeyStatus;
  final bool liteModeEnabled;
  final ImageProvider Function({
    required String assetPath,
    required String? customPath,
  })
  imageProviderFor;
  final String chatImageAsset;
  final String? effectiveChatCustomPath;
  final VoidCallback onLogoTap;

  final bool assistantModeEnabled;
  final bool isChatSearchActive;
  final ValueChanged<bool> onChatSearchActiveChanged;
  final VoidCallback onChatSearchClear;
  final bool wakeWordReady;
  final Future<void> Function() initWakeWord;
  final Future<void> Function() ensureWakeWordActive;
  final bool mounted;
  final bool wakeEffectVisible;
  final bool isBusy;

  const ChatHeaderArea({
    super.key,
    required this.isSpeaking,
    required this.isListening,
    required this.wakeWordEnabledByUser,
    required this.wakeWordRunning,
    required this.apiKeyStatus,
    required this.liteModeEnabled,
    required this.imageProviderFor,
    required this.chatImageAsset,
    required this.effectiveChatCustomPath,
    required this.onLogoTap,
    required this.assistantModeEnabled,
    required this.isChatSearchActive,
    required this.onChatSearchActiveChanged,
    required this.onChatSearchClear,
    required this.wakeWordReady,
    required this.initWakeWord,
    required this.ensureWakeWordActive,
    required this.mounted,
    required this.wakeEffectVisible,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final primary = theme.colorScheme.primary;
    final statusText = isSpeaking
        ? 'DECODING SPEECH...'
        : isListening
        ? 'INPUT DETECTED...'
        : isBusy
        ? 'PROCESSING...'
        : wakeWordRunning
        ? 'SYSTEM READY'
        : (wakeWordEnabledByUser ? 'SYSTEM READY' : 'ONLINE');
    final avatarCore = Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [primary, LauncherColors.accent, AppPalette.cFF00D1FF],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(
              alpha: isListening || isSpeaking ? 0.55 : 0.28,
            ),
            blurRadius: isListening || isSpeaking ? 28 : 18,
            spreadRadius: isListening || isSpeaking ? 3 : 1,
          ),
          BoxShadow(
            color: LauncherColors.accent.withValues(alpha: 0.14),
            blurRadius: 32,
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipOval(
        child: Image(
          image: imageProviderFor(
            assetPath: chatImageAsset,
            customPath: effectiveChatCustomPath,
          ),
          width: 63,
          height: 63,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Container(
            width: 63,
            height: 63,
            color: tokens.panelMuted,
            child: Icon(Icons.person, color: tokens.textSoft, size: 28),
          ),
        ),
      ),
    );
    final avatarWithPulse = liteModeEnabled
        ? avatarCore
        : ((isSpeaking || isListening)
              ? ReactivePulse(
                  isSpeaking: isSpeaking,
                  isListening: isListening,
                  baseColor: primary,
                  child: avatarCore,
                )
              : avatarCore);
    final avatarWidget = AnimatedBuilder(
      animation: AvatarLipSyncService.instance,
      builder: (context, child) {
        final open = AvatarLipSyncService.instance.mouthOpen;
        final speaking = AvatarLipSyncService.instance.isSpeaking || isSpeaking;
        return Transform.scale(
          scale: speaking ? (1.0 + open * 0.015) : 1.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              child ?? const SizedBox.shrink(),
              if (speaking)
                Positioned(
                  bottom: 8,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 70),
                    width: 10 + open * 6,
                    height: 3 + open * 5,
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(color: Colors.pinkAccent.withValues(alpha: 0.4), blurRadius: 6),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      child: avatarWithPulse,
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          glow: isListening || isSpeaking,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticGate.run(HapticFeedback.selectionClick);
                  onLogoTap();
                },
                child: avatarWidget,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [primary, AppPalette.cFF00D1FF],
                          ).createShader(bounds),
                          child: Text(
                            WaifuProfiles.current.name,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (isSpeaking || isListening)
                                ? Colors.greenAccent
                                : (isBusy || wakeWordRunning)
                                ? Colors.cyanAccent
                                : primary.withValues(alpha: 0.8),
                            boxShadow: [
                              BoxShadow(
                                color: (isSpeaking || isListening)
                                    ? Colors.greenAccent.withValues(alpha: 0.7)
                                    : (isBusy || wakeWordRunning)
                                    ? Colors.cyanAccent.withValues(alpha: 0.7)
                                    : primary.withValues(alpha: 0.35),
                                blurRadius: 6,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                        if (wakeEffectVisible) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.flash_on, color: primary, size: 11),
                          Text(
                            'WAKE',
                            style: GoogleFonts.outfit(
                              color: primary,
                              fontSize: 9,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 9.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  tokens.glowColor.withValues(alpha: 0.16),
                                  tokens.glowColor.withValues(alpha: 0.06),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: tokens.glowColor.withValues(alpha: 0.32),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: tokens.glowColor.withValues(
                                    alpha: 0.12,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  color: tokens.glowColor,
                                  size: 9,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${AffectionService.instance.points} pts',
                                  style: GoogleFonts.outfit(
                                    color: tokens.glowColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          GestureDetector(
                            onTap: () async {
                              if (!wakeWordReady) await initWakeWord();
                              await ensureWakeWordActive();
                            },
                            child: _buildHeroStatusChip(
                              context: context,
                              label: wakeWordRunning ? 'WAKE ON' : 'WAKE OFF',
                              active: wakeWordRunning,
                              accent: Colors.greenAccent,
                            ),
                          ),
                          const SizedBox(width: 5),
                          _buildHeroStatusChip(
                            context: context,
                            label: isListening ? 'MIC LIVE' : 'MIC',
                            active: isListening,
                            accent: primary,
                          ),
                          const SizedBox(width: 5),
                          _buildHeroStatusChip(
                            context: context,
                            label: assistantModeEnabled ? 'BG ON' : 'BG OFF',
                            active: assistantModeEnabled,
                            accent: Colors.cyanAccent,
                          ),
                          const SizedBox(width: 5),
                          GestureDetector(
                            onTap: () {
                              final next = !isChatSearchActive;
                              onChatSearchActiveChanged(next);
                              if (!next) onChatSearchClear();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: isChatSearchActive
                                    ? LinearGradient(
                                        colors: [
                                          Colors.orangeAccent.withValues(
                                            alpha: 0.28,
                                          ),
                                          Colors.orangeAccent.withValues(
                                            alpha: 0.12,
                                          ),
                                        ],
                                      )
                                    : null,
                                color: isChatSearchActive
                                    ? null
                                    : tokens.panelMuted.withValues(alpha: 0.72),
                                border: Border.all(
                                  color: isChatSearchActive
                                      ? Colors.orangeAccent.withValues(
                                          alpha: 0.8,
                                        )
                                      : tokens.outline,
                                ),
                                boxShadow: isChatSearchActive
                                    ? [
                                        BoxShadow(
                                          color: Colors.orangeAccent.withValues(
                                            alpha: 0.22,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 2),
                                          spreadRadius: 0,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search,
                                    size: 9,
                                    color: isChatSearchActive
                                        ? Colors.orangeAccent
                                        : tokens.textMuted,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'SEARCH',
                                    style: GoogleFonts.outfit(
                                      color: isChatSearchActive
                                          ? theme.colorScheme.onSurface
                                          : tokens.textMuted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildHeroStatusChip({
  required BuildContext context,
  required String label,
  required bool active,
  required Color accent,
}) {
  final tokens = context.appTokens;
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: active ? 1.0 : 0.0),
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) {
      final isActive = value > 0.5;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isActive
              ? LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.22),
                    accent.withValues(alpha: 0.08),
                  ],
                )
              : null,
          color: isActive
              ? Colors.transparent
              : tokens.panelMuted.withValues(alpha: 0.68),
          border: Border.all(
            color:
                Color.lerp(
                  tokens.outline,
                  accent.withValues(alpha: 0.70),
                  value,
                ) ??
                tokens.outline,
            width: 0.9,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.20 * value),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: Color.lerp(tokens.textMuted, accent, value),
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
      );
    },
  );
}
