import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class MemeGeneratorPage extends StatefulWidget {
  const MemeGeneratorPage({super.key});
  @override
  State<MemeGeneratorPage> createState() => _MemeGeneratorPageState();
}

class _MemeGeneratorPageState extends State<MemeGeneratorPage> {
  final _topCtrl = TextEditingController();
  final _bottomCtrl = TextEditingController();
  int _selectedTemplate = 0;

  static const _templates = [
    {'name': 'Surprised', 'emoji': '😮', 'color': 0xFFFF0057, 'bg': 0xFF1A0025},
    {'name': 'Happy', 'emoji': '😄', 'color': 0xFF4CAF50, 'bg': 0xFF0D1B0D},
    {'name': 'Sad', 'emoji': '😢', 'color': 0xFF2196F3, 'bg': 0xFF0D0D1B},
    {'name': 'Angry', 'emoji': '😤', 'color': 0xFFF44336, 'bg': 0xFF1B0D0D},
    {'name': 'Cool', 'emoji': '😎', 'color': 0xFFFFEB3B, 'bg': 0xFF1B1B0D},
    {'name': 'Confused', 'emoji': '🤔', 'color': 0xFF9C27B0, 'bg': 0xFF1B0D1B},
    {'name': 'Love', 'emoji': '🥰', 'color': 0xFFFF0057, 'bg': 0xFF1B0D15},
    {'name': 'Mind Blown', 'emoji': '🤯', 'color': 0xFF00BCD4, 'bg': 0xFF0D1B1B},
  ];

  @override
  void dispose() {
    _topCtrl.dispose();
    _bottomCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final template = _templates[_selectedTemplate];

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
              _buildPreview(tokens, theme, template),
              const SizedBox(height: 12),
              _buildTemplateSelector(tokens, theme),
              const SizedBox(height: 12),
              _buildTextInput(tokens, template),
              const SizedBox(height: 12),
              _buildActionButtons(tokens, theme, template),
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
          Icon(Icons.mood, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text('Meme Generator', style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildPreview(AppDesignTokens tokens, ThemeData theme, Map<String, dynamic> template) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Color(template['bg'] as int),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_topCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _topCtrl.text.toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            Text(template['emoji'] as String, style: const TextStyle(fontSize: 72)),
            if (_bottomCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _bottomCtrl.text.toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _templates.length,
        itemBuilder: (_, i) {
          final t = _templates[i];
          final selected = _selectedTemplate == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedTemplate = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Color(t['bg'] as int),
                border: Border.all(
                  color: selected ? Color(t['color'] as int) : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t['emoji'] as String, style: const TextStyle(fontSize: 20)),
                  Text(t['name'] as String, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 8)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextInput(AppDesignTokens tokens, Map<String, dynamic> template) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          TextField(
            controller: _topCtrl,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Top text...',
              hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
              border: InputBorder.none,
              filled: true,
              fillColor: tokens.panelElevated,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _bottomCtrl,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Bottom text...',
              hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
              border: InputBorder.none,
              filled: true,
              fillColor: tokens.panelElevated,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(AppDesignTokens tokens, ThemeData theme, Map<String, dynamic> template) {
    final memeText = _topCtrl.text.isNotEmpty || _bottomCtrl.text.isNotEmpty
        ? '${_topCtrl.text}\n${_bottomCtrl.text}'
        : 'Tap a template and add text!';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: PremiumButton(
              text: 'Copy Text',
              icon: Icons.copy,
              isSecondary: true,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: memeText));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Meme text copied!', style: GoogleFonts.outfit()), backgroundColor: const Color(0xFF4CAF50)),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PremiumButton(
              text: 'Share',
              icon: Icons.share,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: memeText));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied! Paste anywhere to share.', style: GoogleFonts.outfit()), backgroundColor: const Color(0xFF2196F3)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
