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

class _MemeGeneratorPageState extends State<MemeGeneratorPage>
    with SingleTickerProviderStateMixin {
  final _topCtrl = TextEditingController();
  final _bottomCtrl = TextEditingController();
  int _selectedTemplate = 0;
  late AnimationController _shareAnimCtrl;
  bool _shareAnimating = false;

  static const _templates = [
    {'name': 'Surprised', 'emoji': '😮', 'color': 0xFFFF0057, 'bg': 0xFF1A0025},
    {'name': 'Happy', 'emoji': '😄', 'color': 0xFF4CAF50, 'bg': 0xFF0D1B0D},
    {'name': 'Sad', 'emoji': '😢', 'color': 0xFF2196F3, 'bg': 0xFF0D0D1B},
    {'name': 'Angry', 'emoji': '😤', 'color': 0xFFF44336, 'bg': 0xFF1B0D0D},
    {'name': 'Cool', 'emoji': '😎', 'color': 0xFFFFEB3B, 'bg': 0xFF1B1B0D},
    {'name': 'Confused', 'emoji': '🤔', 'color': 0xFF9C27B0, 'bg': 0xFF1B0D1B},
    {'name': 'Love', 'emoji': '🥰', 'color': 0xFFFF0057, 'bg': 0xFF1B0D15},
    {
      'name': 'Mind Blown',
      'emoji': '🤯',
      'color': 0xFF00BCD4,
      'bg': 0xFF0D1B1B,
    },
  ];

  @override
  void initState() {
    super.initState();
    _shareAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _topCtrl.dispose();
    _bottomCtrl.dispose();
    _shareAnimCtrl.dispose();
    super.dispose();
  }

  void _triggerShareAnimation() {
    setState(() => _shareAnimating = true);
    _shareAnimCtrl.forward(from: 0).then((_) {
      if (mounted) setState(() => _shareAnimating = false);
    });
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
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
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
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.mood, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Meme Generator',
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

  Widget _buildPreview(
    AppDesignTokens tokens,
    ThemeData theme,
    Map<String, dynamic> template,
  ) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Color(template['bg'] as int),
          boxShadow: [
            BoxShadow(
              color: Color(template['color'] as int).withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_topCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _topCtrl.text.toUpperCase(),
                    key: ValueKey('top_${_topCtrl.text}'),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 4),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1.0),
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Text(
                template['emoji'] as String,
                style: const TextStyle(fontSize: 72),
              ),
            ),
            if (_bottomCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _bottomCtrl.text.toUpperCase(),
                    key: ValueKey('bot_${_bottomCtrl.text}'),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 4),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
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
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.0, end: selected ? 1.15 : 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Color(t['bg'] as int),
                  border: Border.all(
                    color: selected
                        ? Color(t['color'] as int)
                        : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Color(
                              t['color'] as int,
                            ).withValues(alpha: 0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      t['emoji'] as String,
                      style: const TextStyle(fontSize: 20),
                    ),
                    Text(
                      t['name'] as String,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextInput(
    AppDesignTokens tokens,
    Map<String, dynamic> template,
  ) {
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

  Widget _buildActionButtons(
    AppDesignTokens tokens,
    ThemeData theme,
    Map<String, dynamic> template,
  ) {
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
                  SnackBar(
                    content: Text(
                      'Meme text copied!',
                      style: GoogleFonts.outfit(),
                    ),
                    backgroundColor: const Color(0xFF4CAF50),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                PremiumButton(
                  text: 'Share',
                  icon: Icons.share,
                  onPressed: () {
                    _triggerShareAnimation();
                    Clipboard.setData(ClipboardData(text: memeText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Copied! Paste anywhere to share.',
                          style: GoogleFonts.outfit(),
                        ),
                        backgroundColor: const Color(0xFF2196F3),
                      ),
                    );
                  },
                ),
                if (_shareAnimating)
                  AnimatedBuilder(
                    animation: _shareAnimCtrl,
                    builder: (_, _) {
                      return CustomPaint(
                        size: const Size(200, 50),
                        painter: _ShareRipplePainter(
                          progress: _shareAnimCtrl.value,
                          color: theme.colorScheme.primary,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareRipplePainter extends CustomPainter {
  final double progress;
  final Color color;

  _ShareRipplePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width * 0.4;

    for (int i = 0; i < 3; i++) {
      final delay = i * 0.15;
      final t = (progress - delay).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final radius = maxRadius * Curves.easeOut.transform(t);
      final opacity = (1.0 - t) * 0.4;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShareRipplePainter old) =>
      old.progress != progress;
}
