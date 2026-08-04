import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/services/ai/wake_word_service.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/integrations/open_app_service.dart';
import 'package:anime_waifu/services/ui/particle_effects_engine.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/stt.dart';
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
  final SpeechService _speechService = SpeechService();
  StreamSubscription<String>? _wakeWordSubscription;

  /// Full conversation history sent to Groq each time (includes system prompt)
  final List<Map<String, dynamic>> _history = [
    {'role': 'system', 'content': _kSystemPrompt},
  ];

  // ── Animations ─────────────────────────────────────────────────────────────
  late AnimationController _inputGlowController;
  late AnimationController _micPulseController;
  late AnimationController _sendBounceController;
  late AnimationController _glassShimmerController;
  late AnimationController _scrollFadeController;
  late Animation<double> _inputGlowAnim;
  late Animation<double> _micPulseAnim;
  late Animation<double> _sendBounceAnim;
  late Animation<double> _glassShimmerAnim;
  late Animation<double> _scrollFadeAnim;
  bool _showScrollToBottom = false;
  final double _scrollThreshold = 100.0;

  @override
  void initState() {
    super.initState();
    unawaited(_initServices());
    _setupWakeWord();
    _setupAnimations();
    _controller.addListener(_onTextChanged);
    _setupScrollListener();
    // Rebuild when focus changes so border glow updates
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      final isAtBottom = position.pixels >= position.maxScrollExtent - _scrollThreshold;
      if (isAtBottom && _showScrollToBottom) {
        setState(() => _showScrollToBottom = false);
        _scrollFadeController.reverse();
      } else if (!isAtBottom && !_showScrollToBottom) {
        setState(() => _showScrollToBottom = true);
        _scrollFadeController.forward();
      }
    });
  }

  void _setupAnimations() {
    _inputGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _micPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _sendBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _glassShimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _inputGlowAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _inputGlowController, curve: Curves.easeInOut),
    );

    _micPulseAnim = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _micPulseController, curve: Curves.easeInOut),
    );

    _sendBounceAnim = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _sendBounceController, curve: Curves.easeOut),
    );

    _glassShimmerAnim = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _glassShimmerController, curve: Curves.linear),
    );

    _scrollFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scrollFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scrollFadeController, curve: Curves.easeOutCubic),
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
      await _speechService.init();
      _speechService.onResult = (String text, bool isFinal) {
        if (!mounted) return;
        if (isFinal && text.isNotEmpty) {
          _controller.text = text;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: text.length),
          );
          // Auto-send after STT completes
          _sendMessage();
        }
      };
      _speechService.onStatus = (String status) {
        if (!mounted) return;
        if (status == 'notListening' || status == 'done') {
          if (_isMicActive) {
            setState(() => _isMicActive = false);
            _micPulseController.stop();
            _micPulseController.reset();
          }
        }
      };
      _speechService.onError = (String error) {
        debugPrint('[IntegratedChatScreen] STT error: $error');
        if (mounted) {
          setState(() {
            _isMicActive = false;
            _isBusy = false;
            _isSubmitting = false;
          });
          _micPulseController.stop();
          _micPulseController.reset();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Voice recognition failed. Please try again.')),
          );
        }
      };
    } catch (e) {
      debugPrint('[IntegratedChatScreen] _initServices failed: $e');
    }
  }

  void _setupWakeWord() {
    _wakeWordSubscription = WakeWordService().onDetected.listen((phrase) {
      if (mounted) {
        GameSoundsService.instance.playNotification();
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

    // Haptic + sound for send action
    GameSoundsService.instance.playTap();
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
  void _toggleMic() async {
    if (_isBusy || _isSubmitting) {
      GameSoundsService.instance.playAlert();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait, processing previous message...')),
      );
      return;
    }
    // Distinct haptic pattern for mic toggle
    GameSoundsService.instance.playSpin();
    
    if (_isMicActive) {
      // Stop listening
      await _speechService.stopListening();
      setState(() => _isMicActive = false);
      _micPulseController.stop();
      _micPulseController.reset();
    } else {
      // Start listening
      setState(() => _isMicActive = true);
      _micPulseController.repeat(reverse: true);
      
      final started = await _speechService.startListening();
      if (!started && mounted) {
        setState(() => _isMicActive = false);
        _micPulseController.stop();
        _micPulseController.reset();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start voice recognition. Check microphone permission.')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      ).then((_) {
        if (mounted) {
          setState(() => _showScrollToBottom = false);
          _scrollFadeController.reverse();
        }
      });
    });
  }

  void _manualScrollToBottom() {
    GameSoundsService.instance.playTap();
    _scrollToBottom();
  }

  // ─── Voice call dialog ────────────────────────────────────────────────────
  void _openCallDialog(AppDesignTokens tokens) {
    GameSoundsService.instance.playReveal();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _VoiceCallDialog(tokens: tokens, voiceService: _voiceService),
    );
  }

  @override
  void dispose() {
    _wakeWordSubscription?.cancel();
    _speechService.cancel();
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _inputGlowController.dispose();
    _micPulseController.dispose();
    _sendBounceController.dispose();
    _glassShimmerController.dispose();
    _scrollFadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return ChangeNotifierProvider(
      create: (_) => ParticleEngine(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.scaffoldBackgroundColor,
                theme.scaffoldBackgroundColor.withValues(alpha: 0.95),
                tokens.panel,
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                _buildGlassAppBar(theme, tokens),
                Expanded(
                  child: _messages.isEmpty && !_isTyping
                      ? _buildEmptyState(theme, tokens)
                      : _buildMessageList(theme, tokens),
                ),
                _buildGlassInputBar(theme, tokens),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Glass AppBar ─────────────────────────────────────────────────────────
  Widget _buildGlassAppBar(ThemeData theme, AppDesignTokens tokens) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.panelElevated.withValues(alpha: 0.7),
                tokens.panelElevated.withValues(alpha: 0.3),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: tokens.outline.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              // Glass avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.glowColor.withValues(alpha: 0.4),
                      tokens.tertiary.withValues(alpha: 0.3),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Zero Two',
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        key: ValueKey(_isTyping),
                        _isTyping ? 'typing...' : 'online',
                        style: GoogleFonts.outfit(
                          color: _isTyping
                              ? tokens.glowColor
                              : const Color(0xFF4CAF50),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Glass action buttons
              _GlassIconButton(
                icon: Icons.videocam_rounded,
                onTap: () {
                  _openCallDialog(tokens);
                },
                tokens: tokens,
              ),
              const SizedBox(width: 10),
              _GlassIconButton(
                icon: Icons.more_vert_rounded,
                onTap: () {
                  GameSoundsService.instance.playTap();
                },
                tokens: tokens,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Message List ─────────────────────────────────────────────────────────
  Widget _buildMessageList(ThemeData theme, AppDesignTokens tokens) {
    return Stack(
      children: [
        Positioned.fill(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
        // Glass fade overlay at bottom
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 60,
          child: AnimatedBuilder(
            animation: _scrollFadeAnim,
            builder: (_, __) => IgnorePointer(
              ignoring: !_showScrollToBottom,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 8 * _scrollFadeAnim.value,
                    sigmaY: 8 * _scrollFadeAnim.value,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          tokens.panel.withValues(alpha: 0.0),
                          tokens.panel.withValues(
                            alpha: 0.6 * _scrollFadeAnim.value,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Scroll to bottom glass button
        Positioned(
          right: 20,
          bottom: 16,
          child: AnimatedBuilder(
            animation: _scrollFadeAnim,
            builder: (_, __) => Transform.scale(
              scale: 0.5 + 0.5 * _scrollFadeAnim.value,
              child: Opacity(
                opacity: _scrollFadeAnim.value,
                child: GestureDetector(
                  onTap: _manualScrollToBottom,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          tokens.panelElevated.withValues(alpha: 0.85),
                          tokens.panel.withValues(alpha: 0.7),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tokens.glowColor.withValues(alpha: 0.25),
                          blurRadius: 16,
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          color: Colors.white.withValues(alpha: 0.05),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: tokens.textMuted,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
            // Glassmorphic avatar
            AnimatedBuilder(
              animation: _glassShimmerAnim,
              builder: (_, child) {
                final shimmerValue = _glassShimmerAnim.value;
                return Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        tokens.glowColor.withValues(alpha: 0.3 + 0.1 * shimmerValue),
                        tokens.tertiary.withValues(alpha: 0.2),
                        tokens.glowColor.withValues(alpha: 0.15),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.glowColor.withValues(alpha: 0.35),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.08),
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 48,
                          color: tokens.glowColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            // Glass title
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.1),
                        Colors.white.withValues(alpha: 0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Say hi to Zero Two 💕',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Start a conversation and I\'ll always be here, darling.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: tokens.textMuted.withValues(alpha: 0.8),
                fontSize: 15,
                height: 1.6,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 24),
            // Glass suggestion chips
            _GlassSuggestionChip(
              text: 'Hello darling!',
              onTap: () {
                GameSoundsService.instance.playTap();
                _controller.text = 'Hello darling!';
                _sendMessage();
              },
              tokens: tokens,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _GlassSuggestionChip(
                  text: 'How are you?',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'How are you?';
                    _sendMessage();
                  },
                  tokens: tokens,
                ),
                const SizedBox(width: 10),
                _GlassSuggestionChip(
                  text: 'Tell me a joke',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'Tell me a joke';
                    _sendMessage();
                  },
                  tokens: tokens,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Glass Input bar ──────────────────────────────────────────────────────
  Widget _buildGlassInputBar(ThemeData theme, AppDesignTokens tokens) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.panelElevated.withValues(alpha: 0.5),
                tokens.panelElevated.withValues(alpha: 0.8),
              ],
            ),
            border: Border(
              top: BorderSide(
                color: tokens.outline.withValues(alpha: 0.25),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
              child: Transform.translate(
                offset: const Offset(-14, 0),
                child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                // ── Mic button with glass effect ──────────────────────────
                GestureDetector(
                  onTap: _isBusy || _isSubmitting ? null : _toggleMic,
                  child: AnimatedBuilder(
                    animation: _micPulseAnim,
                    builder: (_, __) {
                      return Transform.scale(
                        scale: _isMicActive ? _micPulseAnim.value : 1.0,
                        child: Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _isMicActive
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      tokens.glowColor.withValues(alpha: 0.6),
                                      tokens.tertiary.withValues(alpha: 0.5),
                                    ],
                                  )
                                : null,
                            color: _isMicActive ? null : tokens.panel,
                            border: Border.all(
                              color: _isMicActive
                                  ? Colors.white.withValues(alpha: 0.3)
                                  : tokens.outline,
                              width: 1.5,
                            ),
                            boxShadow: _isMicActive
                                ? [
                                    BoxShadow(
                                      color: tokens.glowColor.withValues(alpha: 0.4),
                                      blurRadius: 16,
                                      spreadRadius: -2,
                                    ),
                                  ]
                                : null,
                          ),
                          child: ClipOval(
                            child: BackdropFilter(
                              filter: _isMicActive
                                  ? ImageFilter.blur(sigmaX: 6, sigmaY: 6)
                                  : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                              child: Container(
                                color: Colors.white.withValues(alpha: _isMicActive ? 0.05 : 0),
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
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(width: 10),

                // ── Glass text field ────────────────────────────────────────
                Expanded(
                  child: AnimatedBuilder(
                    animation: _inputGlowAnim,
                    builder: (_, __) {
                      final isFocused = _focusNode.hasFocus;
                      return Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              tokens.panel.withValues(alpha: 0.6),
                              tokens.panelElevated.withValues(alpha: 0.4),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isFocused
                                ? tokens.glowColor.withValues(
                                    alpha: 0.3 + 0.2 * _inputGlowAnim.value)
                                : tokens.outline.withValues(alpha: 0.8),
                            width: isFocused ? 1.5 : 1.0,
                          ),
                          boxShadow: isFocused
                              ? [
                                  BoxShadow(
                                    color: tokens.glowColor.withValues(
                                        alpha: 0.15 * _inputGlowAnim.value),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: TextField(
                              controller: _controller,
                              focusNode: _focusNode,
                              minLines: 1,
                              maxLines: 5,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.onSurface,
                                fontSize: 15,
                                height: 1.4,
                                letterSpacing: 0.2,
                              ),
                              decoration: InputDecoration(
                                hintText: _isBusy || _isSubmitting
                                    ? 'Zero Two is thinking...'
                                    : (_isMicActive
                                        ? 'Listening...'
                                        : 'Type something, darling...'),
                                hintStyle: GoogleFonts.outfit(
                                  color: tokens.textSoft.withValues(alpha: 0.6),
                                  fontSize: 14,
                                  letterSpacing: 0.2,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 14),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(width: 10),

                // ── Glass send/voice button ─────────────────────────────────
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
                      alignment: Alignment.centerLeft,
                      scale: _sendBounceAnim.value,
                      child: Container(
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
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    tokens.glowColor.withValues(alpha: 0.8),
                                    tokens.tertiary.withValues(alpha: 0.7),
                                  ],
                                ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                          boxShadow: _isBusy || _isSubmitting
                              ? []
                              : [
                                  BoxShadow(
                                    color: tokens.glowColor.withValues(
                                        alpha: _hasText ? 0.45 : 0.25),
                                    blurRadius: _hasText ? 20 : 14,
                                    offset: const Offset(0, 4),
                                    spreadRadius: -2,
                                  ),
                                ],
                        ),
                        child: ClipOval(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                            child: Container(
                              color: Colors.white.withValues(alpha: 0.05),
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
                                      : (_hasText
                                          ? Icons.send_rounded
                                          : Icons.keyboard_voice_rounded),
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

// ─── Glass Icon Button ─────────────────────────────────────────────────────────
class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final AppDesignTokens tokens;

  const _GlassIconButton({
    required this.icon,
    required this.onTap,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.1),
              Colors.white.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
            child: Container(
              color: Colors.white.withValues(alpha: 0.02),
              child: Icon(icon, color: tokens.textMuted, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Glass Suggestion Chip ─────────────────────────────────────────────────────
class _GlassSuggestionChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final AppDesignTokens tokens;

  const _GlassSuggestionChip({
    required this.text,
    required this.onTap,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tokens.glowColor.withValues(alpha: 0.15),
              tokens.tertiary.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: tokens.glowColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Container(
              color: Colors.white.withValues(alpha: 0.03),
              child: Text(
                text,
                style: GoogleFonts.outfit(
                  color: tokens.glowColor.withValues(alpha: 0.9),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tokens.panelElevated.withValues(alpha: 0.8),
                  tokens.panel.withValues(alpha: 0.6),
                ],
              ),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.2),
                  blurRadius: 40,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing glass avatar
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, child) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: child,
                  ),
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          tokens.glowColor.withValues(alpha: 0.5),
                          tokens.tertiary.withValues(alpha: 0.4),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tokens.glowColor.withValues(alpha: 0.5),
                          blurRadius: 35,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          color: Colors.white.withValues(alpha: 0.08),
                          child: const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Zero Two',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<String>(
                  stream: _timerStream,
                  initialData: '00:00',
                  builder: (_, snap) => Text(
                    snap.data ?? '00:00',
                    style: GoogleFonts.outfit(
                      color: tokens.textMuted.withValues(alpha: 0.8),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                // Glass controls row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _GlassCallBtn(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      label: _muted ? 'Unmute' : 'Mute',
                      active: _muted,
                      tokens: tokens,
                      onTap: () {
                        GameSoundsService.instance.playTap();
                        setState(() => _muted = !_muted);
                      },
                    ),
                    // End call (red)
                    GestureDetector(
                      onTap: () {
                        GameSoundsService.instance.playWrong();
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFFF5252).withValues(alpha: 0.9),
                              const Color(0xFFD32F2F).withValues(alpha: 0.8),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD32F2F).withValues(alpha: 0.5),
                              blurRadius: 20,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                            child: Container(
                              color: Colors.white.withValues(alpha: 0.05),
                              child: const Icon(
                                Icons.call_end_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _GlassCallBtn(
                      icon: _speakerOn
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      label: _speakerOn ? 'Speaker' : 'Earpiece',
                      active: _speakerOn,
                      tokens: tokens,
                      onTap: () {
                        GameSoundsService.instance.playTap();
                        setState(() => _speakerOn = !_speakerOn);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassCallBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final AppDesignTokens tokens;
  final VoidCallback onTap;

  const _GlassCallBtn({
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
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        tokens.glowColor.withValues(alpha: 0.3),
                        tokens.tertiary.withValues(alpha: 0.2),
                      ],
                    )
                  : LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.08),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
              border: Border.all(
                color: active
                    ? tokens.glowColor.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.12),
                width: 1.5,
              ),
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                child: Container(
                  color: Colors.white.withValues(alpha: 0.02),
                  child: Icon(
                    icon,
                    color: active ? tokens.glowColor : tokens.textMuted,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: tokens.textMuted.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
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
        vsync: this, duration: const Duration(milliseconds: 400));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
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
