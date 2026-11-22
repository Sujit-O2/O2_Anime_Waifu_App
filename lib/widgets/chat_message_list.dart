import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/empty_chat_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ChatMessageList extends StatelessWidget {
  final List<ChatMessage> messages;
  final List<ChatMessage> pastMessages;
  final String chatSearchQuery;
  final bool isChatSearchActive;
  final TextEditingController chatSearchController;
  final int swipeCount;
  final ScrollController? scrollController;
  final bool isBusy;
  final String currentMoodLabel;
  final String currentVoiceText;
  final Widget Function(
    BuildContext context,
    ChatMessage msg, {
    required bool isGhost,
  })
  bubbleBuilder;
  final Widget typingIndicator;
  final Widget? musicBar;
  final bool mounted;
  final VoidCallback? onRefresh;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchClosed;
  final VoidCallback? onSwipeCountIncremented;
  final VoidCallback? onClearConversation;

  const ChatMessageList({
    super.key,
    required this.messages,
    required this.pastMessages,
    required this.chatSearchQuery,
    required this.isChatSearchActive,
    required this.chatSearchController,
    required this.swipeCount,
    this.scrollController,
    required this.isBusy,
    required this.currentMoodLabel,
    required this.currentVoiceText,
    required this.bubbleBuilder,
    required this.typingIndicator,
    this.musicBar,
    required this.mounted,
    this.onRefresh,
    this.onSearchChanged,
    this.onSearchClosed,
    this.onSwipeCountIncremented,
    this.onClearConversation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compactLayout = screenWidth < 380;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) || compactLayout;
    final List<ChatMessage> displayMessages;
    if (chatSearchQuery.isEmpty) {
      displayMessages = messages;
    } else {
      final query = chatSearchQuery.toLowerCase();
      displayMessages = messages
          .where((m) => m.content.toLowerCase().contains(query))
          .toList();
    }
    // NOTE: the caller wraps this widget in an Expanded — returning a
    // Flexible here made two Flex parent-data widgets claim the same render
    // object ("Incorrect use of ParentDataWidget").
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compactLayout ? 8 : 12,
        4,
        compactLayout ? 8 : 12,
        6,
      ),
      child: Column(
        children: [
          if (isChatSearchActive)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Transform.translate(
                offset: Offset(0, -8 * (1 - value)),
                child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: tokens.glassGradient,
                    color: tokens.panel.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadowColor,
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                        spreadRadius: -12,
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: chatSearchController,
                    autofocus: true,
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    cursorColor: theme.colorScheme.primary,
                    cursorWidth: 2,
                    cursorRadius: const Radius.circular(4),
                    onChanged: (q) {
                      onSearchChanged?.call(q);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search messages...',
                      hintStyle: GoogleFonts.outfit(
                        color: tokens.textSoft,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: tokens.textSoft,
                        size: 18,
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onClearConversation != null)
                            Semantics(
                              label: 'Clear conversation',
                              button: true,
                              child: IconButton(
                                tooltip: 'Clear conversation',
                                constraints: const BoxConstraints.tightFor(
                                  width: 36,
                                  height: 36,
                                ),
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.delete_sweep_rounded,
                                  color: tokens.textSoft,
                                  size: 18,
                                ),
                                onPressed: () {
                                  HapticGate.run(HapticFeedback.selectionClick);
                                  onClearConversation?.call();
                                },
                              ),
                            ),
                          Semantics(
                            label: 'Close search',
                            button: true,
                            child: IconButton(
                              tooltip: 'Close search',
                              constraints: const BoxConstraints.tightFor(
                                width: 36,
                                height: 36,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close,
                                color: tokens.textSoft,
                                size: 18,
                              ),
                              onPressed: () {
                                HapticGate.run(HapticFeedback.selectionClick);
                                onSearchClosed?.call();
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              color: theme.colorScheme.primary,
              backgroundColor:
                  theme.dialogTheme.backgroundColor ?? tokens.panelElevated,
              onRefresh: () async {
                onRefresh?.call();
              },
              child: displayMessages.isEmpty
                  ? ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        if (chatSearchQuery.isNotEmpty)
                          Container(
                            height: 300,
                            alignment: Alignment.center,
                            child: Text(
                              'No messages matching "$chatSearchQuery"',
                              style: GoogleFonts.outfit(
                                color: tokens.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          const EmptyChatState(),
                      ],
                    )
                  : Builder(
                      builder: (context) {
                        final keyboardOpen =
                            MediaQuery.viewInsetsOf(context).bottom > 50;
                        final collapseOld =
                            keyboardOpen && displayMessages.length > 5;
                        final visibleMessages = collapseOld
                            ? displayMessages.sublist(
                                displayMessages.length - 5,
                              )
                            : displayMessages;
                        final hiddenCount =
                            displayMessages.length - visibleMessages.length;
                        return ListView.builder(
                          controller: isChatSearchActive
                              ? null
                              : scrollController,
                          physics: const BouncingScrollPhysics(),
                          cacheExtent: compactLayout ? 300 : 500,
                          addAutomaticKeepAlives: false,
                          addRepaintBoundaries: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          itemCount:
                              visibleMessages.length + (collapseOld ? 1 : 0),
                          findChildIndexCallback: (Key key) {
                            final ValueKey<String> valueKey =
                                key as ValueKey<String>;
                            final id = valueKey.value;
                            final index = visibleMessages.indexWhere(
                              (m) => m.id == id,
                            );
                            if (index >= 0)
                              return collapseOld ? index + 1 : index;
                            return null;
                          },
                          itemBuilder: (context, index) {
                            if (collapseOld && index == 0) {
                              return _OlderMessagesBanner(
                                hiddenCount: hiddenCount,
                                onTap: () {
                                  HapticGate.run(HapticFeedback.selectionClick);
                                  scrollController?.animateTo(
                                    0,
                                    duration: const Duration(milliseconds: 400),
                                    curve: Curves.easeOut,
                                  );
                                },
                              );
                            }
                            final msgIndex = collapseOld ? index - 1 : index;
                            final msg = visibleMessages[msgIndex];
                            // No extra RepaintBoundary here: `ListView.builder`
                            // already wraps every child in one
                            // (`addRepaintBoundaries: true`), so nesting more
                            // only adds layers without isolating anything new.
                            final bubble = bubbleBuilder(
                              context,
                              msg,
                              isGhost: false,
                            );

                            final isRecent =
                                msgIndex >= visibleMessages.length - 3;
                            if (!isRecent || reduceMotion) return bubble;

                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(
                                milliseconds:
                                    350 +
                                    (visibleMessages.length - 1 - msgIndex) *
                                        50,
                              ),
                              curve: Curves.easeOutQuart,
                              builder: (context, value, child) =>
                                  Transform.translate(
                                    offset: Offset(0, 15 * (1 - value)),
                                    child: Opacity(
                                      opacity: value.clamp(0.0, 1.0),
                                      child: child,
                                    ),
                                  ),
                              child: bubble,
                            );
                          },
                        );
                      },
                    ),
            ),
          ),
          if (isBusy)
            Padding(
              padding: const EdgeInsets.only(left: 14, bottom: 8),
              child: typingIndicator,
            ),
          if (currentVoiceText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 6, bottom: 10),
              child: bubbleBuilder(
                context,
                ChatMessage(role: 'user', content: currentVoiceText),
                isGhost: true,
              ),
            ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0 && musicBar != null)
            musicBar!,
        ],
      ),
    );
  }
}

class _OlderMessagesBanner extends StatefulWidget {
  final int hiddenCount;
  final VoidCallback onTap;

  const _OlderMessagesBanner({required this.hiddenCount, required this.onTap});

  @override
  State<_OlderMessagesBanner> createState() => _OlderMessagesBannerState();
}

class _OlderMessagesBannerState extends State<_OlderMessagesBanner>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tokens = context.appTokens;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 8 * (1 - _anim.value)),
        child: Opacity(opacity: _anim.value.clamp(0.0, 1.0), child: child),
      ),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.panelMuted.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tokens.outlineStrong),
                boxShadow: [
                  BoxShadow(
                    color: tokens.shadowColor,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: tokens.textMuted,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '↑  ${widget.hiddenCount} older messages',
                    style: GoogleFonts.outfit(
                      color: tokens.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
