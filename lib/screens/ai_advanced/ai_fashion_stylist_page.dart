import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class AiFashionStylistPage extends StatefulWidget {
  const AiFashionStylistPage({super.key});
  @override
  State<AiFashionStylistPage> createState() => _AiFashionStylistPageState();
}

class _AiFashionStylistPageState extends State<AiFashionStylistPage>
    with TickerProviderStateMixin {
  final _descCtrl = TextEditingController();
  String _selectedOccasion = 'Casual';
  String _selectedSeason = 'Spring';
  String _result = '';
  bool _loading = false;

  late AnimationController _emptyStateCtrl;
  late AnimationController _resultRevealCtrl;

  static const _occasions = [
    'Casual',
    'Formal',
    'Party',
    'Date',
    'Work',
    'Beach',
    'Gym',
    'Wedding',
  ];
  static const _seasons = ['Spring', 'Summer', 'Fall', 'Winter'];

  @override
  void initState() {
    super.initState();
    _emptyStateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _resultRevealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _emptyStateCtrl.dispose();
    _resultRevealCtrl.dispose();
    super.dispose();
  }

  Future<void> _getStyleAdvice() async {
    if (_descCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _result = '';
    });
    _resultRevealCtrl.reset();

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
                      'You are a trendy fashion stylist. Give outfit suggestions with specific pieces, colors, accessories, and style tips. Be creative and specific. Use emojis.',
                },
                {
                  'role': 'user',
                  'content':
                      'Suggest a $_selectedOccasion outfit for $_selectedSeason. Description: ${_descCtrl.text.trim()}',
                },
              ]),
              'temperature': 0.8,
              'max_tokens': 1000,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (mounted)
          setState(
            () => _result =
                data['choices']?[0]?['message']?['content'] ?? 'No suggestion.',
          );
        if (mounted) _resultRevealCtrl.forward();
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[FashionStylist] _getStyleAdvice failed: $e');
      if (mounted)
        setState(
          () => _result = 'Let me think about the perfect look for you... 💜',
        );
      if (mounted) _resultRevealCtrl.forward();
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
                      _buildInput(tokens),
                      const SizedBox(height: 12),
                      _buildSelectors(tokens, theme),
                      const SizedBox(height: 12),
                      PremiumButton(
                        text: _loading ? 'Styling...' : 'Get Style Advice',
                        icon: _loading ? null : Icons.checkroom,
                        isLoading: _loading,
                        onPressed: _loading ? null : _getStyleAdvice,
                        width: double.infinity,
                      ),
                      const SizedBox(height: 16),
                      if (_result.isNotEmpty) _buildResult(tokens, theme),
                      if (_result.isEmpty && !_loading)
                        _buildEmptyState(tokens, theme),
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
          Icon(Icons.checkroom, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'AI Fashion Stylist',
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

  Widget _buildInput(AppDesignTokens tokens) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: TextField(
        controller: _descCtrl,
        maxLines: 3,
        style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText:
              'Describe your style, body type, or preferences...\n\nExample: "Tall, slim build. Love dark colors and comfortable fits."',
          hintStyle: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    );
  }

  Widget _buildSelectors(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Occasion',
          style: GoogleFonts.outfit(
            color: tokens.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 36,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _occasions.length,
            itemBuilder: (_, i) {
              final s = _selectedOccasion == _occasions[i];
              return GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() => _selectedOccasion = _occasions[i]);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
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
                    boxShadow: s
                        ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 10,
                              spreadRadius: -1,
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    _occasions[i],
                    style: GoogleFonts.outfit(
                      color: s ? theme.colorScheme.primary : tokens.textSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Season',
          style: GoogleFonts.outfit(
            color: tokens.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: _seasons.map((s) {
            final selected = _selectedSeason == s;
            final icons = {
              'Spring': '🌸',
              'Summer': '☀️',
              'Fall': '🍂',
              'Winter': '❄️',
            };
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() => _selectedSeason = s);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: selected
                        ? theme.colorScheme.primary.withValues(alpha: 0.2)
                        : tokens.panelElevated,
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.primary
                          : tokens.outline,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.2,
                              ),
                              blurRadius: 10,
                              spreadRadius: -1,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Text(
                        icons[s] ?? '',
                        style: const TextStyle(fontSize: 18),
                      ),
                      Text(
                        s,
                        style: GoogleFonts.outfit(
                          color: selected
                              ? theme.colorScheme.primary
                              : tokens.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildEmptyState(AppDesignTokens tokens, ThemeData theme) {
    return AnimatedBuilder(
      animation: _emptyStateCtrl,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    for (int i = 0; i < 6; i++)
                      Transform.translate(
                        offset: Offset(
                          sin(_emptyStateCtrl.value * 2 * pi + i * pi / 3) * 45,
                          cos(_emptyStateCtrl.value * 2 * pi + i * pi / 3) * 30,
                        ),
                        child: Opacity(
                          opacity:
                              0.12 +
                              0.06 * sin(_emptyStateCtrl.value * 2 * pi + i),
                          child: Text(
                            ['👗', '👠', '👜', '💍', '🧥', '👒'][i],
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                    Icon(
                      Icons.checkroom,
                      size: 48,
                      color: tokens.textMuted.withValues(alpha: 0.5),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Your personal stylist',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Describe yourself and get curated outfit suggestions',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResult(AppDesignTokens tokens, ThemeData theme) {
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _resultRevealCtrl,
        curve: Curves.easeOutCubic,
      ),
      child: FadeTransition(
        opacity: _resultRevealCtrl,
        child: GlassCard(
          glow: true,
          glowColor: Theme.of(context).colorScheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '👗 Style Advice',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _result));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Copied!', style: GoogleFonts.outfit()),
                          backgroundColor: const Color(0xFF4CAF50),
                        ),
                      );
                    },
                    child: Icon(Icons.copy, color: tokens.textMuted, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                _result,
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
