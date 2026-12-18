import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/widgets/ai_disclaimer_banner.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class AiTherapistPage extends StatefulWidget {
  const AiTherapistPage({super.key});
  @override
  State<AiTherapistPage> createState() => _AiTherapistPageState();
}

class _AiTherapistPageState extends State<AiTherapistPage>
    with TickerProviderStateMixin {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  late AnimationController _moodBreathCtrl;
  late AnimationController _avatarGlowCtrl;

  static const _moodEmojis = ['😊', '😐', '😔', '😰', '😤', '🥱', '🥰'];
  int _selectedMood = -1;

  static const _quickPrompts = [
    'I need to vent',
    'I feel anxious',
    'I can\'t sleep',
    'I feel lonely',
    'I\'m stressed about work',
    'I need motivation',
  ];

  @override
  void initState() {
    super.initState();
    _moodBreathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _avatarGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _moodBreathCtrl.dispose();
    _avatarGlowCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || _loading) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    _inputCtrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _loading = true;
    });
    _scroll();

    try {
      final moodContext = _selectedMood >= 0
          ? '\nCurrent mood: ${_moodEmojis[_selectedMood]}'
          : '';
      final profileStyle = await ProfileService.instance
          .getActiveConversationStyle();
      final profileContext = profileStyle == null ? '' : '\n\n$profileStyle';
      final aiMessages = AiRequestContextLimiter.limitConversationText([
        {
          'role': 'system',
          'content':
              'You are Zero Two, a caring and empathetic AI companion. Act as a gentle therapist - listen deeply, validate feelings, ask thoughtful questions, and offer practical coping strategies. Be warm, non-judgmental, and supportive. Keep responses concise (2-4 sentences). Never diagnose or prescribe medication. If someone is in crisis, gently suggest professional help.$moodContext$profileContext',
        },
        ..._messages.map(
          (m) => <String, dynamic>{
            'role': m['role'] ?? 'user',
            'content': m['content'] ?? '',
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
              'messages': aiMessages,
              'temperature': 0.7,
              'max_tokens': 500,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        String content = 'I\'m here for you. Can you tell me more?';
        if (decoded is Map) {
          final choices = decoded['choices'];
          if (choices is List && choices.isNotEmpty) {
            final firstChoice = choices.first;
            if (firstChoice is Map) {
              final message = firstChoice['message'];
              if (message is Map) {
                final text = message['content']?.toString();
                if (text != null && text.isNotEmpty) content = text;
              }
            }
          }
        }
        if (mounted) {
          setState(
            () => _messages.add({'role': 'assistant', 'content': content}),
          );
        }
      }
    } catch (e, st) {
      AppLogger.error('AiTherapist.send', '', e, st);
      if (mounted) {
        setState(
          () => _messages.add({
            'role': 'assistant',
            'content':
                'I\'m here. Take a deep breath with me. What\'s on your mind? 💜',
          }),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
      _scroll();
    }
  }

  void _scroll() {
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
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              tokens.panel,
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: AiDisclaimerBanner(
                  kind: AiDisclaimerKind.mentalHealth,
                  dense: true,
                ),
              ),
              const SizedBox(height: 8),
              _buildMoodSelector(tokens, theme),
              Expanded(child: _buildMessages(tokens, theme)),
              if (_messages.isEmpty) _buildQuickPrompts(tokens, theme),
              _buildInput(tokens, theme),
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
          AnimatedBuilder(
            animation: _avatarGlowCtrl,
            builder: (context, child) {
              return Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(
                        alpha: 0.2 + _avatarGlowCtrl.value * 0.2,
                      ),
                      blurRadius: 12 + _avatarGlowCtrl.value * 8,
                      spreadRadius: 1 + _avatarGlowCtrl.value * 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Colors.white,
                  size: 22,
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Therapist',
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Safe space \u2022 No judgment',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMoodSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _moodEmojis.length,
        itemBuilder: (_, i) {
          final selected = _selectedMood == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedMood = selected ? -1 : i),
            child: AnimatedBuilder(
              animation: _moodBreathCtrl,
              builder: (context, child) {
                final breathScale = selected
                    ? 1.0 + (_moodBreathCtrl.value * 0.08)
                    : 1.0;
                return Transform.scale(
                  scale: breathScale,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? theme.colorScheme.primary.withValues(alpha: 0.2)
                          : null,
                      border: selected
                          ? Border.all(
                              color: theme.colorScheme.primary,
                              width: 2,
                            )
                          : null,
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.15 + _moodBreathCtrl.value * 0.15,
                                ),
                                blurRadius: 10 + _moodBreathCtrl.value * 6,
                                spreadRadius: 1 + _moodBreathCtrl.value,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      _moodEmojis[i],
                      style: TextStyle(fontSize: selected ? 24 : 18),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessages(AppDesignTokens tokens, ThemeData theme) {
    if (_messages.isEmpty) {
      return Center(
        child: AnimatedBuilder(
          animation: _avatarGlowCtrl,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(
                          alpha: 0.15 + _avatarGlowCtrl.value * 0.1,
                        ),
                        theme.colorScheme.secondary.withValues(
                          alpha: 0.1 + _avatarGlowCtrl.value * 0.08,
                        ),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.1 + _avatarGlowCtrl.value * 0.1,
                        ),
                        blurRadius: 20 + _avatarGlowCtrl.value * 10,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('💜', style: TextStyle(fontSize: 40)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'I\'m here to listen',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Share what\'s on your mind',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length + (_loading ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _messages.length) {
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
                    'Thinking...',
                    style: GoogleFonts.outfit(
                      color: tokens.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final msg = _messages[i];
        final isUser = msg['role'] == 'user';
        return _buildChatBubble(msg['content']!, isUser, tokens, theme, i);
      },
    );
  }

  Widget _buildChatBubble(
    String text,
    bool isUser,
    AppDesignTokens tokens,
    ThemeData theme,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(isUser ? 30 * (1 - value) : -30 * (1 - value), 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8,
          ),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: isUser
                ? LinearGradient(
                    colors: [
                      theme.colorScheme.primary.withValues(alpha: 0.2),
                      theme.colorScheme.secondary.withValues(alpha: 0.15),
                    ],
                  )
                : null,
            color: isUser ? null : tokens.panelElevated,
            border: Border.all(
              color: isUser
                  ? theme.colorScheme.primary.withValues(alpha: 0.3)
                  : tokens.outline,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (isUser
                            ? theme.colorScheme.primary
                            : theme.colorScheme.secondary)
                        .withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            text,
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickPrompts(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: _quickPrompts
            .map(
              (p) => GestureDetector(
                onTap: () => _send(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    p,
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildInput(AppDesignTokens tokens, ThemeData theme) {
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
                hintText: 'Share your thoughts...',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onSubmitted: _send,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _send(_inputCtrl.text),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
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
