import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class CodeGeneratorPage extends StatefulWidget {
  const CodeGeneratorPage({super.key});
  @override
  State<CodeGeneratorPage> createState() => _CodeGeneratorPageState();
}

class _CodeGeneratorPageState extends State<CodeGeneratorPage> {
  final _promptCtrl = TextEditingController();
  String _selectedLang = 'Dart';
  String _generatedCode = '';
  bool _loading = false;
  bool _copied = false;

  static const _languages = ['Dart', 'Python', 'JavaScript', 'TypeScript', 'Rust', 'Go', 'Java', 'C++', 'Swift', 'Kotlin'];

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_promptCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _generatedCode = '';
    });
    HapticFeedback.mediumImpact();

    try {
      final resp = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${dotenv.env['GROQ_API_KEY'] ?? ''}',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content': 'You are an expert programmer. Generate clean, production-ready code in $_selectedLang. Return ONLY the code in a markdown code block. No explanations outside the code block.'
            },
            {'role': 'user', 'content': _promptCtrl.text.trim()}
          ],
          'temperature': 0.3,
          'max_tokens': 2000,
        }),
      ).timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final content = data['choices']?[0]?['message']?['content'] ?? '// No code generated';
        setState(() => _generatedCode = content);
      } else {
        setState(() => _generatedCode = '// Error: Failed to generate code\n// Status: ${resp.statusCode}');
      }
    } catch (e) {
      setState(() => _generatedCode = '// Error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: _generatedCode));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () => mounted ? setState(() => _copied = false) : null);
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
                      if (_generatedCode.isNotEmpty) _buildCodeOutput(tokens, theme),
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
            icon: Icon(Icons.arrow_back_ios_new, color: tokens.onSurface, size: 20),
          ),
          const SizedBox(width: 8),
          Icon(Icons.code, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Code Generator',
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 20, fontWeight: FontWeight.w800),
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
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: selected ? LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.primary.withValues(alpha: 0.8)]) : null,
                color: selected ? null : tokens.panelElevated,
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : tokens.outline,
                ),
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
          hintText: 'Describe what code you want...\n\nExample: "Create a Flutter widget for an animated counter with gradient background"',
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
                  Icon(Icons.terminal, color: theme.colorScheme.primary, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Generated $_selectedLang',
                    style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _copyCode,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _copied ? const Color(0xFF4CAF50).withValues(alpha: 0.2) : tokens.panelElevated,
                    border: Border.all(color: _copied ? const Color(0xFF4CAF50) : tokens.outline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_copied ? Icons.check : Icons.copy, size: 14, color: _copied ? const Color(0xFF4CAF50) : tokens.textSoft),
                      const SizedBox(width: 4),
                      Text(_copied ? 'Copied' : 'Copy', style: GoogleFonts.outfit(color: _copied ? const Color(0xFF4CAF50) : tokens.textSoft, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.black.withValues(alpha: 0.4),
            ),
            child: SelectableText(
              _generatedCode,
              style: GoogleFonts.firaCode(color: const Color(0xFF4CAF50), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
