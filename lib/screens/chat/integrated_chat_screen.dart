import 'package:flutter/material.dart';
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

class _IntegratedChatScreenState extends State<IntegratedChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isTyping = false;
  final ScrollController _scrollController = ScrollController();
  late VoiceResponseService _voiceService;

  @override
  void initState() {
    super.initState();
    _initServices();
    _setupWakeWord();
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
    if (_controller.text.isEmpty) return;
    
    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: _controller.text,
      timestamp: DateTime.now(),
    );
    
    setState(() {
      _messages.add(message);
      _isTyping = true;
    });
    _controller.clear();
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final response = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: 'I heard you! How can I help you, my love?',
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

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleSpacing: 12,
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.heroGradient,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: const Icon(Icons.favorite_rounded,
                    color: Colors.white, size: 20),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      _isTyping ? 'typing…' : 'online',
                      style: GoogleFonts.outfit(
                        color: _isTyping
                            ? theme.colorScheme.primary
                            : tokens.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
                          return EnhancedChatBubble(
                            message: _messages[index],
                            isOutgoing: _messages[index].role == 'user',
                          );
                        },
                      ),
              ),
              _buildInput(theme, tokens),
            ],
          ),
        ),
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
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.18),
                    theme.colorScheme.primary.withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Icon(Icons.chat_bubble_rounded,
                  size: 40, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text(
              'Say hi to Zero Two',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a conversation and I\'ll always be here, darling.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: tokens.textMuted,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(ThemeData theme, AppDesignTokens tokens) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _circleIconButton(
              icon: Icons.attach_file_rounded,
              tokens: tokens,
              onTap: () {},
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                decoration: BoxDecoration(
                  color: tokens.panelElevated,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: tokens.outline),
                ),
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Type a message…',
                    hintStyle: GoogleFonts.outfit(
                      color: tokens.textSoft,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.heroGradient,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required AppDesignTokens tokens,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.panelElevated,
          border: Border.all(color: tokens.outline),
        ),
        child: Icon(icon, color: tokens.textMuted, size: 20),
      ),
    );
  }
}