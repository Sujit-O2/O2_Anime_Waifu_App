import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:async';
import 'dart:math';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class CodeGeneratorPage extends StatefulWidget {
  // TODO: Ensure TextEditingController is disposed

  const CodeGeneratorPage({super.key});
  @override
  State<CodeGeneratorPage> createState() => _CodeGeneratorPageState();
}

class _CodeGeneratorPageState extends State<CodeGeneratorPage>
    with TickerProviderStateMixin {
  // TODO: Ensure TextEditingController is disposed

  final _promptCtrl = TextEditingController();
  String _selectedLang = 'Dart';
  String _generatedCode = '';
  bool _loading = false;
  bool _copied = false;

  late AnimationController _typewriterCtrl;
  late AnimationController _emptyStateCtrl;
  String _displayedCode = '';
  int _typewriterIndex = 0;

  static const _languages = [
    'Dart',
    'Python',
    'JavaScript',
    'TypeScript',
    'Rust',
    'Go',
    'Java',
    'C++',
    'Swift',
    'Kotlin',
  ];

  @override
  void initState() {
    super.initState();
    _typewriterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1),
    );
    _emptyStateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _typewriterCtrl.dispose();
    _emptyStateCtrl.dispose();
    super.dispose();
  }

  void _startTypewriter(String code) {
    _typewriterIndex = 0;
    _displayedCode = '';
    _typewriterCtrl.stop();

    final timer = Timer.periodic(const Duration(milliseconds: 12), (t) {
      if (!mounted || _typewriterIndex >= code.length) {
        t.cancel();
        if (mounted) setState(() => _displayedCode = code);
        return;
      }
      final chunkSize = code.length > 200 ? 3 : 1;
      final end = (_typewriterIndex + chunkSize).clamp(0, code.length);
      setState(() => _displayedCode = code.substring(0, end));
      _typewriterIndex = end;
    });

    _typewriterCtrl.addListener(() {
      if (_typewriterCtrl.status == AnimationStatus.dismissed) timer.cancel();
    });
    _typewriterCtrl.forward(from: 0);
  }

  List<TextSpan> _highlightSyntax(String code, BuildContext context) {
    final keywords = {
      'import',
      'class',
      'final',
      'void',
      'return',
      'if',
      'else',
      'for',
      'while',
      'async',
      'await',
      'switch',
      'case',
      'break',
      'const',
      'var',
      'int',
      'double',
      'String',
      'bool',
      'List',
      'Map',
      'Set',
      'Future',
      'Stream',
      'Widget',
      'State',
      'override',
      'static',
      'this',
      'super',
      'new',
      'try',
      'catch',
      'throw',
      'true',
      'false',
      'null',
    };
    final typeKeywords = {
      'int',
      'double',
      'String',
      'bool',
      'List',
      'Map',
      'Set',
      'Future',
      'Stream',
      'Widget',
      'State',
      'dynamic',
      'Object',
      'var',
      'final',
      'const',
    };

    final spans = <TextSpan>[];
    final buffer = StringBuffer();
    final chars = code.split('');

    for (int i = 0; i < chars.length; i++) {
      buffer.write(chars[i]);
    }

    final regex = RegExp(
      r'''(\b\w+\b|"[^"]*"|'[^']*'|//.*|/\*[\s\S]*?\*/|\d+\.?\d*|[{}\[\]();,.:])''',
    );
    final matches = regex.allMatches(code);

    int lastEnd = 0;
    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: code.substring(lastEnd, match.start)));
      }
      final word = match.group(0)!;

      Color color = const Color(0xFF4CAF50);
      if (word.startsWith('//') || word.startsWith('/*')) {
        color = const Color(0xFF6A9955);
      } else if (word.startsWith('"') || word.startsWith("'")) {
        color = const Color(0xFFCE9178);
      } else if (keywords.contains(word)) {
        if (typeKeywords.contains(word)) {
          color = const Color(0xFF4EC9B0);
        } else if (word == 'return' || word == 'await' || word == 'async') {
          color = const Color(0xFFC586C0);
        } else {
          color = const Color(0xFF569CD6);
        }
      } else if (RegExp(r'^\d+\.?\d*$').hasMatch(word)) {
        color = const Color(0xFFB5CEA8);
      } else if (word == '{' ||
          word == '}' ||
          word == '(' ||
          word == ')' ||
          word == '[' ||
          word == ']') {
        color = const Color(0xFFFFD700);
      } else if (word == 'true' || word == 'false' || word == 'null') {
        color = const Color(0xFF569CD6);
      }

      spans.add(
        TextSpan(
          text: word,
          style: TextStyle(color: color),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < code.length) {
      spans.add(TextSpan(text: code.substring(lastEnd)));
    }

    return spans.isEmpty ? [TextSpan(text: code)] : spans;
  }

  Future<void> _generate() async {
    if (_promptCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _generatedCode = '';
      _displayedCode = '';
    });
    HapticGate.run(HapticFeedback.mediumImpact);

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
                      'You are an expert programmer. Generate clean, production-ready code in $_selectedLang. Return ONLY the code in a markdown code block. No explanations outside the code block.',
                },
                {'role': 'user', 'content': _promptCtrl.text.trim()},
              ]),
              'temperature': 0.3,
              'max_tokens': 2000,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final content =
            data['choices']?[0]?['message']?['content'] ??
            '// No code generated';
        if (mounted) {
          setState(() => _generatedCode = content);
          _startTypewriter(content);
        }
      } else {
        if (mounted) {
          setState(
            () => _generatedCode =
                '// Error: Failed to generate code\n// Status: ${resp.statusCode}',
          );
          _startTypewriter(_generatedCode);
        }
      }
    } catch (e, st) {
      AppLogger.error('Error', 'Exception caught', e, st);
      if (mounted) {
        setState(() => _generatedCode = '// Error: $e');
        _startTypewriter(_generatedCode);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: _generatedCode));
    setState(() => _copied = true);
    Future.delayed(
      const Duration(seconds: 2),
      () => mounted ? setState(() => _copied = false) : null,
    );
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
                      _buildLangSelector(tokens, theme),
                      const SizedBox(height: 12),
                      _buildPromptInput(tokens, theme),
                      const SizedBox(height: 12),
                      _buildGenerateButton(tokens, theme),
                      const SizedBox(height: 16),
                      if (_generatedCode.isNotEmpty)
                        _buildCodeOutput(tokens, theme),
                      if (_generatedCode.isEmpty && !_loading)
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
          Icon(Icons.code, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Code Generator',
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

  Widget _buildLangSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _languages.length,
        itemBuilder: (_, i) {
          final lang = _languages[i];
          final selected = _selectedLang == lang;
          return GestureDetector(
            onTap: () => setState(() => _selectedLang = lang),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: selected
                    ? LinearGradient(
                        colors: [
                          theme.colorScheme.primary,
                          theme.colorScheme.primary.withValues(alpha: 0.8),
                        ],
                      )
                    : null,
                color: selected ? null : tokens.panelElevated,
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : tokens.outline,
                  width: selected ? 1.5 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.4,
                          ),
                          blurRadius: 12,
                          spreadRadius: -2,
                        ),
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                          blurRadius: 20,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                lang,
                style: GoogleFonts.outfit(
                  color: selected ? Colors.white : tokens.textSoft,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPromptInput(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: TextField(
        controller: _promptCtrl,
        maxLines: 4,
        style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText:
              'Describe what code you want...\n\nExample: "Create a Flutter widget for an animated counter with gradient background"',
          hintStyle: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    );
  }

  Widget _buildGenerateButton(AppDesignTokens tokens, ThemeData theme) {
    return PremiumButton(
      text: _loading ? 'Generating...' : 'Generate Code',
      icon: _loading ? null : Icons.auto_awesome,
      isLoading: _loading,
      onPressed: _loading ? null : _generate,
      width: double.infinity,
    );
  }

  Widget _buildEmptyState(AppDesignTokens tokens, ThemeData theme) {
    return AnimatedBuilder(
      animation: _emptyStateCtrl,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(32),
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
                          sin((_emptyStateCtrl.value * 2 * pi) + (i * pi / 3)) *
                              40,
                          cos((_emptyStateCtrl.value * 2 * pi) + (i * pi / 3)) *
                              30,
                        ),
                        child: Opacity(
                          opacity:
                              0.15 +
                              0.1 * sin((_emptyStateCtrl.value * 2 * pi) + i),
                          child: Text(
                            ['{', '}', '<', '>', '/', ';'][i],
                            style: GoogleFonts.firaCode(
                              fontSize: 28 + (i * 3).toDouble(),
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                      ),
                    Icon(
                      Icons.code,
                      size: 48,
                      color: tokens.textMuted.withValues(alpha: 0.5),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Ready to generate code',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Describe what you need and watch the magic happen',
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

  Widget _buildCodeOutput(AppDesignTokens tokens, ThemeData theme) {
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
                  Icon(
                    Icons.terminal,
                    color: theme.colorScheme.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Generated $_selectedLang',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _copyCode,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _copied
                        ? const Color(0xFF4CAF50).withValues(alpha: 0.2)
                        : tokens.panelElevated,
                    border: Border.all(
                      color: _copied ? const Color(0xFF4CAF50) : tokens.outline,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _copied ? Icons.check : Icons.copy,
                        size: 14,
                        color: _copied
                            ? const Color(0xFF4CAF50)
                            : tokens.textSoft,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _copied ? 'Copied' : 'Copy',
                        style: GoogleFonts.outfit(
                          color: _copied
                              ? const Color(0xFF4CAF50)
                              : tokens.textSoft,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 400),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.black.withValues(alpha: 0.4),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
              ),
            ),
            child: SingleChildScrollView(
              child: _displayedCode.isNotEmpty
                  ? RichText(
                      text: TextSpan(
                        children: _highlightSyntax(_displayedCode, context),
                        style: GoogleFonts.firaCode(fontSize: 12),
                      ),
                    )
                  : SelectableText(
                      _generatedCode,
                      style: GoogleFonts.firaCode(
                        color: const Color(0xFF4CAF50),
                        fontSize: 12,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
