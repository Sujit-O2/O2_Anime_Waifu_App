import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class AiPenPalPage extends StatefulWidget {
  const AiPenPalPage({super.key});
  @override
  State<AiPenPalPage> createState() => _AiPenPalPageState();
}

class _AiPenPalPageState extends State<AiPenPalPage>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _letters = [];
  final _nameCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  String _selectedCharacter = 'Zero Two';
  bool _composing = false;
  late AnimationController _envelopeCtrl;

  static const _characters = [
    {'name': 'Zero Two', 'emoji': '💜', 'color': 0xFFFF0057},
    {'name': 'Rem', 'emoji': '💙', 'color': 0xFF2196F3},
    {'name': 'Hinata', 'emoji': '🧡', 'color': 0xFFFF6D00},
    {'name': 'Makise', 'emoji': '❤️', 'color': 0xFFF44336},
  ];

  @override
  void initState() {
    super.initState();
    _envelopeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadLetters();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _messageCtrl.dispose();
    _envelopeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLetters() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('penpal_letters') ?? '[]';
    try {
      final decoded = await Isolate.run(() {
        final res = jsonDecode(raw);
        if (res is List) {
          return res
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return <Map<String, dynamic>>[];
      });
      _letters = decoded;
      _letters.sort((a, b) {
        final bTime = (b['time'] as num?)?.toInt() ?? 0;
        final aTime = (a['time'] as num?)?.toInt() ?? 0;
        return bTime.compareTo(aTime);
      });
    } catch (e, st) {
      AppLogger.error(
        'Error in lib/screens/social/ai_pen_pal_page.dart',
        '',
        e,
        st,
      );
      AppLogger.debug('Auto', '[PenPal] _loadLetters decode failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveLetters() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('penpal_letters', jsonEncode(_letters));
  }

  void _sendLetter() {
    if (_messageCtrl.text.trim().isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);

    final char = _characters.firstWhere(
      (c) => c['name'] == _selectedCharacter,
      orElse: () => _characters.first,
    );
    final letter = {
      'from': _nameCtrl.text.trim().isEmpty
          ? 'Anonymous'
          : _nameCtrl.text.trim(),
      'to': _selectedCharacter,
      'message': _messageCtrl.text.trim(),
      'emoji': char['emoji'],
      'color': char['color'],
      'time': DateTime.now().millisecondsSinceEpoch,
      'isAI': false,
    };

    setState(() {
      _letters.insert(0, letter);
      _composing = false;
    });
    _messageCtrl.clear();
    _saveLetters();

    Future.delayed(const Duration(seconds: 1), () async {
      if (!mounted) return;
      String replyText;
      // Try real AI service with fallback to hardcoded replies (#105).
      const fallbackReplies = [
        'Thank you for your letter! It means so much to me. 💜',
        'I read your letter with a smile! Let\'s keep writing to each other. ✉️',
        'Your words touch my heart. I\'ll treasure this always. 💕',
        'I was waiting for your letter! Here\'s my reply with love. 🌸',
        'Every letter from you makes my day brighter. Keep writing! ☀️',
      ];
      try {
        final rawKey = sl<AppConfig>().groqApiKey;
        final apiKey = rawKey.split(',').first.trim();
        if (apiKey.isEmpty) throw Exception('No API key');
        final userMsg = (letter['message'] as String?) ?? '';
        final profileStyle = await ProfileService.instance
            .getActiveConversationStyle();
        final systemPrompt = [
          'You are $_selectedCharacter, a warm anime pen pal. Reply affectionately in 1-3 sentences, staying in character.',
          ?profileStyle,
        ].join('\n\n');
        final resp = await secureHttpClient
            .post(
              Uri.parse(ApiConfig.groqChatUrl),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $apiKey',
              },
              body: jsonEncode({
                'model': 'openai/gpt-oss-120b',
                'messages': AiRequestContextLimiter.limitConversationText([
                  {'role': 'system', 'content': systemPrompt},
                  {'role': 'user', 'content': userMsg},
                ]),
                'temperature': 0.8,
                'max_tokens': 200,
              }),
            )
            .timeout(const Duration(seconds: 12));
        if (resp.statusCode == 200) {
          final data = await Isolate.run(() {
            final res = jsonDecode(resp.body);
            if (res is Map<String, dynamic>) return res;
            if (res is Map) return Map<String, dynamic>.from(res);
            return <String, dynamic>{};
          });
          final choices = data['choices'] as List<dynamic>?;
          final firstChoice = (choices != null && choices.isNotEmpty) ? choices[0] : null;
          final msgMap = firstChoice is Map ? firstChoice['message'] : null;
          final content = msgMap is Map ? (msgMap['content'] as String?)?.trim() : null;
          if (content != null && content.isNotEmpty) {
            replyText = content;
          } else {
            throw Exception('Empty AI response');
          }
        } else {
          throw Exception('AI status ${resp.statusCode}');
        }
      } catch (e, st) {
        AppLogger.error(
          'Error in lib/screens/social/ai_pen_pal_page.dart',
          '',
          e,
          st,
        );
        AppLogger.debug('Auto', '[PenPal] AI fallback: $e');
        replyText =
            fallbackReplies[DateTime.now().millisecond %
                fallbackReplies.length];
      }
      if (!mounted) return;
      final reply = {
        'from': _selectedCharacter,
        'to': _nameCtrl.text.trim().isEmpty
            ? 'Anonymous'
            : _nameCtrl.text.trim(),
        'message': replyText,
        'emoji': char['emoji'],
        'color': char['color'],
        'time': DateTime.now().millisecondsSinceEpoch,
        'isAI': true,
      };
      setState(() => _letters.insert(0, reply));
      await _saveLetters();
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
              _buildCharacterSelector(tokens, theme),
              Expanded(child: _buildLettersList(tokens)),
              if (_composing)
                _buildComposeArea(tokens, theme)
              else
                _buildComposeButton(tokens, theme),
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
            animation: _envelopeCtrl,
            builder: (_, _) {
              return Transform.scale(
                scale: 1.0 + _envelopeCtrl.value * 0.08,
                child: Icon(
                  Icons.mail_outline,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          Text(
            'AI Pen Pal',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            '${_letters.length} letters',
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _characters.length,
        itemBuilder: (_, i) {
          final c = _characters[i];
          final selected = _selectedCharacter == c['name'];
          return GestureDetector(
            onTap: () =>
                setState(() => _selectedCharacter = c['name'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: selected
                    ? Color(c['color'] as int).withValues(alpha: 0.2)
                    : tokens.panelElevated,
                border: Border.all(
                  color: selected ? Color(c['color'] as int) : tokens.outline,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Color(
                            c['color'] as int,
                          ).withValues(alpha: 0.2),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c['emoji'] as String,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    c['name'] as String,
                    style: GoogleFonts.outfit(
                      color: selected
                          ? Color(c['color'] as int)
                          : tokens.textSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLettersList(AppDesignTokens tokens) {
    if (_letters.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mail_outline, size: 64, color: tokens.textMuted),
            const SizedBox(height: 12),
            Text(
              'No letters yet',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Write your first letter to $_selectedCharacter!',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _letters.length,
      itemBuilder: (_, i) {
        final letter = _letters[i];
        final timeMs = (letter['time'] as num?)?.toInt() ?? 0;
        final time = DateTime.fromMillisecondsSinceEpoch(timeMs);
        final isAI = letter['isAI'] == true;
        final charColor = Color((letter['color'] as num?)?.toInt() ?? 0xFFFF0057);

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 400 + (i.clamp(0, 5) * 80)),
          curve: Curves.easeOutCubic,
          builder: (_, value, child) {
            return Transform.translate(
              offset: Offset(0, 15 * (1 - value)),
              child: Opacity(opacity: value, child: child),
            );
          },
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      letter['emoji'] ?? '',
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${letter['from']} → ${letter['to']}',
                            style: GoogleFonts.outfit(
                              color: tokens.onSurface,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${time.day}/${time.month}/${time.year} • ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: isAI
                            ? charColor.withValues(alpha: 0.15)
                            : const Color(0xFF4CAF50).withValues(alpha: 0.15),
                        boxShadow: [
                          BoxShadow(
                            color: (isAI ? charColor : const Color(0xFF4CAF50))
                                .withValues(alpha: 0.1),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Text(
                        isAI ? 'Reply' : 'You',
                        style: GoogleFonts.outfit(
                          color: isAI ? charColor : const Color(0xFF4CAF50),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isAI
                        ? charColor.withValues(alpha: 0.08)
                        : tokens.panelMuted,
                    border: Border.all(
                      color: isAI
                          ? charColor.withValues(alpha: 0.2)
                          : tokens.outline,
                    ),
                  ),
                  child: Text(
                    letter['message'] ?? '',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildComposeButton(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: PremiumButton(
        text: 'Write a Letter',
        icon: Icons.edit,
        onPressed: () => setState(() => _composing = true),
        width: double.infinity,
      ),
    );
  }

  Widget _buildComposeArea(AppDesignTokens tokens, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.panelElevated,
        border: Border(top: BorderSide(color: tokens.outline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'To: $_selectedCharacter',
                style: GoogleFonts.outfit(
                  color: tokens.textSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _composing = false),
                child: Icon(Icons.close, color: tokens.textMuted, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Your name (optional)',
              hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageCtrl,
                  maxLines: 3,
                  minLines: 1,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Write your letter...',
                    hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _sendLetter,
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
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
