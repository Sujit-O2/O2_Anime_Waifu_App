import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/conversation/voice_conversation_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';

class VoiceConversationPage extends StatefulWidget {
  /// Callback to send user transcript to AI and return the response text.
  /// If null, the page will call the Groq API directly with a simple prompt.
  final Future<String> Function(String transcript)? onSendMessage;

  const VoiceConversationPage({super.key, this.onSendMessage});

  @override
  State<VoiceConversationPage> createState() => _VoiceConversationPageState();
}

class _VoiceConversationPageState extends State<VoiceConversationPage>
    with SingleTickerProviderStateMixin {
  final service = VoiceConversationService.instance;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final List<_ConversationTurn> _turns = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    service.onTranscriptionReady = _handleAITranscript;
    service.addListener(_onServiceStateChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => service.startConversation(),
    );
  }

  Future<String> _handleAITranscript(String transcript) async {
    if (widget.onSendMessage != null) {
      return widget.onSendMessage!(transcript);
    }
    _turns.add(_ConversationTurn(userText: transcript, aiText: ''));
    _scrollToBottom();
    try {
      final response = await _callGroqApi(transcript);
      final aiText = response.isNotEmpty
          ? response
          : 'I\'m not sure how to respond to that.';
      _turns.last = _ConversationTurn(userText: transcript, aiText: aiText);
      _scrollToBottom();
      return aiText;
    } catch (e, st) {
      AppLogger.error('Error in voice_conversation_page', '', e, st);
      const errText = 'Sorry, I had trouble processing that.';
      _turns.last = _ConversationTurn(userText: transcript, aiText: errText);
      _scrollToBottom();
      return errText;
    }
  }

  Future<String> _callGroqApi(String transcript) async {
    final rawKey = sl<AppConfig>().groqApiKey;
    final apiKey = rawKey.split(',').first.trim();
    if (apiKey.isEmpty)
      return 'API key not configured. Set GROQ_API_KEY in .env.';
    try {
      final uri = Uri.parse(ApiConfig.groqChatUrl);
      final profileStyle = await ProfileService.instance
          .getActiveConversationStyle();
      final systemPrompt = profileStyle == null
          ? 'You are a caring anime waifu AI companion. Respond to the user\'s voice message warmly and concisely (1-3 sentences). Keep responses natural and conversational.'
          : 'You are a caring anime waifu AI companion. Respond to the user\'s voice message warmly and concisely (1-3 sentences). Keep responses natural and conversational.\n\n$profileStyle';
      final response = await secureHttpClient.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'openai/gpt-oss-120b',
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': transcript},
          ],
          'temperature': 0.7,
          'max_tokens': 150,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final choices = data['choices'] as List<dynamic>;
        if (choices.isNotEmpty) {
          final message = choices[0]['message'] as Map<String, dynamic>;
          return (message['content'] as String).trim();
        }
      }
      return '';
    } catch (e) {
      AppLogger.debug('Auto', '[VoiceConversation] API call failed: $e');
      return '';
    }
  }

  void _onServiceStateChanged() {
    if (mounted) setState(() {});
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    service.removeListener(_onServiceStateChanged);
    service.onTranscriptionReady = null;
    service.stopConversation();
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(child: _buildConversationArea()),
            _buildStatusBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          Text(
            'Voice Mode',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Auto',
                style: GoogleFonts.outfit(
                  color: service.autoRelisten
                      ? Colors.greenAccent
                      : Colors.white.withValues(alpha: 0.38),
                  fontSize: 11,
                ),
              ),
              Switch(
                value: service.autoRelisten,
                onChanged: (_) => service.toggleAutoRelisten(),
                activeColor: Colors.greenAccent,
                inactiveThumbColor: Colors.white.withValues(alpha: 0.24),
                inactiveTrackColor: Colors.white10,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConversationArea() {
    if (_turns.isEmpty) {
      return Center(
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [LauncherColors.accent, Color(0xFF7B2D8E)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: LauncherColors.accent.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 36),
              ),
            );
          },
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _turns.length,
      itemBuilder: (context, index) {
        final turn = _turns[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.person_rounded,
                    color: Colors.white.withValues(alpha: 0.54),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        turn.userText,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (turn.aiText.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: LauncherColors.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              LauncherColors.accent.withValues(alpha: 0.1),
                              const Color(0xFF7B2D8E).withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          turn.aiText,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: LauncherColors.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Thinking...',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBar() {
    final stateText = switch (service.state) {
      VoiceConversationState.idle => 'Tap mic to start',
      VoiceConversationState.listening => 'Listening...',
      VoiceConversationState.transcribing => 'Transcribing...',
      VoiceConversationState.thinking => 'AI is thinking...',
      VoiceConversationState.speaking => 'Speaking...',
    };

    final icon = switch (service.state) {
      VoiceConversationState.listening => Icons.mic,
      VoiceConversationState.speaking => Icons.volume_up,
      VoiceConversationState.thinking => Icons.psychology,
      _ => Icons.mic_none,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF0D0B15).withValues(alpha: 0.95),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              final active =
                  service.state == VoiceConversationState.listening ||
                  service.state == VoiceConversationState.speaking;
              return Transform.scale(
                scale: active ? _pulseAnimation.value : 1.0,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? LauncherColors.accent.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05),
                  ),
                  child: Icon(
                    icon,
                    color: active
                        ? LauncherColors.accent
                        : Colors.white.withValues(alpha: 0.38),
                    size: 22,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Text(
            stateText,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationTurn {
  final String userText;
  final String aiText;
  const _ConversationTurn({required this.userText, required this.aiText});
}
