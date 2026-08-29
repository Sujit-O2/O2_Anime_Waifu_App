import 'dart:io';
import 'dart:math' as math;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:provider/provider.dart';

import '../core/providers/theme_provider.dart';
import '../utils/highlight_text.dart';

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
  final void Function(BuildContext context, ChatMessage msg) onShowReactionPicker;
  final ValueChanged<String> onShowNotification;
  final ValueChanged<String> onDownloadImage;
  final String chatImageAsset;
  final String? effectiveChatCustomPath;
  final ImageProvider Function({
    required String assetPath,
    required String? customPath,
  }) imageProviderFor;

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

    Color bubbleReadabilityColor() {
      Color tone;
      switch (style.bubbleStyle) {
        case BubbleStyle.terminal:
          tone =
              Color.alphaBlend(Colors.black.withValues(alpha: 0.30), scaffold);
          break;
        case BubbleStyle.outlined:
          final fill = isUser
              ? primary.withValues(alpha: isGhost ? 0.12 : 0.18)
              : Colors.black.withValues(alpha: isGhost ? 0.16 : 0.26);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.luxury:
          final fill = isUser
              ? primary.withValues(alpha: isGhost ? 0.54 : 0.72)
              : const Color(0xFF151004)
                  .withValues(alpha: isGhost ? 0.85 : 0.96);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.solid:
          final fill = isUser
              ? primary.withValues(alpha: isGhost ? 0.5 : 0.9)
              : Colors.white.withValues(alpha: 0.09);
          tone = Color.alphaBlend(fill, scaffold);
          break;
        case BubbleStyle.glassmorphic:
          final fill = isUser
              ? primary.withValues(alpha: isGhost ? 0.34 : 0.70)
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
        : colors.onSurface;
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
      height: 1.34,
      shadows: [textShadow],
    );

    final textWidget = chatSearchQuery.isNotEmpty && !isError
        ? Text.rich(
            TextSpan(
              children: buildHighlightedSpans(
                textContent,
                chatSearchQuery,
                baseStyle,
                Colors.yellowAccent.withValues(alpha: 0.5),
                context: context,
              ),
            ),
            softWrap: true,
          )
        : Text(
            textContent,
            style: baseStyle,
            softWrap: true,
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
                const Icon(Icons.error_outline,
                    color: Colors.redAccent, size: 14),
                const SizedBox(width: 6),
                Text(
                  'NEURAL_LINK_BROKEN',
                  style: style.font(9, Colors.redAccent).copyWith(
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        textWidget,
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
                      errorBuilder: (_, __, ___) => const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Image no longer available',
                            style: TextStyle(color: Colors.white54)),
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
                errorBuilder: (_, __, ___) => Container(
                  width: 200,
                  height: 60,
                  decoration: BoxDecoration(
                    color: tokens.panelMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text('Image unavailable',
                        style:
                            TextStyle(color: tokens.textMuted, fontSize: 12)),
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
                          errorBuilder: (_, __, ___) =>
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
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(Icons.download_rounded,
                                    color: colors.onSurface, size: 18),
                                onPressed: () {
                                  onDownloadImage(msg.imageUrl!);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              backgroundColor: tokens.panelElevated,
                              radius: 16,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(Icons.close,
                                    color: colors.onSurface, size: 18),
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
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image_outlined,
                            color: textColor.withValues(alpha: 0.4), size: 32),
                        const SizedBox(height: 6),
                        Text('Image failed to load',
                            style: style.font(
                                10, textColor.withValues(alpha: 0.5))),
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
        if (!isUser) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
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
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  onShowReactionPicker(context, msg);
                },
                child: msg.reaction != null
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color:
                                  Colors.cyanAccent.withValues(alpha: 0.35)),
                        ),
                        child: Text(msg.reaction!,
                            style: const TextStyle(fontSize: 14)),
                      )
                    : Icon(Icons.add_reaction_outlined,
                        size: 14, color: textColor.withValues(alpha: 0.3)),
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
                  style:
                      style.font(9, primary.withValues(alpha: 0.7)).copyWith(
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                          ),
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
                color: isUser ? primary : style.borderColor(primary),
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
            ? primary.withValues(alpha: isGhost ? 0.12 : 0.18)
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
                      primary.withValues(alpha: 0.35),
                      primary.withValues(alpha: 0.15),
                    ],
                  )
                : null,
            border: Border.all(
              color: isUser
                  ? primary.withValues(alpha: 0.8)
                  : style.borderColor(primary),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: (isUser ? primary : Colors.cyanAccent)
                    .withValues(alpha: isGhost ? 0.15 : 0.35),
                blurRadius: 20,
                spreadRadius: 1,
              ),
              if (isUser)
                BoxShadow(
                  color: primary.withValues(alpha: isGhost ? 0.08 : 0.18),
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
                  ? [
                      primary.withValues(alpha: 0.80),
                      primary.withValues(alpha: 0.60)
                    ]
                  : [const Color(0xFF1A1200), const Color(0xFF120D00)],
            ),
            border: Border.all(
              color:
                  isUser ? primary : Colors.cyanAccent.withValues(alpha: 0.4),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isUser ? primary : Colors.cyanAccent)
                    .withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 8),
                spreadRadius: 2,
              ),
              if (!isUser)
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.1),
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
            ? primary.withValues(alpha: isGhost ? 0.5 : 0.9)
            : Colors.white.withValues(alpha: 0.06);
        final borderColor = style.borderColor(primary);
        final hasAccentBar = style.leftAccentBar && !isUser;

        final solidBubble = Container(
          constraints: BoxConstraints(maxWidth: maxW),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: isUser
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      primary.withValues(alpha: 0.95),
                      primary.withValues(alpha: 0.80),
                      primary.withValues(alpha: 0.90),
                    ],
                  )
                : null,
            color: isUser ? Colors.transparent : bgColor,
            border: Border.all(
              color: borderColor.withValues(alpha: isUser ? 1.0 : 0.4),
              width: 1.0,
            ),
            boxShadow: [
              if (!isUser)
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.22),
                  blurRadius: 18,
                  spreadRadius: 0,
                ),
              BoxShadow(
                color: (isUser ? primary : Colors.cyanAccent)
                    .withValues(alpha: isGhost ? 0.08 : 0.15),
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
                              bottom: Radius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : solidBubble;
        break;

      case BubbleStyle.glassmorphic:
        final aiGlassTop =
            Colors.black.withValues(alpha: isGhost ? 0.20 : 0.38);
        final aiGlassBottom =
            Colors.black.withValues(alpha: isGhost ? 0.12 : 0.28);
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
                      primary.withValues(alpha: isGhost ? 0.45 : 0.85),
                      primary.withValues(alpha: isGhost ? 0.30 : 0.65),
                      primary.withValues(alpha: isGhost ? 0.20 : 0.50),
                    ]
                  : [
                      aiGlassTop,
                      aiGlassBottom,
                      aiGlassTop.withValues(alpha: 0.5),
                    ],
              stops: isUser ? null : [0.0, 0.6, 1.0],
            ),
            border: Border.all(
              color: isUser
                  ? Colors.white.withValues(alpha: 0.4)
                  : Colors.cyanAccent.withValues(alpha: 0.4),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isUser ? primary : Colors.cyanAccent)
                    .withValues(alpha: isGhost ? 0.18 : 0.28),
                blurRadius: 22,
                offset: const Offset(0, 8),
                spreadRadius: 2,
              ),
              if (!isUser)
                BoxShadow(
                  color: Colors.cyanAccent
                      .withValues(alpha: isGhost ? 0.08 : 0.15),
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
          onEnterMultiSelectMode();
          onToggleMessageSelection(msg.id);
        },
        onTap: isMultiSelectMode
            ? () {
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
                          width: 1.5),
                    ),
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: const Icon(Icons.check_circle_rounded,
                        color: Colors.cyanAccent, size: 18),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (!isUser) {
      return wrapWithSelection(Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: screenWidth - 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image(
                        image: imageProviderFor(
                          assetPath: chatImageAsset,
                          customPath: effectiveChatCustomPath,
                        ),
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                primary,
                                primary.withValues(alpha: 0.6)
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
                    color: colors.onSurface.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ],
          ),
        ),
      ));
    }

    return wrapWithSelection(Align(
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
                color: colors.onSurface.withValues(alpha: 0.35),
              ),
            ),
          ),
        ],
      ),
    ));
  }
}
