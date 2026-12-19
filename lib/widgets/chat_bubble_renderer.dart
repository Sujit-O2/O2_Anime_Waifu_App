import 'dart:io';
import 'dart:math' as math;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:provider/provider.dart';

import '../core/providers/theme_provider.dart';
import '../core/widgets/optimized_image.dart';
import '../utils/highlight_text.dart';
import '../utils/o2_haptics.dart';
import 'chat/bubble_image_prefetch.dart';
import 'chat/markdown_message_body.dart';

String formatChatTime(DateTime? time) {
  if (time == null) return '';
  final now = DateTime.now();
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
  return '${time.day}/${time.month} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

const _userBubbleDeep = Color(0xFF2E0716);
const _userBubbleBase = Color(0xFF4A0E29);
const _userBubbleLight = Color(0xFF6B1538);

class ChatBubbleRenderer extends StatelessWidget {
  final ChatMessage msg;
  final bool isGhost;
  final double chatFontSize;
  final String chatSearchQuery;
  final Set<String> selectedMessageIds;
  final bool isMultiSelectMode;
  final VoidCallback onEnterMultiSelectMode;
  final ValueChanged<String> onToggleMessageSelection;
  final ValueChanged<ChatMessage> onTogglePin;
  final void Function(BuildContext context, ChatMessage msg)
  onShowReactionPicker;
  final ValueChanged<String> onShowNotification;
  final ValueChanged<String> onDownloadImage;
  final String chatImageAsset;
  final String? effectiveChatCustomPath;
  final ImageProvider Function({
    required String assetPath,
    required String? customPath,
  })
  imageProviderFor;

  /// L15 — retry affordance for a user message whose send failed.
  ///
  /// Shown only for `CONNECTION_SYNC_ERROR:` bubbles (the same convention the
  /// error styling already uses) belonging to the user, i.e. exactly the
  /// optimistic messages that never reached the server.
  final ValueChanged<ChatMessage>? onRetryFailedMessage;

  final ValueChanged<ChatMessage>? onCopyMessage;
  final ValueChanged<ChatMessage>? onEditMessage;
  final ValueChanged<ChatMessage>? onDeleteMessage;
  final ValueChanged<ChatMessage>? onShareMessage;
  final ValueChanged<ChatMessage>? onRegenerateResponse;

  const ChatBubbleRenderer({
    super.key,
    required this.msg,
    required this.isGhost,
    required this.chatFontSize,
    required this.chatSearchQuery,
    required this.selectedMessageIds,
    required this.isMultiSelectMode,
    required this.onEnterMultiSelectMode,
    required this.onToggleMessageSelection,
    required this.onTogglePin,
    required this.onShowReactionPicker,
    required this.onShowNotification,
    required this.onDownloadImage,
    required this.chatImageAsset,
    required this.effectiveChatCustomPath,
    required this.imageProviderFor,
    this.onRetryFailedMessage,
    this.onCopyMessage,
    this.onEditMessage,
    this.onDeleteMessage,
    this.onShareMessage,
    this.onRegenerateResponse,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = msg.role == 'user';
    if (msg.role == 'system') return const SizedBox.shrink();

    final mode = context.watch<ThemeProvider>().mode;
    final style = AppThemes.getStyle(mode);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    final primary = colors.primary;

    final messageLength = msg.content.trim().runes.length;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final normalizedLength = (messageLength.clamp(0, 220)).toDouble() / 220.0;
    final widthFactor =
        0.54 + Curves.easeOut.transform(normalizedLength) * 0.30;
    final minBubbleWidth = msg.imageUrl != null ? 260.0 : 170.0;

    final maxW = math.max(
      minBubbleWidth,
      math.min(screenWidth * widthFactor, screenWidth * 0.78),
    );

    // L22 — warm the images this bubble (and therefore the *next* AI bubble,
    // which reuses the same avatar) is about to need. Fire-and-forget from
    // build: it never blocks layout and never throws into the widget tree.
    // See lib/widgets/chat/bubble_image_prefetch.dart for why there is no
    // "next expression" lookup to do here.
    final avatarProvider = imageProviderFor(
      assetPath: chatImageAsset,
      customPath: effectiveChatCustomPath,
    );
    final mediaQuery = MediaQuery.of(context);
    final avatarDecodeWidth = decodePixelsForSize(
      32,
      devicePixelRatio: mediaQuery.devicePixelRatio,
    );
    final prefetch = <BubbleImagePrefetch>[
      BubbleImagePrefetch(
        // Keyed on the resolved outfit rather than the message id: the avatar is
        // shared by every AI bubble, so it is warmed exactly once per session.
        key: 'avatar:$chatImageAsset|${effectiveChatCustomPath ?? ''}',
        // Matches the widget's own `cacheWidth` (the framework wraps the
        // provider in the same `ResizeImage`), so warming and painting share a
        // single ImageCache entry instead of decoding the full-size source.
        provider: ResizeImage(avatarProvider, width: avatarDecodeWidth),
      ),
      if (msg.imageUrl != null)
        BubbleImagePrefetch(
          key: 'attach-net:${msg.imageUrl}',
          // Exactly the provider the bubble paints (`Image.network` below), so
          // the warm entry *is* the entry the bubble resolves — scrolling a
          // freshly appended attachment into view costs zero network.
          provider: NetworkImage(msg.imageUrl!),
        ),
      if (msg.imagePath != null && msg.imagePath!.isNotEmpty)
        BubbleImagePrefetch(
          key: 'attach-file:${msg.imagePath}',
          provider: FileImage(File(msg.imagePath!)),
        ),
    ];
    precacheBubbleImages(context, prefetch);

    final radius = BorderRadius.only(
      topLeft: Radius.circular(style.cornerRadius),
      topRight: Radius.circular(style.cornerRadius),
      bottomLeft: isUser
          ? Radius.circular(style.cornerRadius)
          : Radius.circular(style.sharpCorner),
      bottomRight: isUser
          ? Radius.circular(style.sharpCorner)
          : Radius.circular(style.cornerRadius),
    );

    final isError = msg.content.contains('CONNECTION_SYNC_ERROR');
    final scaffold = theme.scaffoldBackgroundColor;

    // L15: only the *user's* failed send is retryable.
    final showRetry = isError && isUser && onRetryFailedMessage != null;
    final hasMessageActions =
        onCopyMessage != null ||
        onEditMessage != null ||
        onDeleteMessage != null ||
        onShareMessage != null ||
        onRegenerateResponse != null;

    Color bubbleReadabilityColor() {
      Color tone;
      switch (style.bubbleStyle) {
        case BubbleStyle.terminal:
          tone = Color.alphaBlend(
            Colors.black.withValues(alpha: 0.30),
            scaffold,
          );
          break;
        case BubbleStyle.outlined:
          final fill = isUser
              ? _userBubbleBase.withValues(alpha: isGhost ? 0.55 : 0.86)
              : Colors.black.withValues(alpha: isGhost ? 0.16 : 0.26);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.luxury:
          final fill = isUser
              ? _userBubbleBase.withValues(alpha: isGhost ? 0.72 : 0.96)
              : const Color(
                  0xFF151004,
                ).withValues(alpha: isGhost ? 0.85 : 0.96);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.solid:
          final fill = isUser
              ? _userBubbleBase.withValues(alpha: isGhost ? 0.65 : 0.96)
              : Colors.white.withValues(alpha: 0.09);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.glassmorphic:
          final fill = isUser
              ? _userBubbleBase.withValues(alpha: isGhost ? 0.50 : 0.88)
              : Colors.black.withValues(alpha: isGhost ? 0.18 : 0.34);
          tone = Color.alphaBlend(fill, scaffold);
          break;
      }
      return tone;
    }

    final bubbleTone = bubbleReadabilityColor();
    final onBubble = isUser
        ? (ThemeData.estimateBrightnessForColor(bubbleTone) == Brightness.dark
              ? Colors.white
              : Colors.black87)
        : const Color(0xFFE9EDF5);
    final textColor = isError
        ? Colors.redAccent
        : onBubble.withValues(alpha: isGhost ? 0.84 : 1.0);

    final textShadow = Shadow(
      color: isUser
          ? Colors.black.withValues(alpha: 0.4)
          : Colors.black.withValues(alpha: 0.55),
      blurRadius: 3,
      offset: const Offset(0, 1),
    );

    final textContent = isError
        ? msg.content.replaceFirst('CONNECTION_SYNC_ERROR: ', '')
        : msg.content;

    final baseStyle = style
        .font(chatFontSize.clamp(10.0, 28.0), textColor)
        .copyWith(
          color: textColor,
          height: 1.4,
          letterSpacing: 0.1,
          shadows: [textShadow],
        );

    final textWidget = _buildTextBody(
      context: context,
      isUser: isUser,
      isError: isError,
      isMultiSelectMode: isMultiSelectMode,
      textContent: textContent,
      baseStyle: baseStyle,
      chatSearchQuery: chatSearchQuery,
      highlightColor: Colors.yellowAccent.withValues(alpha: 0.5),
      source: msg.source,
      useRegionActions: hasMessageActions,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isError)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.redAccent,
                  size: 14,
                ),
                const SizedBox(width: 6),
                // Flexible so the badge ellipsizes instead of overflowing the
                // bubble when the label meets a narrow bubble or a large text
                // scale.
                Flexible(
                  child: Text(
                    'NEURAL_LINK_BROKEN',
                    overflow: TextOverflow.ellipsis,
                    style: style
                        .font(9, Colors.redAccent)
                        .copyWith(
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
          ),
        textWidget,
        if (showRetry)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              button: true,
              label: 'Retry sending this message',
              child: GestureDetector(
                onTap: () {
                  O2Haptics.light(); // L19
                  onRetryFailedMessage!(msg);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      color: Colors.redAccent,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Tap to retry',
                      style: style
                          .font(9, Colors.redAccent)
                          .copyWith(
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.redAccent.withValues(
                              alpha: 0.6,
                            ),
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (msg.imagePath != null && msg.imagePath!.isNotEmpty) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (_) => Dialog(
                  backgroundColor: theme.dialogTheme.backgroundColor,
                  insetPadding: const EdgeInsets.all(12),
                  child: InteractiveViewer(
                    child: Image.file(
                      File(msg.imagePath!),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Image no longer available',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(msg.imagePath!),
                width: 200,
                height: 200,
                fit: BoxFit.cover,
                // AQ60: bound the decode so a 12MP camera photo does not
                // allocate ~48MB for a 200pt bubble while scrolling.
                cacheWidth: ImageDecodeBudget.tile(
                  200,
                  MediaQuery.devicePixelRatioOf(context),
                ),
                cacheHeight: ImageDecodeBudget.tile(
                  200,
                  MediaQuery.devicePixelRatioOf(context),
                ),
                errorBuilder: (_, _, _) => Container(
                  width: 200,
                  height: 60,
                  decoration: BoxDecoration(
                    color: tokens.panelMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'Image unavailable',
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        if (msg.imageUrl != null) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (_) => Dialog(
                  backgroundColor: theme.dialogTheme.backgroundColor,
                  insetPadding: const EdgeInsets.all(12),
                  child: Stack(
                    children: [
                      InteractiveViewer(
                        child: Image.network(
                          msg.imageUrl!,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image, size: 48),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              backgroundColor: tokens.panelElevated,
                              radius: 16,
                              child: Semantics(
                                button: true,
                                label: 'Download image',
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    Icons.download_rounded,
                                    color: colors.onSurface,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    // L19: saving an attachment is a file write.
                                    O2Haptics.light();
                                    onDownloadImage(msg.imageUrl!);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              backgroundColor: tokens.panelElevated,
                              radius: 16,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.close,
                                  color: colors.onSurface,
                                  size: 18,
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                msg.imageUrl!,
                width: 240,
                height: 240,
                fit: BoxFit.cover,
                // AQ60: cap the decode at the rendered size.
                cacheWidth: ImageDecodeBudget.tile(
                  240,
                  MediaQuery.devicePixelRatioOf(context),
                ),
                cacheHeight: ImageDecodeBudget.tile(
                  240,
                  MediaQuery.devicePixelRatioOf(context),
                ),
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return SizedBox(
                    width: 240,
                    height: 240,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                  progress.expectedTotalBytes!
                            : null,
                        color: primary,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                },
                errorBuilder: (ctx, err, stack) {
                  return Container(
                    width: 240,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: textColor.withValues(alpha: 0.4),
                          size: 32,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Image failed to load',
                          style: style.font(
                            10,
                            textColor.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Tap to zoom',
              style: style
                  .font(9, textColor.withValues(alpha: 0.4))
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
        if (!isGhost) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: msg.isPinned ? 'Unpin message' : 'Pin message',
                child: GestureDetector(
                  onTap: () {
                    O2Haptics.tap(); // L19: pin toggle is a selection.
                    onTogglePin(msg);
                  },
                  child: Icon(
                    msg.isPinned
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 15,
                    color: msg.isPinned
                        ? Colors.amberAccent
                        : textColor.withValues(alpha: 0.35),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: msg.reaction != null
                    ? 'Change reaction, currently ${msg.reaction}'
                    : 'Add reaction',
                child: GestureDetector(
                  onTap: () {
                    O2Haptics.light(); // L19: opening the picker.
                    onShowReactionPicker(context, msg);
                  },
                  child: msg.reaction != null
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.glowColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: tokens.glowColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            msg.reaction!,
                            style: const TextStyle(fontSize: 14),
                          ),
                        )
                      : Icon(
                          Icons.add_reaction_outlined,
                          size: 14,
                          color: textColor.withValues(alpha: 0.3),
                        ),
                ),
              ),
            ],
          ),
        ],
        if (isGhost)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  size: 14,
                  color: primary.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 8),
                Text(
                  'THINKING...',
                  style: style
                      .font(9, primary.withValues(alpha: 0.7))
                      .copyWith(letterSpacing: 2, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
    );

    Widget bubble;
    switch (style.bubbleStyle) {
      case BubbleStyle.terminal:
        bubble = Container(
          constraints: BoxConstraints(maxWidth: maxW),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isUser
                    ? tokens.glowColor
                    : tokens.glowColor.withValues(alpha: 0.45),
                width: isUser ? 3 : 2,
              ),
            ),
            color: Colors.black.withValues(alpha: 0.3),
          ),
          child: content,
        );
        break;

      case BubbleStyle.outlined:
        final outlinedFill = isUser
            ? _userBubbleBase.withValues(alpha: isGhost ? 0.55 : 0.86)
            : Colors.black.withValues(alpha: isGhost ? 0.16 : 0.26);
        bubble = Container(
          constraints: BoxConstraints(maxWidth: maxW),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: radius,
            color: outlinedFill,
            gradient: isUser
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _userBubbleLight.withValues(alpha: 0.95),
                      _userBubbleDeep.withValues(alpha: 0.95),
                    ],
                  )
                : null,
            border: Border.all(
              color: tokens.glowColor.withValues(alpha: isUser ? 0.75 : 0.28),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.glowColor.withValues(
                  alpha: isGhost ? 0.12 : 0.26,
                ),
                blurRadius: 20,
                spreadRadius: 1,
              ),
              if (isUser)
                BoxShadow(
                  color: tokens.glowColor.withValues(
                    alpha: isGhost ? 0.08 : 0.18,
                  ),
                  blurRadius: 12,
                  spreadRadius: -2,
                ),
            ],
          ),
          child: content,
        );
        break;

      case BubbleStyle.luxury:
        bubble = Container(
          constraints: BoxConstraints(maxWidth: maxW),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isUser
                  ? [_userBubbleLight, _userBubbleDeep]
                  : [const Color(0xFF1A1200), const Color(0xFF120D00)],
            ),
            border: Border.all(
              color: tokens.glowColor.withValues(alpha: isUser ? 0.8 : 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.glowColor.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 8),
                spreadRadius: 2,
              ),
              if (!isUser)
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.1),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                  spreadRadius: 0,
                ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: content,
        );
        break;

      case BubbleStyle.solid:
        final bgColor = isUser
            ? _userBubbleBase
            // Keep the companion body opaque enough that a vivid wallpaper or
            // aurora behind the chat cannot tint it green or muddy the text.
            : const Color(0xFF202630);
        final hasAccentBar = style.leftAccentBar && !isUser;

        final solidBubble = Container(
          key: isUser ? null : const ValueKey('chat-ai-bubble-surface'),
          constraints: BoxConstraints(maxWidth: maxW),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: isUser
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _userBubbleLight.withValues(alpha: isGhost ? 0.70 : 0.98),
                      _userBubbleBase.withValues(alpha: isGhost ? 0.70 : 0.98),
                      _userBubbleDeep.withValues(alpha: isGhost ? 0.70 : 0.98),
                    ],
                  )
                : null,
            color: isUser ? Colors.transparent : bgColor,
            border: Border.all(
              color: tokens.glowColor.withValues(alpha: isUser ? 0.7 : 0.28),
              width: 1.0,
            ),
            boxShadow: [
              if (!isUser)
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.14),
                  blurRadius: 18,
                  spreadRadius: 0,
                ),
              BoxShadow(
                color: tokens.glowColor.withValues(
                  alpha: isGhost ? 0.08 : 0.15,
                ),
                blurRadius: 10,
                offset: const Offset(0, 4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: content,
          ),
        );

        bubble = hasAccentBar
            ? ClipRRect(
                borderRadius: radius,
                child: Stack(
                  children: [
                    solidBubble,
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.6),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                            bottom: Radius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : solidBubble;
        break;

      case BubbleStyle.glassmorphic:
        final aiGlassTop = Colors.black.withValues(
          alpha: isGhost ? 0.20 : 0.38,
        );
        final aiGlassBottom = Colors.black.withValues(
          alpha: isGhost ? 0.12 : 0.28,
        );
        bubble = Container(
          constraints: BoxConstraints(maxWidth: maxW),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isUser
                  ? [
                      _userBubbleLight.withValues(alpha: isGhost ? 0.6 : 0.92),
                      _userBubbleBase.withValues(alpha: isGhost ? 0.5 : 0.86),
                      _userBubbleDeep.withValues(alpha: isGhost ? 0.4 : 0.78),
                    ]
                  : [
                      aiGlassTop,
                      aiGlassBottom,
                      aiGlassTop.withValues(alpha: 0.5),
                    ],
              stops: isUser ? null : [0.0, 0.6, 1.0],
            ),
            border: Border.all(
              color: tokens.glowColor.withValues(alpha: isUser ? 0.65 : 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.glowColor.withValues(
                  alpha: isGhost ? 0.14 : 0.24,
                ),
                blurRadius: 22,
                offset: const Offset(0, 8),
                spreadRadius: 2,
              ),
              if (!isUser)
                BoxShadow(
                  color: tokens.glowColor.withValues(
                    alpha: isGhost ? 0.08 : 0.14,
                  ),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                  spreadRadius: 1,
                ),
            ],
          ),
          child: content,
        );
        break;
    }

    final bubbleWithSpacing = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: bubble,
    );

    final isSelected = selectedMessageIds.contains(msg.id);

    Widget wrapWithSelection(Widget child) {
      return GestureDetector(
        onLongPress: () {
          O2Haptics.light(); // L19: entering multi-select is a mode switch.
          onEnterMultiSelectMode();
          onToggleMessageSelection(msg.id);
        },
        onTap: isMultiSelectMode
            ? () {
                O2Haptics.tap(); // L19: selecting/deselecting a message.
                onToggleMessageSelection(msg.id);
              }
            : null,
        child: Stack(
          children: [
            child,
            if (isSelected)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.cyanAccent.withValues(alpha: 0.18),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.cyanAccent,
                      size: 18,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (!isUser) {
      return wrapWithSelection(
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: screenWidth - 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Semantics(
                      container: true,
                      label: 'Zero Two avatar',
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: tokens.glowColor.withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image(
                            // L4/L22: decode the 32pt avatar at device resolution
                            // instead of the full-size source image. (The bare
                            // `Image` widget takes no cacheWidth — only the
                            // file/asset/network constructors do — so the provider
                            // is wrapped explicitly.)
                            image: ResizeImage(
                              avatarProvider,
                              width: avatarDecodeWidth,
                            ),
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    primary,
                                    primary.withValues(alpha: 0.6),
                                  ],
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.face,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(child: bubbleWithSpacing),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 42, top: 2),
                  child: Text(
                    formatChatTime(msg.timestamp),
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: colors.onSurface.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return wrapWithSelection(
      Align(
        alignment: Alignment.centerRight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            bubbleWithSpacing,
            Padding(
              padding: const EdgeInsets.only(right: 4, top: 2),
              child: Text(
                formatChatTime(msg.timestamp),
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: colors.onSurface.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyMessage() {
    O2Haptics.light();
    final callback = onCopyMessage;
    if (callback != null) {
      callback(msg);
      return;
    }
    Clipboard.setData(ClipboardData(text: msg.content));
    onShowNotification('Copied to clipboard');
  }

  Widget _buildMessageActionsToolbar({
    required BuildContext context,
    required List<ContextMenuButtonItem> defaultItems,
    required TextSelectionToolbarAnchors anchors,
  }) {
    final isUserMessage = msg.role == 'user';
    final isErrorMessage = msg.content.contains('CONNECTION_SYNC_ERROR');
    final items = <ContextMenuButtonItem>[
      ...defaultItems.where(
        (item) =>
            item.type != ContextMenuButtonType.copy &&
            item.type != ContextMenuButtonType.share,
      ),
      ContextMenuButtonItem(
        type: ContextMenuButtonType.copy,
        label: 'Copy',
        onPressed: _copyMessage,
      ),
      if (isUserMessage && onEditMessage != null)
        ContextMenuButtonItem(
          label: 'Edit',
          onPressed: () {
            O2Haptics.light();
            onEditMessage!(msg);
          },
        ),
      if (isUserMessage && onDeleteMessage != null)
        ContextMenuButtonItem(
          label: 'Delete',
          onPressed: () {
            O2Haptics.light();
            onDeleteMessage!(msg);
          },
        ),
      if (!isUserMessage && onRegenerateResponse != null)
        ContextMenuButtonItem(
          label: 'Regenerate',
          onPressed: () {
            O2Haptics.light();
            onRegenerateResponse!(msg);
          },
        ),
      if (!isUserMessage && onShareMessage != null)
        ContextMenuButtonItem(
          label: 'Share',
          onPressed: () {
            O2Haptics.light();
            onShareMessage!(msg);
          },
        ),
      if (isErrorMessage && isUserMessage && onRetryFailedMessage != null)
        ContextMenuButtonItem(
          label: 'Retry',
          onPressed: () {
            O2Haptics.light();
            onRetryFailedMessage!(msg);
          },
        ),
    ];

    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final label =
          item.label ??
          AdaptiveTextSelectionToolbar.getButtonLabel(context, item);
      children.add(
        Semantics(
          button: true,
          label: label,
          child: TextSelectionToolbarTextButton(
            padding: TextSelectionToolbarTextButton.getPadding(i, items.length),
            onPressed: item.onPressed,
            child: Text(label),
          ),
        ),
      );
    }

    return AdaptiveTextSelectionToolbar(anchors: anchors, children: children);
  }

  Widget _buildEditableContextMenu(
    BuildContext context,
    EditableTextState state,
  ) {
    return _buildMessageActionsToolbar(
      context: context,
      defaultItems: state.contextMenuButtonItems,
      anchors: state.contextMenuAnchors,
    );
  }

  Widget _buildSelectableRegionContextMenu(
    BuildContext context,
    SelectableRegionState state,
  ) {
    return _buildMessageActionsToolbar(
      context: context,
      defaultItems: state.contextMenuButtonItems,
      anchors: state.contextMenuAnchors,
    );
  }

  /// L12/L14 — the bubble body.
  ///
  /// Three paths, cheapest first:
  ///  1. **markdown** — AI replies that [looksLikeMarkdown], rendered by
  ///     [MarkdownMessageBody] with a themed `MarkdownStyleSheet`;
  ///  2. **plain selectable** — `SelectableText` / `SelectableText.rich` so users
  ///     can copy a reply (the search-highlight span path keeps working: it only
  ///     builds a `TextSpan`, which `SelectableText.rich` consumes unchanged);
  ///  3. **plain non-interactive** — while multi-select mode is active.
  ///
  /// Why selection is disabled in multi-select mode: `SelectableText` installs
  /// its own tap recogniser, which wins the gesture arena over the bubble's
  /// `GestureDetector.onTap` (used to toggle the message selection). Leaving it
  /// enabled would make taps on a bubble do nothing in the multi-select bar.
  /// Same reasoning for markdown: `Markdown(selectable: false)` renders plain
  /// text nodes with no selection gestures, so long-press still reaches the
  /// bubble.
  ///
  /// Trade-off (unavoidable when text becomes selectable): a long press that
  /// *lands on the text* now starts a text selection instead of entering
  /// multi-select mode. Multi-select is still one long press away on the bubble
  /// padding, avatar, timestamp and reaction row.
  Widget _buildTextBody({
    required BuildContext context,
    required bool isUser,
    required bool isError,
    required bool isMultiSelectMode,
    required String textContent,
    required TextStyle baseStyle,
    required String chatSearchQuery,
    required Color highlightColor,
    required bool useRegionActions,
    MessageSource? source,
  }) {
    // Error bodies are engine-generated notices, never user markdown, and they
    // must stay plain so the prefix-stripped text reads as one sentence.
    if (isError) {
      return Text(textContent, style: baseStyle, softWrap: true);
    }

    if (isMultiSelectMode) {
      return Text(textContent, style: baseStyle, softWrap: true);
    }

    // Markdown only for the waifu's side of the conversation, and never while a
    // search highlight is active — the highlighter works on a single flat span
    // tree and markdown would reinterpret the injected `**`/backticks.
    if (!isUser && chatSearchQuery.isEmpty && looksLikeMarkdown(textContent)) {
      final markdown = MarkdownMessageBody(
        data: textContent,
        fontSize: baseStyle.fontSize ?? 14,
        textColor: baseStyle.color ?? Theme.of(context).colorScheme.onSurface,
        selectable: !useRegionActions,
        source: source,
      );
      if (!useRegionActions) return markdown;
      return SelectionArea(
        contextMenuBuilder: _buildSelectableRegionContextMenu,
        child: markdown,
      );
    }

    if (chatSearchQuery.isNotEmpty) {
      return SelectableText.rich(
        TextSpan(
          children: buildHighlightedSpans(
            textContent,
            chatSearchQuery,
            baseStyle,
            highlightColor,
            context: context,
          ),
        ),
        style: baseStyle,
        contextMenuBuilder: _buildEditableContextMenu,
      );
    }

    return SelectableText(
      textContent,
      style: baseStyle,
      contextMenuBuilder: _buildEditableContextMenu,
    );
  }
}
