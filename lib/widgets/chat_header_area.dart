import 'package:anime_waifu/core/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/reactive_pulse.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_themes.dart';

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
  }) imageProviderFor;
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
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final primary = theme.colorScheme.primary;
    const topInset = 14.0;
    final statusText = isSpeaking
        ? 'DECODING SPEECH...'
        : isListening
            ? 'INPUT DETECTED...'
            : !wakeWordEnabledByUser
                ? 'WAKE OFFLINE'
                : wakeWordRunning
                    ? 'SYSTEM READY'
                    : apiKeyStatus.toUpperCase();
    final avatarCore = Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [primary, const Color(0xFF00D1FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(
                alpha: isListening || isSpeaking ? 0.6 : 0.35),
            blurRadius: isListening || isSpeaking ? 36 : 28,
            spreadRadius: isListening || isSpeaking ? 4 : 2,
          ),
          BoxShadow(
            color: const Color(0xFF00D1FF).withValues(alpha: 0.18),
            blurRadius: 44,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipOval(
        child: Image(
          image: imageProviderFor(
            assetPath: chatImageAsset,
            customPath: effectiveChatCustomPath,
          ),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Container(
            width: 72,
            height: 72,
            color: tokens.panelMuted,
            child: Icon(Icons.person, color: tokens.textSoft, size: 34),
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
    final avatarWidget = avatarWithPulse;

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
        padding: const EdgeInsets.fromLTRB(14, topInset, 14, 4),
        child: GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(14),
          glow: isListening || isSpeaking,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onLogoTap();
                },
                child: avatarWidget,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [primary, const Color(0xFF00D1FF)],
                          ).createShader(bounds),
                          child: Text(
                            'Zero Two',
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
                                : wakeWordRunning
                                    ? Colors.cyanAccent
                                    : Colors.grey.shade600,
                            boxShadow: [
                              BoxShadow(
                                color: (isSpeaking || isListening)
                                    ? Colors.greenAccent.withValues(alpha: 0.7)
                                    : wakeWordRunning
                                        ? Colors.cyanAccent
                                            .withValues(alpha: 0.7)
                                        : Colors.transparent,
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
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 3,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.pinkAccent.withValues(alpha: 0.20),
                                Colors.pinkAccent.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.pinkAccent
                                    .withValues(alpha: 0.45)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.pinkAccent
                                    .withValues(alpha: 0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.favorite,
                                  color: Colors.pinkAccent, size: 9),
                              const SizedBox(width: 3),
                              Text(
                                  '${AffectionService.instance.points} pts',
                                  style: GoogleFonts.outfit(
                                      color: Colors.pinkAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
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
                        _buildHeroStatusChip(
                          context: context,
                          label: isListening ? 'MIC LIVE' : 'MIC',
                          active: isListening,
                          accent: primary,
                        ),
                        _buildHeroStatusChip(
                          context: context,
                          label: assistantModeEnabled ? 'BG ON' : 'BG OFF',
                          active: assistantModeEnabled,
                          accent: Colors.cyanAccent,
                        ),
                        GestureDetector(
                          onTap: () {
                            final next = !isChatSearchActive;
                            onChatSearchActiveChanged(next);
                            if (!next) onChatSearchClear();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: isChatSearchActive
                                  ? LinearGradient(
                                      colors: [
                                        Colors.orangeAccent
                                            .withValues(alpha: 0.28),
                                        Colors.orangeAccent
                                            .withValues(alpha: 0.12),
                                      ],
                                    )
                                  : null,
                              color: isChatSearchActive
                                  ? null
                                  : tokens.panelMuted.withValues(alpha: 0.72),
                              border: Border.all(
                                color: isChatSearchActive
                                    ? Colors.orangeAccent.withValues(alpha: 0.8)
                                    : tokens.outline,
                              ),
                              boxShadow: isChatSearchActive
                                  ? [
                                      BoxShadow(
                                        color: Colors.orangeAccent
                                            .withValues(alpha: 0.22),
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
                                Icon(Icons.search,
                                    size: 9,
                                    color: isChatSearchActive
                                        ? Colors.orangeAccent
                                        : tokens.textMuted),
                                const SizedBox(width: 3),
                                Text('SEARCH',
                                    style: GoogleFonts.outfit(
                                        color: isChatSearchActive
                                            ? theme.colorScheme.onSurface
                                            : tokens.textMuted,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8)),
                              ],
                            ),
                          ),
                        ),
                      ],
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
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: isActive
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: 0.28),
                    accent.withValues(alpha: 0.12),
                  ],
                )
              : null,
          color: isActive
              ? Colors.transparent
              : tokens.panelMuted.withValues(alpha: 0.72),
          border: Border.all(
            color: Color.lerp(
              tokens.outline,
              accent.withValues(alpha: 0.8),
              value,
            )!,
            width: 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25 * value),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                    spreadRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: Color.lerp(
              tokens.textMuted,
              accent,
              value,
            ),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      );
    },
  );
}
