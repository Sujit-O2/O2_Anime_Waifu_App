import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class VoiceActingScriptPage extends StatefulWidget {
  const VoiceActingScriptPage({super.key});
  @override
  State<VoiceActingScriptPage> createState() => _VoiceActingScriptPageState();
}

class _VoiceActingScriptPageState extends State<VoiceActingScriptPage> {
  final _scenarioCtrl = TextEditingController();
  String _generatedScript = '';
  bool _loading = false;
  String _selectedGenre = 'Romance';

  static const _genres = [
    'Romance',
    'Action',
    'Comedy',
    'Drama',
    'Horror',
    'Sci-Fi',
    'Fantasy',
  ];

  @override
  void dispose() {
    _scenarioCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateScript() async {
    if (_scenarioCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _generatedScript = '';
    });

    try {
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
                      'You are a professional voice acting script writer for anime. Generate detailed scripts with character names, emotional cues, and line deliveries. Include stage directions in brackets. Format neatly with clear character labels.',
                },
                {
                  'role': 'user',
                  'content':
                      'Create a $_selectedGenre voice acting script based on: ${_scenarioCtrl.text.trim()}',
                },
              ]),
              'temperature': 0.7,
              'max_tokens': 1500,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (!mounted) return;
        setState(
          () => _generatedScript =
              data['choices']?[0]?['message']?['content'] ??
              'No script generated.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _generatedScript = 'Error: $e');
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGenreSelector(tokens, theme),
                      const SizedBox(height: 12),
                      _buildInput(tokens, theme),
                      const SizedBox(height: 12),
                      PremiumButton(
                        text: _loading ? 'Writing...' : 'Generate Script',
                        icon: _loading ? null : Icons.movie_creation,
                        isLoading: _loading,
                        onPressed: _loading ? null : _generateScript,
                        width: double.infinity,
                      ),
                      const SizedBox(height: 16),
                      if (_generatedScript.isNotEmpty)
                        _buildOutput(tokens, theme),
                    ],
                  ),
                ),
              ),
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.mic, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            'Voice Acting Script',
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

  Widget _buildGenreSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _genres.length,
        itemBuilder: (_, i) {
          final selected = _selectedGenre == _genres[i];
          return GestureDetector(
            onTap: () => setState(() => _selectedGenre = _genres[i]),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : tokens.panelElevated,
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : tokens.outline,
                ),
              ),
              child: Text(
                _genres[i],
                style: GoogleFonts.outfit(
                  color: selected ? theme.colorScheme.primary : tokens.textSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInput(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: TextField(
        controller: _scenarioCtrl,
        maxLines: 4,
        style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText:
              'Describe your scene or scenario...\n\nExample: "Two rivals meet at a café after years apart"',
          hintStyle: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    );
  }

  Widget _buildOutput(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    ),
                    child: Icon(
                      Icons.movie_creation,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Generated Script',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: _generatedScript));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Script copied!',
                        style: GoogleFonts.outfit(),
                      ),
                      backgroundColor: const Color(0xFF4CAF50),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: tokens.panelElevated,
                  ),
                  child: Icon(Icons.copy, color: tokens.textMuted, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            _generatedScript,
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
