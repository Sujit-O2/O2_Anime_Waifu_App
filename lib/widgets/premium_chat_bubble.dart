import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/widgets/chat/bubble_image_prefetch.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Timeout for a single media (audio/video) download to disk.
const Duration _mediaDownloadTimeout = Duration(seconds: 30);

/// L2 — streams a media download straight to disk.
///
/// Shared by [_InlineAudioPlayer] and [_InlineVideoPlayer] so neither buffers the
/// whole payload in memory (a single `.bodyBytes` read of a 40 MB clip is an
/// easy OOM on low-end Android). Both the HTTP body and the local-file copy are
/// piped chunk-by-chunk into the destination file.
///
/// Throws (after deleting the partial file) on a non-2xx response, a timeout or
/// any IO error so callers can surface a single "Download failed" SnackBar.
Future<File> _downloadMediaToFile(
  String url, {
  required String filePrefix,
  required String extension,
  bool preferExternalStorage = true,
}) async {
  final Directory baseDir;
  if (preferExternalStorage && Platform.isAndroid) {
    baseDir =
        await getExternalStorageDirectory() ?? await getTemporaryDirectory();
  } else {
    baseDir = await getTemporaryDirectory();
  }
  await baseDir.create(recursive: true);
  final file = File(
    '${baseDir.path}/${filePrefix}_${DateTime.now().millisecondsSinceEpoch}.$extension',
  );

  IOSink? sink;
  try {
    sink = file.openWrite();
    if (url.startsWith('/')) {
      await File(url).openRead().pipe(sink).timeout(_mediaDownloadTimeout);
    } else {
      final request = http.Request('GET', Uri.parse(url));
      final response = await secureHttpClient
          .send(request)
          .timeout(_mediaDownloadTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
      }
      await response.stream.pipe(sink).timeout(_mediaDownloadTimeout);
    }
    return file;
  } catch (_) {
    // Never leave a half-written file behind for the "saved images" scanners.
    try {
      if (await file.exists()) await file.delete();
    } catch (e, st) {
      AppLogger.debug('MediaDownload', 'Partial cleanup failed: $e', e, st);
    }
    rethrow;
  } finally {
    // `IOSink.close()` flushes buffered chunks and is safe to call even when
    // the pipe already errored — without it a failed download leaks an FD.
    await sink?.close();
  }
}

/// ═══════════════════════════════════════════════════════════════════════════
/// PREMIUM CHAT BUBBLE — Smooth animations, perfect alignment, polished look
/// ═══════════════════════════════════════════════════════════════════════════

class PremiumChatBubble extends StatefulWidget {
  // TODO: Ensure AnimationControllers are disposed

  final ChatMessage message;
  final bool showTimestamp;
  final double fontSize;
  final VoidCallback? onLongPress;
  final VoidCallback? onReact;
  final bool isSelected;

  /// Pass true only for freshly inserted messages. Old messages skip the
  /// animation entirely, saving one AnimationController per historical bubble.
  final bool isNew;

  const PremiumChatBubble({
    super.key,
    required this.message,
    this.showTimestamp = false,
    this.fontSize = 14,
    this.onLongPress,
    this.onReact,
    this.isSelected = false,
    this.isNew = false,
  });

  @override
  State<PremiumChatBubble> createState() => _PremiumChatBubbleState();
}

class _PremiumChatBubbleState extends State<PremiumChatBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _scaleAnim;

  /// L8: bumped on every retry so the attachment widget is rebuilt with a fresh
  /// `CachedNetworkImageProvider` instead of re-resolving the broken one.
  int _imageRetryToken = 0;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _scaleAnim = Tween<double>(
      begin: 0.96,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    if (widget.isNew) {
      _animCtrl.forward();
    } else {
      // Old message — skip animation, jump straight to final state
      _animCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final isUser = widget.message.role == 'user';

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isUser ? 60 : 10,
              4,
              isUser ? 10 : 60,
              4,
            ),
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onLongPress: widget.onLongPress,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(22),
                        topRight: const Radius.circular(22),
                        bottomLeft: Radius.circular(isUser ? 22 : 6),
                        bottomRight: Radius.circular(isUser ? 6 : 22),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isUser
                              ? theme.colorScheme.primary.withValues(alpha: 0.3)
                              : theme.colorScheme.primary.withValues(
                                  alpha: 0.1,
                                ),
                          blurRadius: isUser ? 18 : 12,
                          offset: const Offset(0, 4),
                          spreadRadius: isUser ? -2 : -3,
                        ),
                        if (!isUser)
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.06,
                            ),
                            blurRadius: 24,
                            offset: const Offset(-2, 0),
                            spreadRadius: 0,
                          ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(22),
                        topRight: const Radius.circular(22),
                        bottomLeft: Radius.circular(isUser ? 22 : 6),
                        bottomRight: Radius.circular(isUser ? 6 : 22),
                      ),
                      child: isUser
                          ? _buildUserBubble(theme, tokens)
                          // L3: Removed BackdropFilter (huge GPU overdraw). AI bubble container already has panel color.
                          : _buildAIBubble(theme, tokens),
                    ),
                  ),
                ),
                // end bubble
                if (widget.showTimestamp)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 6, right: 6),
                    child: Text(
                      _formatTimestamp(context, widget.message.timestamp),
                      style: GoogleFonts.outfit(
                        color: tokens.textSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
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

  Widget _buildImage(BuildContext context) {
    final imageUrl = widget.message.imageUrl;
    final imagePath = widget.message.imagePath;

    // L4: the bubble never paints this image larger than 75% of the screen, so
    // decode at most that many physical pixels. Without a bound the engine
    // decodes the full-resolution source into memory (a 4000px selfie is
    // ~64 MB of RGBA) only to shrink it into a ~300pt box.
    final maxDisplayExtent = MediaQuery.sizeOf(context).width * 0.75;
    final decodeWidth = decodePixelsForSize(
      maxDisplayExtent,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );

    // L22: warm the provider this bubble is about to need so scrolling to the
    // next bubble (same avatar) or reopening the chat does not re-decode.
    final prefetch = <BubbleImagePrefetch>[
      if (imageUrl != null)
        BubbleImagePrefetch(
          key: 'bubble-attach:$imageUrl:$decodeWidth',
          provider: bubbleNetworkImageProvider(
            imageUrl,
            decodeWidth: decodeWidth,
          ),
        ),
      if (imagePath != null && imagePath.startsWith('assets/'))
        BubbleImagePrefetch(
          key: 'bubble-asset:$imagePath:$decodeWidth',
          // Same ResizeImage wrapper the framework applies for `cacheWidth`, so
          // warming and painting share one ImageCache entry.
          provider: ResizeImage(AssetImage(imagePath), width: decodeWidth),
        ),
    ];
    if (prefetch.isNotEmpty) precacheBubbleImages(context, prefetch);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      constraints: BoxConstraints(
        maxWidth: maxDisplayExtent,
        maxHeight: maxDisplayExtent,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: imageUrl != null
            ? CachedNetworkImage(
                // L8: bumping the key rebuilds the provider from scratch so a
                // retry after a failure is a genuine refetch, not a cache hit
                // on the broken entry.
                key: ValueKey<String>('bubble-img-$imageUrl-$_imageRetryToken'),
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                memCacheWidth: decodeWidth,
                memCacheHeight: decodeWidth,
                placeholder: (context, url) => Container(
                  height: 200,
                  // #89: Theme-driven placeholder instead of hardcoded grey[800].
                  color: Theme.of(context).cardColor,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) =>
                    _ImageLoadError(onRetry: _retryImageLoad),
              )
            : imagePath != null
            ? Image.asset(
                imagePath,
                // L4: same decode budget as the network path.
                cacheWidth: decodeWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 200,
                  color: Theme.of(context).cardColor,
                  child: Icon(
                    Icons.error_outline,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  /// L8: drop the failed entry from both the disk cache and the [ImageCache],
  /// then rebuild with a new token so the next frame really re-downloads.
  Future<void> _retryImageLoad() async {
    final url = widget.message.imageUrl;
    if (url == null) return;
    try {
      await CachedNetworkImage.evictFromCache(url);
    } catch (e, st) {
      AppLogger.debug('BubbleImage', 'evictFromCache failed: $e', e, st);
    }
    if (mounted) setState(() => _imageRetryToken++);
  }

  Widget _buildUserBubble(ThemeData theme, AppDesignTokens tokens) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        // #89: Use theme tokens instead of hardcoded premium pinks — respects dark/light & custom accent.
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.secondary,
            tokens.tertiary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
        ),
        border: widget.isSelected
            ? Border.all(color: theme.colorScheme.primary, width: 2.5)
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message.imageUrl != null ||
              widget.message.imagePath != null)
            _buildImage(context),
          if (widget.message.audioUrl != null)
            _InlineAudioPlayer(url: widget.message.audioUrl!),
          if (widget.message.videoUrl != null)
            _InlineVideoPlayer(url: widget.message.videoUrl!),
          if (widget.message.content.isNotEmpty)
            SelectableText(
              widget.message.content,
              textAlign: TextAlign.start,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onPrimary,
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w500,
                height: 1.6,
                letterSpacing: 0.2,
              ),
            ),
          if (widget.message.reaction != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onPrimary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.onPrimary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  widget.message.reaction!,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAIBubble(ThemeData theme, AppDesignTokens tokens) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        // #194: use tokens.panel instead of hardcoded white
        color: tokens.panel.withValues(alpha: 0.92),
        border: widget.isSelected
            ? Border.all(color: theme.colorScheme.primary, width: 2.5)
            : Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 1.5,
              ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message.imageUrl != null ||
              widget.message.imagePath != null)
            _buildImage(context),
          if (widget.message.audioUrl != null)
            _InlineAudioPlayer(url: widget.message.audioUrl!),
          if (widget.message.videoUrl != null)
            _InlineVideoPlayer(url: widget.message.videoUrl!),
          if (widget.message.content.isNotEmpty)
            SelectableText(
              widget.message.content,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.95),
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w500,
                height: 1.6,
                letterSpacing: 0.2,
              ),
            ),
          if (widget.message.reaction != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  widget.message.reaction!,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(BuildContext context, DateTime timestamp) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.isNegative || diff.inMinutes < 1) {
      return l10n.justNow;
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return l10n.yesterday;
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

/// L8 — themed broken-image placeholder with an explicit retry affordance.
///
/// A dead `Icon(Icons.error_outline)` gave the user no way out: the only
/// recovery was scrolling the bubble out of the cache and back. This keeps the
/// existing placeholder footprint (200pt tall, card-coloured) so the bubble
/// layout does not jump when an image fails.
class _ImageLoadError extends StatelessWidget {
  // TODO: Ensure AnimationControllers are disposed

  final VoidCallback onRetry;

  const _ImageLoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return Container(
      height: 200,
      color: theme.cardColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, color: muted, size: 30),
            const SizedBox(height: 8),
            Text(
              'Image unavailable',
              style: GoogleFonts.outfit(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () {
                O2Haptics.light();
                onRetry();
              },
              icon: Icon(
                Icons.refresh_rounded,
                color: tokens.glowColor,
                size: 18,
              ),
              label: Text(
                'Retry',
                style: GoogleFonts.outfit(
                  color: tokens.glowColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PremiumTypingIndicator extends StatefulWidget {
  // TODO: Ensure AnimationControllers are disposed

  const PremiumTypingIndicator({super.key});

  @override
  State<PremiumTypingIndicator> createState() => _PremiumTypingIndicatorState();
}

/// Shared "the waifu is composing a reply" accessibility label (L21).
///
/// These chat widgets are hardcoded-English throughout (see the timestamps and
/// "Generated Video"/"Generated Music" labels above), so this stays a literal
/// instead of adding a key to all four ARB files.
const String kWaifuTypingSemanticsLabel = 'Waifu is typing…';

/// L20 — one controller, one builder, three staggered dots.
///
/// The previous version ran three `AnimatedBuilder`s (plus a `FadeTransition`
/// ticking the whole bubble) off the same controller, so each dot rebuilt its
/// own subtree every frame. Now a single [ListenableBuilder] paints all three
/// dots, and the stagger is expressed once as per-dot [Interval]s over one
/// [CurvedAnimation].
class _PremiumTypingIndicatorState extends State<PremiumTypingIndicator>
    with SingleTickerProviderStateMixin {
  static const Duration _cycle = Duration(milliseconds: 1400);
  static const int _dotCount = 3;

  late final AnimationController _controller;

  /// `Interval`s pre-computed once instead of hand-rolled `index * 0.25` maths
  /// inside every builder pass.
  late final List<Animation<double>> _dotPulses;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle);
    _dotPulses = _buildDotPulses(_controller);
  }

  static List<Animation<double>> _buildDotPulses(Animation<double> parent) {
    // Each dot owns 1/_dotCount of the cycle, offset by its index, so the
    // three pulses travel left→right exactly once per cycle with no overlap.
    const span = 1.0 / _dotCount;
    return List<Animation<double>>.generate(_dotCount, (index) {
      final start = index * span;
      return CurvedAnimation(
        parent: parent,
        curve: Interval(start, start + span, curve: Curves.easeInOut),
      );
    });
  }

  /// L20 — honour "reduce motion" / disabled animations by rendering a static
  /// indicator (all dots at rest) instead of looping an animation the user
  /// asked the platform not to run.
  ///
  /// Called from [didChangeDependencies] (never [initState] — `MediaQuery.of` is
  /// an inherited-widget dependency) so it also re-evaluates when the user
  /// flips the OS "remove animations" setting while the page is alive.
  void _syncMotionPreference() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      if (_controller.isAnimating) {
        _controller.stop();
        _controller.value = 0;
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotionPreference();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      // L21: one announcement for the whole indicator — the dots themselves are
      // decorative and would otherwise be exposed as three empty nodes.
      label: kWaifuTypingSemanticsLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 60, 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tokens.panelElevated, tokens.panel],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomLeft: Radius.circular(6),
                bottomRight: Radius.circular(22),
              ),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            // L20: single rebuild per frame for all three dots. With animations
            // disabled the controller never advances, so this still renders one
            // static frame (and simply does not tick again).
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(_dotCount, (index) {
                    final pulse = reduceMotion ? 0.5 : _dotPulses[index].value;
                    final scale = 0.6 + pulse * 0.4;
                    final opacity = 0.3 + pulse * 0.7;
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        margin: EdgeInsets.only(left: index > 0 ? 8 : 0),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary.withValues(
                            alpha: opacity,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: opacity * 0.4,
                              ),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class QuickReplyChips extends StatefulWidget {
  // TODO: Ensure AnimationControllers are disposed

  final List<String> replies;
  final Function(String) onReplyTap;

  const QuickReplyChips({
    super.key,
    required this.replies,
    required this.onReplyTap,
  });

  @override
  State<QuickReplyChips> createState() => _QuickReplyChipsState();
}

class _QuickReplyChipsState extends State<QuickReplyChips>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 400 + widget.replies.length * 60),
    );

    _slideAnimations = List.generate(
      widget.replies.length,
      (i) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(i * 0.1, 0.6 + i * 0.1, curve: Curves.easeOutCubic),
        ),
      ),
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant QuickReplyChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.replies != oldWidget.replies) {
      _controller.reset();
      _slideAnimations = List.generate(
        widget.replies.length,
        (i) => Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(i * 0.1, 0.6 + i * 0.1, curve: Curves.easeOutCubic),
          ),
        ),
      );
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.replies.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: widget.replies.asMap().entries.map((entry) {
          final index = entry.key;
          final reply = entry.value;

          return Padding(
            padding: EdgeInsets.only(
              right: index == widget.replies.length - 1 ? 0 : 8.0,
            ),
            child: AnimatedBuilder(
              animation: _slideAnimations[index],
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, 10 * (1 - _slideAnimations[index].value)),
                  child: Opacity(
                    opacity: _slideAnimations[index].value,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticGate.run(HapticFeedback.selectionClick);
                          widget.onReplyTap(reply);
                        },
                        borderRadius: BorderRadius.circular(20),
                        splashColor: theme.colorScheme.primary.withValues(
                          alpha: 0.2,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                theme.colorScheme.primary.withValues(
                                  alpha: 0.18,
                                ),
                                theme.colorScheme.primary.withValues(
                                  alpha: 0.06,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.35,
                              ),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.08,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            reply,
                            style: GoogleFonts.outfit(
                              color: theme.colorScheme.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inline Audio Player — shown inside chat bubble when audioUrl is set
// ─────────────────────────────────────────────────────────────────────────────
class _InlineAudioPlayer extends StatefulWidget {
  // TODO: Ensure AnimationControllers are disposed

  final String url;
  const _InlineAudioPlayer({required this.url});

  @override
  State<_InlineAudioPlayer> createState() => _InlineAudioPlayerState();
}

class _InlineAudioPlayerState extends State<_InlineAudioPlayer>
    with AutomaticKeepAliveClientMixin {
  // TODO: Ensure AnimationControllers are disposed

  // L1: Shared player to prevent MediaPlayer instance limits on Android
  static final AudioPlayer _sharedPlayer = AudioPlayer();
  static String? _currentUrl;
  bool _isPlaying = false;
  Duration _pos = Duration.zero;
  Duration _total = Duration.zero;
  bool _downloading = false;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool get _isActive => _currentUrl == widget.url;

  @override
  bool get wantKeepAlive => _isActive && _isPlaying;

  @override
  void initState() {
    super.initState();
    _subscriptions.add(
      _sharedPlayer.playerStateStream.listen((s) {
        if (mounted && _isActive) {
          setState(() {
            
            _isPlaying = s.playing;
            updateKeepAlive();
          });
        } else if (mounted && _isPlaying) {
          setState(() {
            _isPlaying = false;
            updateKeepAlive();
          });
        }
      }),
    );
    _subscriptions.add(
      _sharedPlayer.positionStream.listen((p) {
        if (mounted && _isActive) setState(() => _pos = p);
      }),
    );
    _subscriptions.add(
      _sharedPlayer.durationStream.listen((d) {
        if (mounted && _isActive && d != null) setState(() => _total = d);
      }),
    );
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    // Do NOT dispose _sharedPlayer, just stop if this bubble was playing
    if (_isActive) {
      _sharedPlayer.stop();
      _currentUrl = null;
    }
    super.dispose();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  Future<void> _download() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      // L2: streamed to disk by the shared helper — never `.bodyBytes` in RAM.
      final file = await _downloadMediaToFile(
        widget.url,
        filePrefix: 'o2_music',
        extension: 'mp3',
        preferExternalStorage: true,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to ${file.path}'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.warn('AudioDownload', 'Failed: $e', e, st);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        // #193: use theme tokens instead of hardcoded purple
        gradient: LinearGradient(
          colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.music_note_rounded,
                color: Colors.amberAccent,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).generatedMusic,
                  style:
                      (Theme.of(context).textTheme.labelMedium ??
                              const TextStyle())
                          .copyWith(
                            color: theme.colorScheme.onPrimary.withValues(
                              alpha: 0.85,
                            ),
                            fontSize:
                                Theme.of(
                                  context,
                                ).textTheme.labelMedium?.fontSize ??
                                12,
                          ),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: _downloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.amberAccent,
                        ),
                      )
                    : const Icon(
                        Icons.download_rounded,
                        color: Colors.amberAccent,
                        size: 20,
                      ),
                onPressed: () {
                  O2Haptics.light(); // L19: save-to-disk is a destructive-free but
                  _download(); // still physical action — give it feedback.
                },
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              activeTrackColor: Colors.amberAccent,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.amberAccent,
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: _total.inSeconds > 0
                  ? _pos.inSeconds.toDouble().clamp(
                      0,
                      _total.inSeconds.toDouble(),
                    )
                  : 0,
              max: _total.inSeconds > 0 ? _total.inSeconds.toDouble() : 1,
              onChanged: (v) {
                if (_isActive) _sharedPlayer.seek(Duration(seconds: v.round()));
              },
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _fmt(_pos),
                style:
                    (Theme.of(context).textTheme.labelSmall ??
                            const TextStyle())
                        .copyWith(
                          color: theme.colorScheme.onPrimary.withValues(
                            alpha: 0.6,
                          ),
                          fontSize:
                              Theme.of(
                                context,
                              ).textTheme.labelSmall?.fontSize ??
                              10,
                        ),
              ),
              Semantics(
                label: _isPlaying ? 'Pause audio' : 'Play audio',
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    if (_isPlaying) {
                      await _sharedPlayer.pause();
                    } else {
                      _currentUrl = widget.url;
                      if (widget.url.startsWith('/')) {
                        await _sharedPlayer.setFilePath(widget.url);
                      } else {
                        await _sharedPlayer.setUrl(widget.url);
                      }
                      await _sharedPlayer.play();
                    }
                  },
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_filled_rounded,
                      color: Colors.amberAccent,
                      size: 36,
                    ),
                  ),
                ),
              ),
              Text(
                _fmt(_total),
                style:
                    (Theme.of(context).textTheme.labelSmall ??
                            const TextStyle())
                        .copyWith(
                          color: theme.colorScheme.onPrimary.withValues(
                            alpha: 0.6,
                          ),
                          fontSize:
                              Theme.of(
                                context,
                              ).textTheme.labelSmall?.fontSize ??
                              10,
                        ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inline Video Player — shown inside chat bubble when videoUrl is set
// ─────────────────────────────────────────────────────────────────────────────
class _InlineVideoPlayer extends StatefulWidget {
  // TODO: Ensure AnimationControllers are disposed

  final String url;
  const _InlineVideoPlayer({required this.url});

  @override
  State<_InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<_InlineVideoPlayer> {
  // TODO: Ensure AnimationControllers are disposed

  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final ctrl = widget.url.startsWith('/')
          ? VideoPlayerController.file(File(widget.url))
          : VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await ctrl.initialize();
      unawaited(ctrl.setLooping(true));
      if (mounted)
        setState(() {
          _ctrl = ctrl;
          _initialized = true;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _initialized = false;
        });
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      // L2: was `readAsBytes()` / `.bodyBytes` — a 40 MB clip decoded into a
      // single Uint8List. Now streamed straight to disk by the shared helper.
      final file = await _downloadMediaToFile(
        widget.url,
        filePrefix: 'o2_video',
        extension: 'mp4',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to ${file.path}'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.warn('VideoDownload', 'Failed: $e', e, st);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: tokens.panel,
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          if (!_initialized)
            const SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(
                  color: Colors.deepPurpleAccent,
                ),
              ),
            )
          else
            AspectRatio(
              aspectRatio: _ctrl!.value.aspectRatio,
              child: VideoPlayer(_ctrl!),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(
                  Icons.videocam_rounded,
                  color: Colors.deepPurpleAccent,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Generated Video',
                    style:
                        (Theme.of(context).textTheme.labelSmall ??
                                const TextStyle())
                            .copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                              fontSize:
                                  Theme.of(
                                    context,
                                  ).textTheme.labelSmall?.fontSize ??
                                  11,
                            ),
                  ),
                ),
                if (_initialized)
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: Icon(
                      _ctrl!.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.deepPurpleAccent,
                      size: 22,
                    ),
                    onPressed: () => setState(() {
                      _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play();
                    }),
                  ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: _downloading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.deepPurpleAccent,
                          ),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          color: Colors.deepPurpleAccent,
                          size: 20,
                        ),
                  onPressed: () {
                    O2Haptics.light(); // L19 — same as the audio download above.
                    _download();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
