import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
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
import 'package:anime_waifu/core/launcher_colors.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';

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
  // ignore: unused_field
  late Animation<double> _inputGlowAnim;
  // ignore: unused_field
  late Animation<double> _micPulseAnim;
  // ignore: unused_field
  late Animation<double> _sendBounceAnim;
  late Animation<double> _glassShimmerAnim;
  late Animation<double> _scrollFadeAnim;
  bool _showScrollToBottom = false;
  final double _scrollThreshold = 100.0;

  @override
  void initState() {
    super.initState();
    unawaited(_initServices());
    unawaited(_loadHistory());
    _setupWakeWord();
    _setupAnimations();
    _controller.addListener(_onTextChanged);
    _setupScrollListener();
    // Rebuild when focus changes so border glow updates
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadHistory() async {
    final loaded = await LocalCacheService.loadMessages(personaId: WaifuProfiles.current.id);
    if (loaded.isNotEmpty && mounted) {
      setState(() {
        _messages.addAll(loaded);
        for (final m in loaded) {
          _history.add({'role': m.role, 'content': m.content});
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  Future<void> _saveHistory() async {
    final pid = WaifuProfiles.current.id;
    await LocalCacheService.saveMessages(_messages, personaId: pid);
    try {
      await FirestoreService().saveChatHistory(_messages, personaId: pid);
    } catch (_) {}
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      final isAtBottom =
          position.pixels >= position.maxScrollExtent - _scrollThreshold;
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
      CurvedAnimation(
          parent: _scrollFadeController, curve: Curves.easeOutCubic),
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
            const SnackBar(
                content: Text('Voice recognition failed. Please try again.')),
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
    _sendBounceController
        .forward()
        .then((_) => _sendBounceController.reverse());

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
    unawaited(_saveHistory());

    // ── STEP 1: Check Strict Voice/Text Command Normalizer ─────────────────────
    final syntheticAction = VoiceCommandNormalizer.normalize(text);
    if (syntheticAction != null) {
      final actionRes = await _dispatchActions(syntheticAction);

      final replyContent = actionRes?.assistantMessage ??
          'Executed command for you, darling~ 💕';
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
    unawaited(_saveHistory());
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

    final finalDisplayContent =
        actionRes?.assistantMessage ?? _cleanActionTags(replyText);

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
    unawaited(_saveHistory());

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
        const SnackBar(
            content: Text('Please wait, processing previous message...')),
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
          const SnackBar(
              content: Text(
                  'Could not start voice recognition. Check microphone permission.')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController
          .animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      )
          .then((_) {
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
      builder: (_) =>
          _VoiceCallDialog(tokens: tokens, voiceService: _voiceService),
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
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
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

  // ── AppBar ─────────────────────────────────────────────────────────────────
  Widget _buildGlassAppBar(ThemeData theme, AppDesignTokens tokens) {
    final isDark = theme.brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 10, 16, 14),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.75),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Back button
              _AppBarBtn(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: () => Navigator.of(context).maybePop(),
                isDark: isDark,
                size: 36,
              ),
              const SizedBox(width: 12),
              // Avatar with online ring
              Stack(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.glowColor
                          .withValues(alpha: isDark ? 0.25 : 0.15),
                      border: Border.all(
                        color: tokens.glowColor.withValues(alpha: 0.6),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: tokens.glowColor,
                        size: 20,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 1,
                    right: 1,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF22C55E),
                        border: Border.all(
                          color: isDark ? Colors.black : Colors.white,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Name + status
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      WaifuProfiles.current.name,
                      style: GoogleFonts.inter(
                        color: theme.colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        key: ValueKey(_isTyping),
                        _isTyping ? 'typing...' : 'Active now',
                        style: GoogleFonts.inter(
                          color: _isTyping
                              ? tokens.glowColor
                              : (isDark ? Colors.white54 : Colors.black45),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Action buttons
              _AppBarBtn(
                icon: Icons.videocam_outlined,
                onTap: () => _openCallDialog(tokens),
                isDark: isDark,
                size: 38,
              ),
              const SizedBox(width: 8),
              _AppBarBtn(
                icon: Icons.more_horiz_rounded,
                onTap: () => GameSoundsService.instance.playTap(),
                isDark: isDark,
                size: 38,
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
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: _messages.length + 1,
            itemBuilder: (_, index) {
              if (index == _messages.length) {
                return _isTyping
                    ? Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: TypingIndicator(sender: WaifuProfiles.current.name),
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
        ),
        // Glass fade overlay at bottom
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 60,
          child: AnimatedBuilder(
            animation: _scrollFadeAnim,
            builder: (_, _) => IgnorePointer(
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
          left: 0,
          right: 0,
          bottom: 24,
          child: Center(
            child: AnimatedBuilder(
            animation: _scrollFadeAnim,
            builder: (_, _) => Transform.scale(
              scale: 0.5 + 0.5 * _scrollFadeAnim.value,
              child: Opacity(
                opacity: _scrollFadeAnim.value,
                child: IgnorePointer(
                  ignoring: !_showScrollToBottom,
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
      ),
    ),
  ],
);
  }

  // ── Empty state ────────────────────────────────────────────────────────────
  Widget _buildEmptyState(ThemeData theme, AppDesignTokens tokens) {
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Avatar with pulsing glow ring
            AnimatedBuilder(
              animation: _glassShimmerAnim,
              builder: (_, _) {
                final v = _glassShimmerAnim.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer pulse ring
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            tokens.glowColor.withValues(alpha: 0.06 + 0.06 * v),
                      ),
                    ),
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.glowColor
                            .withValues(alpha: isDark ? 0.18 : 0.12),
                        border: Border.all(
                          color: tokens.glowColor.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 48,
                          color: tokens.glowColor,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),
              Text(
              WaifuProfiles.current.name,
              style: GoogleFonts.inter(
                color: theme.colorScheme.onSurface,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your AI companion is ready to chat.\nSay something to get started!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: isDark ? Colors.white54 : Colors.black45,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),
            // Suggestion chips
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                _SuggestionChip(
                  icon: Icons.waving_hand_rounded,
                  text: 'Say hello!',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'Hello darling!';
                    _sendMessage();
                  },
                  tokens: tokens,
                  isDark: isDark,
                ),
                _SuggestionChip(
                  icon: Icons.sentiment_satisfied_alt_rounded,
                  text: 'How are you?',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'How are you?';
                    _sendMessage();
                  },
                  tokens: tokens,
                  isDark: isDark,
                ),
                _SuggestionChip(
                  icon: Icons.lightbulb_outline_rounded,
                  text: 'Tell me a joke',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'Tell me a joke';
                    _sendMessage();
                  },
                  tokens: tokens,
                  isDark: isDark,
                ),
                _SuggestionChip(
                  icon: Icons.auto_stories_rounded,
                  text: 'Tell me a story',
                  onTap: () {
                    GameSoundsService.instance.playTap();
                    _controller.text = 'Tell me a story';
                    _sendMessage();
                  },
                  tokens: tokens,
                  isDark: isDark,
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
    final isDark = theme.brightness == Brightness.dark;
    final isFocused = _focusNode.hasFocus;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.8),
                  isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.white.withValues(alpha: 0.6),
                ],
              ),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.black.withValues(alpha: 0.05),
                width: 1.2,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Attach button
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? Colors.black.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.05),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                        width: 1,
                      ),
                    ),
                    child: Icon(Icons.add_rounded, color: isDark ? Colors.white70 : Colors.black87, size: 22),
                  ),
                ),
                
                const SizedBox(width: 8),

                // Text Field
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 48, maxHeight: 120),
                    decoration: BoxDecoration(
                      color: isDark 
                          ? Colors.black.withValues(alpha: isFocused ? 0.3 : 0.2)
                          : Colors.white.withValues(alpha: isFocused ? 0.9 : 0.7),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isFocused ? tokens.glowColor.withValues(alpha: 0.6) : Colors.transparent,
                        width: isFocused ? 1.5 : 1.0,
                      ),
                      boxShadow: isFocused ? [
                        BoxShadow(
                          color: tokens.glowColor.withValues(alpha: 0.15),
                          blurRadius: 16,
                          spreadRadius: -2,
                          offset: const Offset(0, 4),
                        )
                      ] : null,
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: GoogleFonts.inter(
                        color: theme.colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        height: 1.35,
                      ),
                      decoration: InputDecoration(
                        hintText: _isBusy || _isSubmitting
                            ? 'Processing...'
                            : 'Message...',
                        hintStyle: GoogleFonts.inter(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 13),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Send/Mic button
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_isBusy || _isSubmitting) return;
                    if (_hasText) {
                      _sendMessage();
                    } else {
                      _toggleMic();
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _hasText ? tokens.glowColor : (isDark ? Colors.white12 : Colors.black12),
                        border: Border.all(
                          color: _hasText ? Colors.transparent : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
                          width: 1,
                        ),
                        boxShadow: _hasText
                            ? [
                                BoxShadow(
                                    color: tokens.glowColor.withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    spreadRadius: -2,
                                    offset: const Offset(0, 4))
                              ]
                            : null,
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                            child: child,
                          ),
                          child: _isBusy || _isSubmitting
                              ? const Icon(Icons.stop_rounded, key: ValueKey('stop'), color: Colors.white, size: 22)
                              : (_hasText
                                  ? const Icon(Icons.arrow_upward_rounded, key: ValueKey('send'), color: Colors.white, size: 22)
                                  : Icon(Icons.mic_rounded, key: const ValueKey('mic'), color: isDark || _hasText ? Colors.white : Colors.black87, size: 22)),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── AppBar Icon Button ────────────────────────────────────────────────────────
class _AppBarBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  final double size;

  const _AppBarBtn({
    required this.icon,
    required this.onTap,
    required this.isDark,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(size / 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size / 2),
        splashColor: Colors.grey.withValues(alpha: 0.2),
        highlightColor: Colors.grey.withValues(alpha: 0.1),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Icon(
              icon,
              size: 20,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Suggestion Chip ───────────────────────────────────────────────────────────
class _SuggestionChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final AppDesignTokens tokens;
  final bool isDark;

  const _SuggestionChip({
    required this.icon,
    required this.text,
    required this.onTap,
    required this.tokens,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        splashColor: tokens.glowColor.withValues(alpha: 0.12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: tokens.glowColor,
              ),
              const SizedBox(width: 7),
              Text(
                text,
                style: GoogleFonts.inter(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.87)
                      : Colors.black87,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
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
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 32),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.06),
                width: 1,
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing avatar
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, child) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: child,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.glowColor.withValues(alpha: 0.1),
                        ),
                      ),
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.glowColor
                              .withValues(alpha: isDark ? 0.25 : 0.15),
                          border: Border.all(
                            color: tokens.glowColor.withValues(alpha: 0.7),
                            width: 2.5,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: tokens.glowColor,
                            size: 42,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  WaifuProfiles.current.name,
                  style: GoogleFonts.inter(
                    color: theme.colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                StreamBuilder<String>(
                  stream: _timerStream,
                  initialData: '00:00',
                  builder: (_, snap) => Text(
                    snap.data ?? '00:00',
                    style: GoogleFonts.inter(
                      color: isDark ? Colors.white54 : Colors.black45,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                // Controls row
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
                    // End call button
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
                          color: LauncherColors.red,
                          boxShadow: [
                            BoxShadow(
                              color: LauncherColors.red.withValues(alpha: 0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.call_end_rounded,
                          color: Colors.white,
                          size: 28,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? tokens.glowColor.withValues(alpha: 0.2)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.06)),
              border: Border.all(
                color: active
                    ? tokens.glowColor.withValues(alpha: 0.7)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.1)),
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              color: active
                  ? tokens.glowColor
                  : (isDark ? Colors.white70 : Colors.black54),
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              color: isDark ? Colors.white54 : Colors.black45,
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
