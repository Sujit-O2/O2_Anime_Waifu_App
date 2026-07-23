import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/services/ai/wake_word_service.dart';
import 'package:anime_waifu/services/ui/particle_effects_engine.dart';
import 'package:anime_waifu/widgets/chat/typing_indicator.dart';
import 'package:anime_waifu/widgets/chat/enhanced_chat_bubble.dart';
import 'package:provider/provider.dart';

class IntegratedChatScreen extends StatefulWidget {
  const IntegratedChatScreen({super.key});

  @override
  State<IntegratedChatScreen> createState() => _IntegratedChatScreenState();
}

class _IntegratedChatScreenState extends State<IntegratedChatScreen>
    with TickerProviderStateMixin {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isTyping = false;
  bool _isMicActive = false;
  bool _hasText = false;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late VoiceResponseService _voiceService;

  // Animation controllers
  late AnimationController _inputGlowController;
  late AnimationController _micPulseController;
  late AnimationController _sendBounceController;
  late Animation<double> _inputGlowAnim;
  late Animation<double> _micPulseAnim;
  late Animation<double> _sendBounceAnim;

  @override
  void initState() {
    super.initState();
    _initServices();
    _setupWakeWord();
    _setupAnimations();
    _controller.addListener(_onTextChanged);
    // Rebuild when focus changes so border glow updates
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _setupAnimations() {
    _inputGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _micPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _sendBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _inputGlowAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _inputGlowController, curve: Curves.easeInOut),
    );

    _micPulseAnim = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _micPulseController, curve: Curves.easeInOut),
    );

    _sendBounceAnim = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _sendBounceController, curve: Curves.easeOut),
    );
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  void _initServices() async {
    _voiceService = VoiceResponseService();
    await _voiceService.initialize();
  }

  void _setupWakeWord() {
    WakeWordService().onDetected.listen((phrase) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wake word detected: $phrase')),
        );
      }
    });
  }

  void _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();

    // Bounce animation
    _sendBounceController.forward().then((_) => _sendBounceController.reverse());

    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(message);
      _isTyping = true;
    });
    _controller.clear();
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      final response = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: 'I heard you! How can I help you, my love? 💕',
        timestamp: DateTime.now(),
      );

      setState(() {
        _messages.add(response);
        _isTyping = false;
      });
      _scrollToBottom();
      _voiceService.speak(response.content, mood: 'happy');
    });
  }

  void _toggleMic() {
    HapticFeedback.mediumImpact();
    setState(() => _isMicActive = !_isMicActive);
    if (_isMicActive) {
      _micPulseController.repeat(reverse: true);
    } else {
      _micPulseController.stop();
      _micPulseController.reset();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _inputGlowController.dispose();
    _micPulseController.dispose();
    _sendBounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return ChangeNotifierProvider(
      create: (_) => ParticleEngine(),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: _buildAppBar(theme, tokens),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: _messages.isEmpty && !_isTyping
                    ? _buildEmptyState(theme, tokens)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                        itemCount: _messages.length + 1,
                        itemBuilder: (_, index) {
                          if (index == _messages.length) {
                            return _isTyping
                                ? const Padding(
                                    padding:
                                        EdgeInsets.only(top: 4, bottom: 8),
                                    child: TypingIndicator(sender: 'Zero Two'),
                                  )
                                : const SizedBox.shrink();
                          }
                          return _AnimatedMessageWrapper(
                            key: ValueKey(_messages[index].id),
                            child: EnhancedChatBubble(
                              message: _messages[index],
                              isOutgoing: _messages[index].role == 'user',
                            ),
                          );
                        },
                      ),
              ),
              _buildInputBar(theme, tokens),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme, AppDesignTokens tokens) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 12,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.scaffoldBackgroundColor,
              theme.scaffoldBackgroundColor.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
      title: Row(
        children: [
          // Avatar with glow ring
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: tokens.heroGradient,
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.4),
                  blurRadius: 14,
                  spreadRadius: -1,
                ),
              ],
            ),
            child: const Icon(Icons.favorite_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zero Two',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    key: ValueKey(_isTyping),
                    _isTyping ? 'typing…' : '● online',
                    style: GoogleFonts.outfit(
                      color: _isTyping
                          ? theme.colorScheme.primary
                          : const Color(0xFF4CAF50),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Call button
          _AppBarIconBtn(
            icon: Icons.videocam_rounded,
            tokens: tokens,
            onTap: () {},
          ),
          const SizedBox(width: 8),
          _AppBarIconBtn(
            icon: Icons.more_vert_rounded,
            tokens: tokens,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, AppDesignTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.22),
                    tokens.tertiary.withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(Icons.chat_bubble_rounded,
                  size: 44, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'Say hi to Zero Two 💕',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Start a conversation and I\'ll always be here, darling.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: tokens.textMuted,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(ThemeData theme, AppDesignTokens tokens) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // ── Mic / Voice Button ──────────────────────────────────────
            // GestureDetector is OUTSIDE AnimatedBuilder so _toggleMic
            // always gets the current _isMicActive state (not a stale closure).
            GestureDetector(
              onTap: _toggleMic,
              child: AnimatedBuilder(
                animation: _micPulseAnim,
                builder: (_, __) {
                  return Transform.scale(
                    scale: _isMicActive ? _micPulseAnim.value : 1.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _isMicActive ? tokens.heroGradient : null,
                        color: _isMicActive ? null : tokens.panelElevated,
                        border: _isMicActive
                            ? null
                            : Border.all(color: tokens.outline, width: 1.5),
                        boxShadow: _isMicActive
                            ? [
                                BoxShadow(
                                  color:
                                      tokens.glowColor.withValues(alpha: 0.45),
                                  blurRadius: 16,
                                  spreadRadius: -2,
                                ),
                              ]
                            : null,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          key: ValueKey(_isMicActive),
                          _isMicActive
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          color: _isMicActive ? Colors.white : tokens.textMuted,
                          size: 22,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(width: 8),

            // ── Text Input Field ─────────────────────────────────────────
            Expanded(
              child: AnimatedBuilder(
                animation: _inputGlowAnim,
                builder: (_, __) {
                  final isFocused = _focusNode.hasFocus;
                  return Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      color: tokens.panelElevated,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isFocused
                            ? tokens.glowColor.withValues(
                                alpha: 0.4 + 0.3 * _inputGlowAnim.value)
                            : tokens.outline,
                        width: isFocused ? 1.5 : 1.0,
                      ),
                      boxShadow: isFocused
                          ? [
                              BoxShadow(
                                color: tokens.glowColor.withValues(
                                    alpha: 0.12 * _inputGlowAnim.value),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    // TextField directly — no extra Focus wrapper,
                    // focus changes are handled via _focusNode.addListener
                    // in initState.
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14.5,
                        height: 1.4,
                      ),
                      decoration: InputDecoration(
                        hintText: _isMicActive
                            ? 'Listening…'
                            : 'Type something, darling…',
                        hintStyle: GoogleFonts.outfit(
                          color: tokens.textSoft.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 13),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(width: 8),

            // ── Send / Mic Action Button ─────────────────────────────────
            // GestureDetector is OUTSIDE AnimatedBuilder so the onTap
            // callback always captures the latest _hasText value.
            GestureDetector(
              onTap: () {
                if (_hasText) {
                  _sendMessage();
                } else {
                  _toggleMic();
                }
              },
              child: AnimatedBuilder(
                animation: _sendBounceAnim,
                builder: (_, __) => Transform.scale(
                  scale: _sendBounceAnim.value,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: tokens.heroGradient,
                      boxShadow: [
                        BoxShadow(
                          color: tokens.glowColor
                              .withValues(alpha: _hasText ? 0.5 : 0.3),
                          blurRadius: _hasText ? 18 : 12,
                          offset: const Offset(0, 4),
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: RotationTransition(
                          turns: Tween(begin: 0.1, end: 0.0).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Icon(
                        key: ValueKey(_hasText),
                        _hasText
                            ? Icons.send_rounded
                            : Icons.keyboard_voice_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Animated message entry wrapper ──────────────────────────────────────────
class _AnimatedMessageWrapper extends StatefulWidget {
  final Widget child;
  const _AnimatedMessageWrapper({super.key, required this.child});

  @override
  State<_AnimatedMessageWrapper> createState() =>
      _AnimatedMessageWrapperState();
}

class _AnimatedMessageWrapperState extends State<_AnimatedMessageWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ── AppBar icon button ───────────────────────────────────────────────────────
class _AppBarIconBtn extends StatelessWidget {
  final IconData icon;
  final AppDesignTokens tokens;
  final VoidCallback onTap;

  const _AppBarIconBtn(
      {required this.icon, required this.tokens, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.panelElevated,
          border: Border.all(color: tokens.outline, width: 1.0),
        ),
        child: Icon(icon, color: tokens.textMuted, size: 18),
      ),
    );
  }
}