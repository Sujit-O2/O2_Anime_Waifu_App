import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:on_audio_query/on_audio_query.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';

/// ChatScreenComponents — Reusable UI modules extracted from `ChatHomePage`
/// to decouple large screen widgets into focused, testable presentation units (Epic C6).
///
/// Contains:
/// - [ChatAnimatedHeart]: Heartbeat pulse + breathing glow animation.
/// - [ChatTypingIndicator]: Smooth 3-dot bouncing typing indicator.
/// - [ChatMiniMusicPlayerBar]: Floating audio player bar with auto-hide capability.
/// - [ChatImageAttachmentPreview]: Thumbnail preview card for composer file attachments.
/// - [ChatInAppNotificationBanner]: Glassmorphic floating toast notification banner.
/// - [showChatAssistantPermissionDialog]: Reusable system overlay permission dialog.

// ─────────────────────────────────────────────────────────────────────────────
// 1. Animated Heart
// ─────────────────────────────────────────────────────────────────────────────

/// Animated Heart with a heartbeat pulse and breathing glow effect.
/// Used in chat empty states, affection milestones, or love reactions.
class ChatAnimatedHeart extends StatefulWidget {
  final double size;
  final double iconSize;
  final Color? color;
  final Duration pulseDuration;
  final Duration glowDuration;

  const ChatAnimatedHeart({
    super.key,
    this.size = 90.0,
    this.iconSize = 38.0,
    this.color,
    this.pulseDuration = const Duration(milliseconds: 900),
    this.glowDuration = const Duration(milliseconds: 1800),
  });

  @override
  State<ChatAnimatedHeart> createState() => _ChatAnimatedHeartState();
}

class _ChatAnimatedHeartState extends State<ChatAnimatedHeart>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _glowCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    // Heartbeat double-pulse: dum-dum pause dum-dum...
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: widget.pulseDuration,
    )..repeat();

    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 1.0), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.13), weight: 13),
      TweenSequenceItem(tween: Tween(begin: 1.13, end: 1.0), weight: 55),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Slow glow breathe
    _glowCtrl = AnimationController(vsync: this, duration: widget.glowDuration)
      ..repeat(reverse: true);

    _opacityAnim = Tween<double>(
      begin: 0.30,
      end: 0.75,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? Theme.of(context).primaryColor;
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _glowCtrl]),
      builder: (_, _) => Transform.scale(
        scale: _scaleAnim.value,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: effectiveColor.withValues(
                  alpha: _opacityAnim.value * 0.55,
                ),
                blurRadius: 20.0,
                spreadRadius: 2.0,
              ),
            ],
            gradient: RadialGradient(
              colors: [
                effectiveColor.withValues(alpha: 0.22),
                effectiveColor.withValues(alpha: 0.04),
              ],
            ),
            border: Border.all(
              color: effectiveColor.withValues(
                alpha: _opacityAnim.value * 0.65,
              ),
              width: 1.8,
            ),
          ),
          child: Icon(
            Icons.favorite_rounded,
            color: effectiveColor.withValues(alpha: 0.88),
            size: widget.iconSize,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Typing Indicator
// ─────────────────────────────────────────────────────────────────────────────

/// Clean 3-dot bounce indicator indicating the AI companion is typing.
class ChatTypingIndicator extends StatefulWidget {
  final int dotCount;
  final double dotSize;
  final double bounceHeight;
  final Color? dotColor;
  final Color? backgroundColor;

  const ChatTypingIndicator({
    super.key,
    this.dotCount = 3,
    this.dotSize = 7.0,
    this.bounceHeight = 6.0,
    this.dotColor,
    this.backgroundColor,
  });

  @override
  State<ChatTypingIndicator> createState() => _ChatTypingIndicatorState();
}

class _ChatTypingIndicatorState extends State<ChatTypingIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _anims = List.generate(widget.dotCount, (i) {
      final step = 0.5 / (widget.dotCount > 1 ? (widget.dotCount - 1) : 1);
      final start = (i * step * 0.6).clamp(0.0, 0.6);
      final end = (start + 0.4).clamp(0.0, 1.0);

      return TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 0.0,
            end: -widget.bounceHeight,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 50,
        ),
        TweenSequenceItem(
          tween: Tween<double>(
            begin: -widget.bounceHeight,
            end: 0.0,
          ).chain(CurveTween(curve: Curves.easeIn)),
          weight: 50,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _animCtrl,
          curve: Interval(start, end, curve: Curves.easeInOut),
        ),
      );
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDotColor =
        widget.dotColor ??
        Theme.of(context).primaryColor.withValues(alpha: 0.8);
    final effectiveBgColor =
        widget.backgroundColor ?? Colors.white.withValues(alpha: 0.07);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(widget.dotCount, (i) {
          return AnimatedBuilder(
            animation: _anims[i],
            builder: (_, _) => Transform.translate(
              offset: Offset(0, _anims[i].value),
              child: Container(
                width: widget.dotSize,
                height: widget.dotSize,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: effectiveDotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Mini Music Player Bar
// ─────────────────────────────────────────────────────────────────────────────

/// Mini floating music player bar that automatically hides after being paused.
class ChatMiniMusicPlayerBar extends StatefulWidget {
  final Duration autoHideDuration;

  const ChatMiniMusicPlayerBar({
    super.key,
    this.autoHideDuration = const Duration(seconds: 20),
  });

  @override
  State<ChatMiniMusicPlayerBar> createState() => _ChatMiniMusicPlayerBarState();
}

class _ChatMiniMusicPlayerBarState extends State<ChatMiniMusicPlayerBar> {
  Timer? _hideTimer;
  bool _visible = true;
  bool? _lastPlaying;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _onPlayingChanged(bool playing) {
    if (!mounted) return;
    if (playing) {
      _hideTimer?.cancel();
      if (!_visible) setState(() => _visible = true);
    } else {
      _hideTimer?.cancel();
      _hideTimer = Timer(widget.autoHideDuration, () {
        if (mounted) setState(() => _visible = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = MusicPlayerService.instance;
    return ValueListenableBuilder<SongModel?>(
      valueListenable: svc.currentSong,
      builder: (context, song, _) {
        if (song == null) return const SizedBox.shrink();
        if (!_visible) return const SizedBox.shrink();
        return ValueListenableBuilder<bool>(
          valueListenable: svc.isPlaying,
          builder: (context, playing, _) {
            if (_lastPlaying != playing) {
              _lastPlaying = playing;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _onPlayingChanged(playing),
              );
            }
            return AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              child: Container(
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1A1225),
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.08),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.18),
                      ),
                      child: Icon(
                        playing
                            ? Icons.equalizer_rounded
                            : Icons.music_note_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            playing
                                ? '\u266a Now Playing'
                                : '\u23f8 Paused — vanishes in ${widget.autoHideDuration.inSeconds}s',
                            style: GoogleFonts.outfit(
                              color: playing
                                  ? Theme.of(context).colorScheme.primary
                                        .withValues(alpha: 0.80)
                                  : Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 26,
                      ),
                      onPressed: playing ? svc.pause : svc.play,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: Colors.white54,
                        size: 22,
                      ),
                      onPressed: svc.skipToNext,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white24,
                        size: 16,
                      ),
                      onPressed: () {
                        _hideTimer?.cancel();
                        if (!mounted) return;
                        setState(() => _visible = false);
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Image Attachment Preview
// ─────────────────────────────────────────────────────────────────────────────

/// Thumbnail preview pill for an attached image before sending in chat.
class ChatImageAttachmentPreview extends StatelessWidget {
  final File imageFile;
  final VoidCallback onRemove;
  final double size;
  final Color? accentColor;

  const ChatImageAttachmentPreview({
    super.key,
    required this.imageFile,
    required this.onRemove,
    this.size = 82.0,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final primary = accentColor ?? Theme.of(context).colorScheme.primary;
    final tokens = context.appTokens;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform.scale(
        scale: v,
        child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  primary.withValues(alpha: 0.14),
                  Colors.white.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: primary.withValues(alpha: 0.18),
                width: 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.12),
                  blurRadius: 14,
                  spreadRadius: -6,
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.file(
                    imageFile,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: -8,
                  right: -8,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticGate.run(HapticFeedback.selectionClick);
                      onRemove();
                    },
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary, LauncherColors.accentSoft],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.panelElevated,
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.35),
                            blurRadius: 10,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.image_rounded,
                          color: Colors.white.withValues(alpha: 0.85),
                          size: 10,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Attached',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. In-App Notification Banner
// ─────────────────────────────────────────────────────────────────────────────

/// Floating notification pill overlay for ephemeral chat alerts (e.g. affection gain, pinned messages).
class ChatInAppNotificationBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const ChatInAppNotificationBanner({
    super.key,
    required this.message,
    this.icon = Icons.notifications_active_rounded,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final primary = Theme.of(context).primaryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.panelElevated.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: primary.withValues(alpha: 0.35),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: tokens.shadowColor,
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: primary.withValues(alpha: 0.15),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: primary, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onDismiss != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onDismiss,
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white54,
                  size: 16,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. Assistant Permission Dialog Helper
// ─────────────────────────────────────────────────────────────────────────────

/// Shows a stylized modal explaining why "Display over other apps" is needed
/// for the floating assistant overlay.
Future<bool?> showChatAssistantPermissionDialog(
  BuildContext context, {
  String? waifuName,
}) {
  final companionName = waifuName ?? WaifuProfiles.current.name;
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1A0B2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(
            Icons.layers_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Text(
            'Overlay Permission',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 18,
            ),
          ),
        ],
      ),
      content: Text(
        '$companionName needs "Display over other apps" permission to show the assistant popup while you use other apps.\n\nTap "Allow" to open Settings and enable it.',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          fontSize: 14,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            'Not Now',
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.54),
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Allow',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Type aliases for seamless backward compatibility
// ─────────────────────────────────────────────────────────────────────────────
typedef AnimatedHeart = ChatAnimatedHeart;
typedef TypingIndicator = ChatTypingIndicator;
typedef MiniMusicPlayerBar = ChatMiniMusicPlayerBar;
