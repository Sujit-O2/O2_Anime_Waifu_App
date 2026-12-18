import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'dart:math';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class MultiTurnReasoningPage extends StatefulWidget {
  // TODO: Ensure TextEditingController is disposed

  const MultiTurnReasoningPage({super.key});
  @override
  State<MultiTurnReasoningPage> createState() => _MultiTurnReasoningPageState();
}

class _MultiTurnReasoningPageState extends State<MultiTurnReasoningPage>
    with TickerProviderStateMixin {
  // TODO: Ensure TextEditingController is disposed

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;
  int _turnCount = 0;

  late AnimationController _emptyStateCtrl;
  late AnimationController _bubbleSlideCtrl;

  @override
  void initState() {
    super.initState();
    _emptyStateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _bubbleSlideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _emptyStateCtrl.dispose();
    _bubbleSlideCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _loading) return;

    HapticGate.run(HapticFeedback.mediumImpact);
    _inputCtrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _loading = true;
    });
    _turnCount++;
    _bubbleSlideCtrl.forward(from: 0);
    _scrollToBottom();

    try {
      final apiMessages = AiRequestContextLimiter.limitConversationText([
        {
          'role': 'system',
          'content':
              'You are a reasoning assistant. Think step by step. Break down complex problems into clear logical steps. Show your reasoning chain. Be thorough but concise. Use numbered steps for clarity.',
        },
        ..._messages.map(
          (m) => <String, dynamic>{
            'role': m['role']!,
            'content': m['content']!,
          },
        ),
      ]);

      final resp = await secureHttpClient
          .post(
            Uri.parse(ApiConfig.groqChatUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': apiMessages,
              'temperature': 0.4,
              'max_tokens': 2000,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final content =
            data['choices']?[0]?['message']?['content'] ??
            'No response generated.';
        if (mounted) {
          setState(
            () => _messages.add({'role': 'assistant', 'content': content}),
          );
          _bubbleSlideCtrl.forward(from: 0);
        }
      } else {
        if (mounted) {
          setState(
            () => _messages.add({
              'role': 'assistant',
              'content': 'Error: Failed to get response (${resp.statusCode})',
            }),
          );
        }
      }
    } catch (e, st) {
      AppLogger.error('Error', 'Exception caught', e, st);
      if (mounted) {
        setState(
          () => _messages.add({'role': 'assistant', 'content': 'Error: $e'}),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _turnCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildTurnCounter(tokens, theme),
              Expanded(child: _buildMessages(tokens)),
              _buildInputArea(tokens, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.psychology, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Multi-Turn Reasoning',
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (_messages.isNotEmpty)
            IconButton(
              onPressed: _clearChat,
              icon: Icon(
                Icons.delete_outline,
                color: tokens.textMuted,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTurnCounter(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timeline, color: theme.colorScheme.primary, size: 16),
          const SizedBox(width: 8),
          Text(
            'Turn $_turnCount • Chain of Thought',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages(AppDesignTokens tokens) {
    if (_messages.isEmpty) {
      return _buildEmptyState(tokens);
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length + (_loading ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _messages.length) {
          return _buildTypingIndicator(tokens);
        }
        final msg = _messages[i];
        final isUser = msg['role'] == 'user';
        return _buildMessageBubble(msg['content']!, isUser, tokens, i);
      },
    );
  }

  Widget _buildEmptyState(AppDesignTokens tokens) {
    return AnimatedBuilder(
      animation: _emptyStateCtrl,
      builder: (context, _) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  for (int i = 0; i < 5; i++)
                    Transform.translate(
                      offset: Offset(
                        sin(_emptyStateCtrl.value * 2 * pi + i * pi / 2.5) * 35,
                        cos(_emptyStateCtrl.value * 2 * pi + i * pi / 2.5) * 25,
                      ),
                      child: Opacity(
                        opacity:
                            0.12 +
                            0.06 * sin(_emptyStateCtrl.value * 2 * pi + i),
                        child: Icon(
                          [
                            Icons.help_outline,
                            Icons.psychology,
                            Icons.lightbulb_outline,
                            Icons.arrow_forward_ios,
                            Icons.check_circle_outline,
                          ][i],
                          size: 24,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  Icon(
                    Icons.lightbulb_outline,
                    size: 64,
                    color: tokens.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Complex questions, broken down',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ask anything that benefits from step-by-step reasoning.',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(
    String text,
    bool isUser,
    AppDesignTokens tokens,
    int index,
  ) {
    final theme = Theme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index.isEven ? 0 : 100)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(isUser ? 20 * (1 - value) : -20 * (1 - value), 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.85,
          ),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: isUser
                ? LinearGradient(
                    colors: [
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.2),
                      Theme.of(
                        context,
                      ).colorScheme.secondary.withValues(alpha: 0.15),
                    ],
                  )
                : null,
            color: isUser ? null : tokens.panelElevated,
            border: Border.all(
              color: isUser
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
                  : tokens.outline,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(Icons.smart_toy, size: 14, color: tokens.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        'Reasoning Chain',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              SelectableText(
                text,
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator(AppDesignTokens tokens) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: tokens.panelElevated,
          border: Border.all(color: tokens.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Thinking step by step...',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea(AppDesignTokens tokens, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.panelElevated,
        border: Border(top: BorderSide(color: tokens.outline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ask a complex question...',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _send,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
