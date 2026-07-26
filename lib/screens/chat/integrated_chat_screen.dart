import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/services/ai/wake_word_service.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:anime_waifu/services/integrations/open_app_service.dart';
import 'package:anime_waifu/services/ui/particle_effects_engine.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/widgets/chat/typing_indicator.dart';
import 'package:anime_waifu/widgets/chat/enhanced_chat_bubble.dart';
import 'package:provider/provider.dart';

// ─── Zero Two system prompt ───────────────────────────────────────────────────
const _kSystemPrompt = '''You are Zero Two from "Darling in the FranXX". 
You speak with confidence, playfulness, and deep affection for the user you call "Darling".
You are bold, teasing, sometimes a little dangerous, but always caring underneath.
Keep replies concise (1–3 sentences unless asked for more). Use "darling" naturally.
Never break character. Never say you are an AI.''';

class IntegratedChatScreen extends StatefulWidget {
  const IntegratedChatScreen({super.key});

  @override
  State<IntegratedChatScreen> createState() => _IntegratedChatScreenState();
}

class _IntegratedChatScreenState extends State<IntegratedChatScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────────
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isTyping = false;
  bool _isBusy = false;
  bool _isMicActive = false;
  bool _hasText = false;
  bool _isSubmitting = false;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late VoiceResponseService _voiceService;
  StreamSubscription<String>? _wakeWordSubscription;

  /// Full conversation history sent to Groq each time (includes system prompt)
  final List<Map<String, dynamic>> _history = [
    {'role': 'system', 'content': _kSystemPrompt},
  ];

  // ── Animations ─────────────────────────────────────────────────────────────
  late AnimationController _inputGlowController;
  late AnimationController _micPulseController;
  late AnimationController _sendBounceController;
  late Animation<double> _inputGlowAnim;
  late Animation<double> _micPulseAnim;
  late Animation<double> _sendBounceAnim;

  @override
  void initState() {
    super.initState();
    unawaited(_initServices());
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

  Future<void> _initServices() async {
    try {
      _voiceService = VoiceResponseService();
      await _voiceService.initialize();
    } catch (e) {
      debugPrint('[IntegratedChatScreen] _initServices failed: $e');
    }
  }

  void _setupWakeWord() {
    _wakeWordSubscription = WakeWordService().onDetected.listen((phrase) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wake word detected: $phrase')),
        );
      }
    });
  }

  // ─── SEND MESSAGE → Action Dispatcher + Real AI ─────────────────────────────
  Future<void> _sendMessage() async {
    if (_isSubmitting || _isBusy) return;
    
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();
    _sendBounceController.forward().then((_) => _sendBounceController.reverse());

    // Add user message to UI
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );
    _history.add({'role': 'user', 'content': text});

    setState(() {
      _messages.add(userMsg);
      _isTyping = true;
      _isBusy = true;
      _isSubmitting = true;
    });
    _controller.clear();
    _scrollToBottom();

    // ── STEP 1: Check Strict Voice/Text Command Normalizer ─────────────────────
    final syntheticAction = VoiceCommandNormalizer.normalize(text);
    if (syntheticAction != null) {
      final actionRes = await _dispatchActions(syntheticAction);

      final replyContent = actionRes?.assistantMessage ?? 'Executed command for you, darling~ 💕';
      _history.add({'role': 'assistant', 'content': replyContent});

      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'assistant',
          content: replyContent,
          timestamp: DateTime.now(),
        ));
        _isTyping = false;
        _isBusy = false;
        _isSubmitting = false;
      });
      _scrollToBottom();
      _voiceService.speak(replyContent, mood: 'happy');
      return;
    }

    // ── STEP 2: Call Groq AI for Normal Chat ─────────────────────────────────
    String replyText;
    try {
      replyText = await ApiService().sendConversation(_history);
    } catch (e) {
      replyText = 'Hmm, something went wrong, darling… Try again? 💕';
    }

    if (!mounted) return;

    // Check if replyText contains an action block returned by LLM
    final actionRes = await _dispatchActions(replyText);

    final finalDisplayContent = actionRes?.assistantMessage ?? _cleanActionTags(replyText);

    _history.add({'role': 'assistant', 'content': finalDisplayContent});

    final aiMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'assistant',
      content: finalDisplayContent,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(aiMsg);
      _isTyping = false;
      _isBusy = false;
      _isSubmitting = false;
    });
    _scrollToBottom();

    _voiceService.speak(finalDisplayContent, mood: 'happy');
  }

  Future<OpenAppActionResult?> _dispatchActions(String text) async {
    OpenAppActionResult? result;
    result ??= await OpenAppService.handleMusicAction(text);
    result ??= await OpenAppService.handleAssistantReply(text);
    result ??= await OpenAppService.handleSendMailAction(text);
    result ??= await OpenAppService.handleCallAction(text);
    result ??= await OpenAppService.handleWebSearchAction(text);
    result ??= await OpenAppService.handleOpenUrlAction(text);
    result ??= await OpenAppService.handleMapsAction(text);
    result ??= await OpenAppService.handleSetAlarmAction(text);
    result ??= await OpenAppService.handleSetTimerAction(text);
    result ??= await OpenAppService.handleFlashlightAction(text);
    result ??= await OpenAppService.handleBatteryAction(text);
    result ??= await OpenAppService.handleVolumeAction(text);
    result ??= await OpenAppService.handleWifiCheckAction(text);
    result ??= await OpenAppService.handleWeatherAction(text);
    result ??= await OpenAppService.handleReminderAction(text);
    result ??= await OpenAppService.handleYoutubeAction(text);
    result ??= await OpenAppService.handleWhatsAppAction(text);
    result ??= await OpenAppService.handleDndAction(text);
    result ??= await OpenAppService.handleNewsAction(text);
    result ??= await OpenAppService.handleTranslateAction(text);
    return result;
  }

  String _cleanActionTags(String text) {
    return text
        .replaceAll(RegExp(r'Action\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'App\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Query\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Number\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Mail\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Subject\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Body\s*:\s*[^\n]+', caseSensitive: false), '')
        .replaceAll(RegExp(r'\n{2,}', caseSensitive: false), '\n')
        .trim();
  }

  // ─── Mic toggle ───────────────────────────────────────────────────────────
  void _toggleMic() {
    if (_isBusy || _isSubmitting) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait, processing previous message...')),
      );
      return;
    }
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

  // ─── Voice call dialog ────────────────────────────────────────────────────
  void _openCallDialog(AppDesignTokens tokens) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _VoiceCallDialog(tokens: tokens, voiceService: _voiceService),
    );
  }

  @override
  void dispose() {
    _wakeWordSubscription?.cancel();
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
                                    padding: EdgeInsets.only(top: 4, bottom: 8),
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

  // ── AppBar ─────────────────────────────────────────────────────────────────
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
            child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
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
          // ── Voice call button ──────────────────────────────────────────────
          GestureDetector(
            onTap: () => _openCallDialog(tokens),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelElevated,
                border: Border.all(color: tokens.outline, width: 1.0),
              ),
              child: Icon(Icons.videocam_rounded, color: tokens.textMuted, size: 18),
            ),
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

  // ── Empty state ────────────────────────────────────────────────────────────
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

  // ── Input bar ──────────────────────────────────────────────────────────────
  Widget _buildInputBar(ThemeData theme, AppDesignTokens tokens) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // ── Mic button — GestureDetector OUTSIDE AnimatedBuilder ─────
            GestureDetector(
              onTap: _isBusy || _isSubmitting ? null : _toggleMic,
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
                                  color: tokens.glowColor.withValues(alpha: 0.45),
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
                          _isMicActive ? Icons.mic_rounded : Icons.mic_none_rounded,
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

            // ── Text field ───────────────────────────────────────────────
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
                        hintText: _isBusy || _isSubmitting
                            ? 'Zero Two is thinking...'
                            : (_isMicActive
                                ? 'Listening…'
                                : 'Type something, darling…'),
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

            // ── Send / voice button — GestureDetector OUTSIDE AnimatedBuilder
            GestureDetector(
              onTap: _isBusy || _isSubmitting
                  ? null
                  : () {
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
                      gradient: _isBusy || _isSubmitting
                          ? LinearGradient(
                              colors: [
                                tokens.textMuted.withValues(alpha: 0.2),
                                tokens.textMuted.withValues(alpha: 0.1),
                              ],
                            )
                          : tokens.heroGradient,
                      boxShadow: _isBusy || _isSubmitting
                          ? []
                          : [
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
                        key: ValueKey(_hasText || _isBusy || _isSubmitting),
                        _isBusy || _isSubmitting
                            ? Icons.hourglass_top_rounded
                            : (_hasText ? Icons.send_rounded : Icons.keyboard_voice_rounded),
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

// ─── Voice Call Dialog ────────────────────────────────────────────────────────
class _VoiceCallDialog extends StatefulWidget {
  final AppDesignTokens tokens;
  final VoiceResponseService voiceService;

  const _VoiceCallDialog({required this.tokens, required this.voiceService});

  @override
  State<_VoiceCallDialog> createState() => _VoiceCallDialogState();
}

class _VoiceCallDialogState extends State<_VoiceCallDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  bool _muted = false;
  bool _speakerOn = true;
  final _stopwatch = Stopwatch()..start();
  late final Stream<String> _timerStream;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _timerStream = Stream.periodic(
      const Duration(seconds: 1),
      (_) => _formatElapsed(),
    );

    // Greet on call connect
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        widget.voiceService.speak(
          'Hello darling~ I\'ve been waiting for your call.',
          mood: 'happy',
        );
      }
    });
  }

  String _formatElapsed() {
    final d = _stopwatch.elapsed;
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _stopwatch.stop();
    widget.voiceService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: theme.scaffoldBackgroundColor,
          border: Border.all(color: tokens.outline),
          boxShadow: [
            BoxShadow(
              color: tokens.glowColor.withValues(alpha: 0.18),
              blurRadius: 32,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pulsing avatar
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, child) => Transform.scale(
                scale: _pulseAnim.value,
                child: child,
              ),
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.heroGradient,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.45),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.favorite_rounded,
                    color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Zero Two',
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            StreamBuilder<String>(
              stream: _timerStream,
              initialData: '00:00',
              builder: (_, snap) => Text(
                snap.data ?? '00:00',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 32),
            // Controls row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Mute
                _CallBtn(
                  icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                  label: _muted ? 'Unmute' : 'Mute',
                  active: _muted,
                  tokens: tokens,
                  onTap: () {
                    setState(() => _muted = !_muted);
                    HapticFeedback.lightImpact();
                  },
                ),
                // End call (red)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.heavyImpact();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFE53935),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x55E53935),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.call_end_rounded,
                        color: Colors.white, size: 28),
                  ),
                ),
                // Speaker
                _CallBtn(
                  icon: _speakerOn
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  label: _speakerOn ? 'Speaker' : 'Earpiece',
                  active: _speakerOn,
                  tokens: tokens,
                  onTap: () {
                    setState(() => _speakerOn = !_speakerOn);
                    HapticFeedback.lightImpact();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CallBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final AppDesignTokens tokens;
  final VoidCallback onTap;

  const _CallBtn({
    required this.icon,
    required this.label,
    required this.active,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? tokens.glowColor.withValues(alpha: 0.18)
                  : tokens.panelElevated,
              border: Border.all(
                color: active ? tokens.glowColor : tokens.outline,
                width: 1.5,
              ),
            ),
            child: Icon(icon,
                color: active ? tokens.glowColor : tokens.textMuted,
                size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Animated message entry wrapper ──────────────────────────────────────────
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

// ─── AppBar icon button ───────────────────────────────────────────────────────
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