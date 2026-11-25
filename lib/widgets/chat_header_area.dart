import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/theme/o2_design_system.dart';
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
  final VoidCallback? onLogoLongPress;
  final VoidCallback? onNameTap;
  final VoidCallback? onMicTap;
  final ValueChanged<bool>? onAssistantModeChanged;
  final VoidCallback? onStopGeneration;
  final VoidCallback? onClearChat;
  final VoidCallback? onExportChat;
  final VoidCallback? onCycleAmbience;
  final ValueChanged<bool>? onAutoScrollChanged;
  final bool autoScrollEnabled;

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
    this.onLogoLongPress,
    this.onNameTap,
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
    this.autoScrollEnabled = true,
    this.onMicTap,
    this.onAssistantModeChanged,
    this.onStopGeneration,
    this.onClearChat,
    this.onExportChat,
    this.onCycleAmbience,
    this.onAutoScrollChanged,
  });

  Widget _controlButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String semanticLabel,
    required bool active,
    required Color accent,
    required VoidCallback? onTap,
    bool showLabel = false,
    bool compact = false,
  }) {
    final tokens = context.appTokens;
    final button = AnimatedContainer(
      duration: tokens.animFast,
      curve: Curves.easeOutCubic,
      constraints: BoxConstraints(
        minHeight: compact ? 15 : O2Dimensions.minTouchTarget,
        minWidth: compact ? 32 : O2Dimensions.minTouchTarget,
      ),
      padding: compact
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(horizontal: showLabel ? 8 : 6, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: active
            ? accent.withValues(alpha: 0.16)
            : tokens.panelMuted.withValues(alpha: 0.46),
        border: active
            ? Border.all(color: accent.withValues(alpha: 0.4), width: 1.0)
            : Border.all(
                color: tokens.outline.withValues(alpha: 0.3),
                width: 0.8,
              ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: compact ? 11 : 16,
            color: active ? accent : tokens.textMuted,
          ),
          if (showLabel) ...[
            const SizedBox(width: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: active ? accent : tokens.textSoft,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ],
      ),
    );
    return Tooltip(
      message: semanticLabel,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        selected: active,
        label: semanticLabel,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: ExcludeSemantics(child: button),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final theme = Theme.of(context);
          final tokens = context.appTokens;
          final primary = theme.colorScheme.primary;
          final viewPadding = MediaQuery.paddingOf(context);
          final wide = constraints.maxWidth >= 600;
          final avatarSize = wide ? 48.0 : 32.0;

          final statusText = isSpeaking
              ? 'DECODING SPEECH...'
              : isListening
              ? 'INPUT DETECTED...'
              : isBusy
              ? 'PROCESSING...'
              : wakeWordRunning
              ? 'WAKE RUNNING'
              : 'WAKE OFF';

          final avatarCore = Container(
            width: avatarSize,
            height: avatarSize,
            padding: const EdgeInsets.all(1.5),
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
                    alpha: isListening || isSpeaking ? 0.42 : 0.22,
                  ),
                  blurRadius: isListening || isSpeaking ? 18 : 10,
                  spreadRadius: isListening || isSpeaking ? 1 : 0,
                ),
                BoxShadow(
                  color: LauncherColors.accent.withValues(alpha: 0.12),
                  blurRadius: 14,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: ClipOval(
              child: Image(
                image: imageProviderFor(
                  assetPath: chatImageAsset,
                  customPath: effectiveChatCustomPath,
                ),
                width: avatarSize,
                height: avatarSize,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Container(
                  width: avatarSize,
                  height: avatarSize,
                  color: tokens.panelMuted,
                  child: Icon(Icons.person, color: tokens.textSoft, size: 20),
                ),
              ),
            ),
          );
          final avatarWithPulse = liteModeEnabled
              ? avatarCore
              : (isSpeaking || isListening)
              ? SizedBox(
                  width: avatarSize,
                  height: avatarSize,
                  child: ReactivePulse(
                    isSpeaking: isSpeaking,
                    isListening: isListening,
                    baseColor: primary,
                    child: avatarCore,
                  ),
                )
              : avatarCore;
          final avatarWidget = Semantics(
            button: true,
            label: 'Open navigation menu',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticGate.run(HapticFeedback.selectionClick);
                onLogoTap();
              },
              onLongPress: onLogoLongPress,
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: AvatarLipSyncService.instance,
                  builder: (context, child) {
                    final open = AvatarLipSyncService.instance.mouthOpen;
                    final speaking =
                        AvatarLipSyncService.instance.isSpeaking || isSpeaking;
                    return Transform.scale(
                      scale: speaking ? (1.0 + open * 0.015) : 1.0,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          child ?? const SizedBox.shrink(),
                          if (speaking)
                            Positioned(
                              bottom: 4,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 70),
                                width: 8 + open * 4,
                                height: 2 + open * 3,
                                decoration: BoxDecoration(
                                  color: Colors.pinkAccent.withValues(
                                    alpha: 0.92,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                  child: avatarWithPulse,
                ),
              ),
            ),
          );

          final statusDot = AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: 6,
            height: 6,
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
          );

          final identity = Semantics(
            button: onNameTap != null,
            label:
                '${WaifuProfiles.current.name}, $statusText'
                '${wakeEffectVisible ? ', wake word detected' : ''}'
                '${onNameTap != null ? ', open O2 launcher home' : ''}',
            onTap: onNameTap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onNameTap,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      flex: 3,
                      child: ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [primary, AppPalette.cFF00D1FF],
                        ).createShader(bounds),
                        child: Text(
                          WaifuProfiles.current.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.25,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    statusDot,
                    const SizedBox(width: 5),
                    Flexible(
                      flex: 2,
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: tokens.textSoft,
                          fontSize: 9,
                          height: 1.1,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (wakeEffectVisible) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.flash_on_rounded, color: primary, size: 11),
                    ],
                  ],
                ),
              ),
            ),
          );

          Widget control({
            required IconData icon,
            required String label,
            required String semanticLabel,
            required bool active,
            required Color accent,
            required VoidCallback? onTap,
          }) {
            return _controlButton(
              context: context,
              icon: icon,
              label: label,
              semanticLabel: semanticLabel,
              active: active,
              accent: accent,
              onTap: onTap,
              showLabel: wide,
              compact: !wide,
            );
          }

          final controls = <Widget>[
            control(
              icon: Icons.bolt_rounded,
              label: wakeWordRunning ? 'WAKE ON' : 'WAKE OFF',
              semanticLabel: wakeWordRunning
                  ? 'Wake word on. Tap to refresh'
                  : 'Wake word off. Tap to enable',
              active: wakeWordRunning,
              accent: Colors.greenAccent,
              onTap: () async {
                if (!wakeWordReady) await initWakeWord();
                await ensureWakeWordActive();
              },
            ),
            control(
              icon: isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
              label: isListening ? 'MIC LIVE' : 'MIC',
              semanticLabel: isListening
                  ? 'Microphone live. Tap to stop listening'
                  : 'Microphone off. Tap to start listening',
              active: isListening,
              accent: primary,
              onTap: onMicTap,
            ),
            control(
              icon: assistantModeEnabled
                  ? Icons.auto_awesome_rounded
                  : Icons.auto_awesome_outlined,
              label: assistantModeEnabled ? 'BG ON' : 'BG OFF',
              semanticLabel: assistantModeEnabled
                  ? 'Background assistant on. Tap to turn off'
                  : 'Background assistant off. Tap to turn on',
              active: assistantModeEnabled,
              accent: AppPalette.cFF00D1FF,
              onTap: onAssistantModeChanged == null
                  ? null
                  : () => onAssistantModeChanged!(!assistantModeEnabled),
            ),
            control(
              icon: isChatSearchActive
                  ? Icons.search_off_rounded
                  : Icons.search_rounded,
              label: 'SEARCH',
              semanticLabel: isChatSearchActive
                  ? 'Close chat search and clear query'
                  : 'Open chat search',
              active: isChatSearchActive,
              accent: Colors.orangeAccent,
              onTap: () {
                final next = !isChatSearchActive;
                onChatSearchActiveChanged(next);
                if (!next) onChatSearchClear();
              },
            ),
            if (isBusy && onStopGeneration != null)
              control(
                icon: Icons.stop_rounded,
                label: 'STOP',
                semanticLabel: 'Stop generating reply',
                active: true,
                accent: Colors.redAccent,
                onTap: onStopGeneration,
              ),
          ];

          final controlsWide = Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < controls.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                controls[i],
              ],
            ],
          );
          final narrowControls = isBusy && controls.length > 4
              ? [controls[0], controls[1], controls[3], controls[4]]
              : controls.take(4).toList();

          final statsChip = Semantics(
            label: 'Affection: ${AffectionService.instance.points} points',
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [
                      LauncherColors.red.withValues(alpha: 0.16),
                      LauncherColors.red.withValues(alpha: 0.07),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: LauncherColors.red,
                      size: 9,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${AffectionService.instance.points} pts',
                      style: GoogleFonts.outfit(
                        color: LauncherColors.red,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          final conversationMenu = PopupMenuButton<String>(
            tooltip: 'Conversation options',
            color: tokens.panelElevated,
            surfaceTintColor: tokens.panelElevated,
            icon: Icon(
              Icons.more_vert_rounded,
              size: wide ? 20 : 11,
              color: tokens.textMuted,
            ),
            padding: wide
                ? const EdgeInsets.all(14)
                : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            constraints: const BoxConstraints(minWidth: 190),
            onSelected: (value) {
              switch (value) {
                case 'search':
                  final next = !isChatSearchActive;
                  onChatSearchActiveChanged(next);
                  if (!next) onChatSearchClear();
                  break;
                case 'clear':
                  onClearChat?.call();
                  break;
                case 'export':
                  onExportChat?.call();
                  break;
                case 'ambience':
                  onCycleAmbience?.call();
                  break;
                case 'autoscroll':
                  onAutoScrollChanged?.call(!autoScrollEnabled);
                  break;
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'search',
                child: Row(
                  children: [
                    Icon(
                      isChatSearchActive
                          ? Icons.search_off_rounded
                          : Icons.search_rounded,
                      size: 16,
                      color: tokens.textSoft,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isChatSearchActive ? 'Close search' : 'Search messages',
                      style: TextStyle(color: tokens.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'autoscroll',
                child: Row(
                  children: [
                    Icon(
                      autoScrollEnabled
                          ? Icons.vertical_align_bottom_rounded
                          : Icons.lock_outline_rounded,
                      size: 16,
                      color: tokens.textSoft,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      autoScrollEnabled
                          ? 'Auto-scroll: on'
                          : 'Auto-scroll: off',
                      style: TextStyle(color: tokens.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'ambience',
                child: Row(
                  children: [
                    Icon(
                      Icons.brightness_4_rounded,
                      size: 16,
                      color: tokens.textSoft,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Cycle ambience',
                      style: TextStyle(color: tokens.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(
                      Icons.ios_share_rounded,
                      size: 16,
                      color: tokens.textSoft,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Export chat',
                      style: TextStyle(color: tokens.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_outlined,
                      size: 16,
                      color: Colors.redAccent,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Clear chat',
                      style: TextStyle(color: Colors.redAccent, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          );

          final menuButton = Semantics(
            button: true,
            label: 'Open navigation menu',
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onLogoTap,
                child: Container(
                  width: wide ? 34 : 30,
                  height: wide ? 34 : 30,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: tokens.panelMuted.withValues(alpha: 0.46),
                    border: Border.all(
                      color: tokens.outline.withValues(alpha: 0.3),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(
                    Icons.menu_rounded,
                    size: wide ? 17 : 15,
                    color: primary,
                  ),
                ),
              ),
            ),
          );

          if (!wide) {
            return SizedBox(
              width: double.infinity,
              height: 66,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.panel.withValues(alpha: 0.95),
                  border: Border(
                    bottom: BorderSide(
                      color: primary.withValues(alpha: 0.14),
                      width: 0.8,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      menuButton,
                      const SizedBox(width: 3),
                      avatarWidget,
                      const SizedBox(width: 3),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              button: onNameTap != null,
                              label: 'Open O2 launcher home',
                              onTap: onNameTap,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onNameTap,
                                child: ExcludeSemantics(
                                  child: Text(
                                    WaifuProfiles.current.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      height: 1.05,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                statusDot,
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    statusText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: tokens.textSoft,
                                      fontSize: 7,
                                      fontWeight: FontWeight.w700,
                                      height: 1.05,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Semantics(
                                  label:
                                      'Affection: ${AffectionService.instance.points} points',
                                  child: ExcludeSemantics(
                                    child: Text(
                                      '${AffectionService.instance.points} pts',
                                      style: GoogleFonts.outfit(
                                        color: LauncherColors.red,
                                        fontSize: 7,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < narrowControls.length; i++) ...[
                              if (i > 0) const SizedBox(width: 3),
                              narrowControls[i],
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      conversationMenu,
                    ],
                  ),
                ),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 10 + viewPadding.left,
              right: 10 + viewPadding.right,
              top: 0,
              bottom: 2,
            ),
            child: SizedBox(
              height: 66,
              child: GlassCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                glow: isListening || isSpeaking,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        menuButton,
                        const SizedBox(width: 8),
                        avatarWidget,
                        const SizedBox(width: 10),
                        Expanded(child: identity),
                        if (wide) const SizedBox(width: 10),
                        if (wide) controlsWide,
                        const SizedBox(width: 6),
                        statsChip,
                        conversationMenu,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
