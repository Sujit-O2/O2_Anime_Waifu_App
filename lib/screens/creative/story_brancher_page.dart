import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class StoryBrancherPage extends StatefulWidget {
  const StoryBrancherPage({super.key});
  @override
  State<StoryBrancherPage> createState() => _StoryBrancherPageState();
}

class _StoryBrancherPageState extends State<StoryBrancherPage>
    with SingleTickerProviderStateMixin {
  final _themeCtrl = TextEditingController();
  final List<Map<String, dynamic>> _storyNodes = [];
  bool _loading = false;
  String _genre = 'Fantasy';
  late AnimationController _typewriterCtrl;
  String _displayedText = '';
  int _typewriterNodeIndex = -1;

  static const _genres = [
    'Fantasy',
    'Sci-Fi',
    'Romance',
    'Horror',
    'Mystery',
    'Adventure',
  ];

  @override
  void initState() {
    super.initState();
    _typewriterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _typewriterCtrl.addListener(_onTypewriterTick);
  }

  @override
  void dispose() {
    _themeCtrl.dispose();
    _typewriterCtrl.dispose();
    super.dispose();
  }

  void _onTypewriterTick() {
    if (_typewriterNodeIndex < 0 || _typewriterNodeIndex >= _storyNodes.length)
      return;
    final fullText = _storyNodes[_typewriterNodeIndex]['text'] as String;
    final charCount = (fullText.length * _typewriterCtrl.value).floor();
    setState(() => _displayedText = fullText.substring(0, charCount));
  }

  void _startTypewriter(int nodeIndex) {
    _typewriterNodeIndex = nodeIndex;
    _displayedText = '';
    _typewriterCtrl.forward(from: 0);
  }

  Future<void> _startStory() async {
    if (_themeCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _storyNodes.clear();
    });

    try {
      final profileStyle = await ProfileService.instance
          .getActiveConversationStyle();
      final profileContext = profileStyle == null ? '' : '\n\n$profileStyle';
      final resp = await secureHttpClient
          .post(
            Uri.parse(ApiConfig.groqChatUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': AiRequestContextLimiter.limitConversationText([
                {
                  'role': 'system',
                  'content':
                      'You are an interactive fiction writer. Given a theme, write a short story paragraph (3-4 sentences) that ends with exactly 2 choices. Format:\nSTORY: [paragraph]\nA) [choice 1]\nB) [choice 2]$profileContext',
                },
                {
                  'role': 'user',
                  'content': 'Genre: $_genre. Theme: ${_themeCtrl.text.trim()}',
                },
              ]),
              'temperature': 0.8,
              'max_tokens': 400,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final content = data['choices']?[0]?['message']?['content'] ?? '';
        _parseStoryNode(content);
        if (_storyNodes.isNotEmpty) _startTypewriter(_storyNodes.length - 1);
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[StoryBrancher] _startStory failed: $e');
      _storyNodes.add({
        'text': 'A mysterious adventure begins...',
        'choices': ['Explore the forest', 'Enter the cave'],
        'parentIndex': -1,
      });
      _startTypewriter(_storyNodes.length - 1);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _parseStoryNode(String content) {
    final lines = content.split('\n');
    String storyText = '';
    List<String> choices = [];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.toUpperCase().startsWith('STORY:')) {
        storyText = trimmed.substring(6).trim();
      } else if (trimmed.startsWith('A)') || trimmed.startsWith('A)')) {
        choices.add(trimmed.substring(2).trim());
      } else if (trimmed.startsWith('B)') || trimmed.startsWith('b)')) {
        choices.add(trimmed.substring(2).trim());
      }
    }

    if (storyText.isEmpty && choices.isEmpty) {
      storyText = content;
      choices = ['Continue', 'End story'];
    }

    setState(
      () => _storyNodes.add({
        'text': storyText,
        'choices': choices,
        'parentIndex': _storyNodes.length - 1,
      }),
    );
  }

  Future<void> _makeChoice(String choice) async {
    setState(() {
      _loading = true;
    });

    try {
      final profileStyle = await ProfileService.instance
          .getActiveConversationStyle();
      final profileContext = profileStyle == null ? '' : '\n\n$profileStyle';
      final storySoFar = _storyNodes.map((n) => n['text'] as String).join('\n');
      final resp = await secureHttpClient
          .post(
            Uri.parse(ApiConfig.groqChatUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': AiRequestContextLimiter.limitConversationText([
                {
                  'role': 'system',
                  'content':
                      'Continue the interactive fiction. Write a short paragraph (3-4 sentences) ending with 2 choices. Format:\nSTORY: [paragraph]\nA) [choice 1]\nB) [choice 2]$profileContext',
                },
                {
                  'role': 'user',
                  'content': 'Story so far: $storySoFar\nLast choice: $choice',
                },
              ]),
              'temperature': 0.8,
              'max_tokens': 400,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _parseStoryNode(data['choices']?[0]?['message']?['content'] ?? '');
        if (_storyNodes.isNotEmpty) _startTypewriter(_storyNodes.length - 1);
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[StoryBrancher] _makeChoice failed: $e');
      if (!mounted) return;
      setState(
        () => _storyNodes.add({
          'text': 'The story continues in unexpected ways...',
          'choices': ['Press forward', 'Look back'],
          'parentIndex': _storyNodes.length - 1,
        }),
      );
      _startTypewriter(_storyNodes.length - 1);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
            children: [
              _buildHeader(tokens, theme),
              if (_storyNodes.isEmpty)
                _buildStartView(tokens, theme)
              else
                Expanded(child: _buildStoryView(tokens, theme)),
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
          Icon(Icons.account_tree, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Story Brancher',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartView(AppDesignTokens tokens, ThemeData theme) {
    return Expanded(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('📖', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              'Choose Your Adventure',
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Every choice changes the story',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                itemBuilder: (_, i) {
                  final s = _genre == _genres[i];
                  return GestureDetector(
                    onTap: () => setState(() => _genre = _genres[i]),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: s
                            ? theme.colorScheme.primary.withValues(alpha: 0.2)
                            : tokens.panelElevated,
                        border: Border.all(
                          color: s ? theme.colorScheme.primary : tokens.outline,
                        ),
                      ),
                      child: Text(
                        _genres[i],
                        style: GoogleFonts.outfit(
                          color: s
                              ? theme.colorScheme.primary
                              : tokens.textSoft,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(4),
              child: TextField(
                controller: _themeCtrl,
                maxLines: 3,
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Describe your story theme...\n\nExample: "A knight discovers a hidden kingdom beneath the ocean"',
                  hintStyle: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PremiumButton(
              text: _loading ? 'Writing...' : 'Start Story',
              icon: _loading ? null : Icons.play_arrow,
              isLoading: _loading,
              onPressed: _loading ? null : _startStory,
              width: double.infinity,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryView(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      children: [
        if (_storyNodes.length > 1)
          SizedBox(height: 60, child: _buildBranchTree(tokens, theme)),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _storyNodes.length,
            itemBuilder: (_, i) {
              final node = _storyNodes[i];
              final isLast = i == _storyNodes.length - 1;
              final isTyping =
                  isLast &&
                  _typewriterCtrl.isAnimating &&
                  i == _typewriterNodeIndex;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.book,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Chapter ${i + 1}',
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          isTyping ? _displayedText : (node['text'] as String),
                          style: GoogleFonts.outfit(
                            color: tokens.onSurface,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                        if (isTyping)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: AnimatedBuilder(
                              animation: _typewriterCtrl,
                              builder: (_, _) => Opacity(
                                opacity:
                                    (_typewriterCtrl.value * 10 % 2).floor() ==
                                        0
                                    ? 1.0
                                    : 0.0,
                                child: Container(
                                  width: 8,
                                  height: 14,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isLast &&
                      !_loading &&
                      !_typewriterCtrl.isAnimating &&
                      (node['choices'] as List).isNotEmpty)
                    ...List.generate((node['choices'] as List).length, (ci) {
                      final choice = (node['choices'] as List)[ci] as String;
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 400 + ci * 150),
                        curve: Curves.easeOutCubic,
                        builder: (_, opacity, child) => Opacity(
                          opacity: opacity,
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1 - opacity)),
                            child: child,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PremiumButton(
                            text: choice,
                            icon: ci == 0
                                ? Icons.arrow_forward
                                : Icons.alt_route,
                            isSecondary: ci > 0,
                            onPressed: () => _makeChoice(choice),
                            width: double.infinity,
                          ),
                        ),
                      );
                    }),
                  if (isLast && _loading)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: tokens.panelElevated,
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
                              'Writing next chapter...',
                              style: GoogleFonts.outfit(
                                color: tokens.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBranchTree(AppDesignTokens tokens, ThemeData theme) {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _storyNodes.length,
      itemBuilder: (_, i) {
        final isCurrent = i == _storyNodes.length - 1;
        return Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCurrent
                    ? theme.colorScheme.primary
                    : tokens.panelElevated,
                border: Border.all(
                  color: isCurrent ? theme.colorScheme.primary : tokens.outline,
                ),
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.3,
                          ),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: GoogleFonts.outfit(
                    color: isCurrent ? Colors.white : tokens.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (i < _storyNodes.length - 1)
              Container(width: 20, height: 2, color: tokens.outline),
          ],
        );
      },
    );
  }
}
