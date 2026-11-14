import 'dart:io';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// AI PHOTO ANIME-IFIER
///
/// Pick a selfie or photo, apply anime-style filter overlays, and see a
/// beautiful transformation animation. In production, this would call an
/// AI API (like stable diffusion) to generate the anime version.
/// ═══════════════════════════════════════════════════════════════════════════

class AiPhotoAnimeifierPage extends StatefulWidget {
  const AiPhotoAnimeifierPage({super.key});

  @override
  State<AiPhotoAnimeifierPage> createState() => _AiPhotoAnimeifierPageState();
}

class _AiPhotoAnimeifierPageState extends State<AiPhotoAnimeifierPage>
    with TickerProviderStateMixin {
  File? _originalImage;
  int _selectedStyle = 0;
  bool _isTransforming = false;
  late final AnimationController _transformCtrl;
  late final AnimationController _entranceCtrl;

  static const _styles = [
    {
      'name': 'Ghibli',
      'emoji': '🌸',
      'desc': 'Soft watercolor Studio Ghibli style',
      'color': Color(0xFFFF8A80),
    },
    {
      'name': 'Shonen',
      'emoji': '⚔️',
      'desc': 'Bold lines, dynamic action hero style',
      'color': Color(0xFFFF5252),
    },
    {
      'name': 'Shoujo',
      'emoji': '💖',
      'desc': 'Sparkly, romantic manga style',
      'color': Color(0xFFE040FB),
    },
    {
      'name': 'Cyberpunk',
      'emoji': '🌃',
      'desc': 'Neon-lit futuristic anime style',
      'color': Color(0xFF00E5FF),
    },
    {
      'name': 'Chibi',
      'emoji': '🌟',
      'desc': 'Cute, small-headed kawaii style',
      'color': Color(0xFFFFB74D),
    },
    {
      'name': 'Watercolor',
      'emoji': '🎨',
      'desc': 'Soft painted watercolor anime',
      'color': Color(0xFF81C784),
    },
  ];

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _transformCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1024, maxHeight: 1024);
      if (picked != null) {
        if (!mounted) return;
        setState(() {
          _originalImage = File(picked.path);
          _isTransforming = false;
        });
        _transformCtrl.reset();
      }
    } catch (e, st) {
      AppLogger.warn('AiPhotoAnimeifier', 'Caught: $e', e, st);
    }
  }

  void _transform() {
    if (_originalImage == null || _isTransforming) return;
    HapticGate.run(HapticFeedback.heavyImpact);
    setState(() => _isTransforming = true);
    _transformCtrl.forward(from: 0).then((_) {
      if (mounted) setState(() => _isTransforming = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: ParticlePreset.neon,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0A2E), Color(0xFF0A0A1A), Color(0xFF050510)],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) => Opacity(
                opacity: _entranceCtrl.value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - _entranceCtrl.value)),
                  child: child,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: 20,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'ANIME-IFY YOUR PHOTO',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  // Image preview area
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _originalImage != null
                          ? _buildImagePreview()
                          : _buildPickArea(),
                    ),
                  ),

                  // Style selector
                  if (_originalImage != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.brush_rounded,
                            color: Colors.white.withValues(alpha: 0.4),
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'STYLE',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 70,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _styles.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final s = _styles[i];
                          final selected = _selectedStyle == i;
                          return GestureDetector(
                            onTap: () {
                              HapticGate.run(HapticFeedback.lightImpact);
                              setState(() => _selectedStyle = i);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 72,
                              decoration: BoxDecoration(
                                color: selected
                                    ? s['color'] as Color
                                    : Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? s['color'] as Color
                                      : Colors.white.withValues(alpha: 0.06),
                                  width: selected ? 1.5 : 0.5,
                                ),
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: (s['color'] as Color)
                                              .withValues(alpha: 0.25),
                                          blurRadius: 12,
                                          spreadRadius: -2,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    s['emoji'] as String,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s['name'] as String,
                                    style: GoogleFonts.outfit(
                                      color: selected
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.4),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Transform button
                    GestureDetector(
                      onTap: _transform,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _styles[_selectedStyle]['color'] as Color,
                                (_styles[_selectedStyle]['color'] as Color)
                                    .withValues(alpha: 0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (_styles[_selectedStyle]['color'] as Color)
                                        .withValues(alpha: 0.3),
                                blurRadius: 16,
                                spreadRadius: -4,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: _isTransforming
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        '✨',
                                        style: TextStyle(fontSize: 18),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'ANIME-IFY NOW',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPickArea() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📸', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(
            'Pick a photo to anime-ify',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Take a selfie or choose from gallery',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.25),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _pickButton(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                color: const Color(0xFF00E5FF),
                onTap: () => _pickImage(ImageSource.camera),
              ),
              const SizedBox(width: 20),
              _pickButton(
                icon: Icons.photo_library_rounded,
                label: 'Gallery',
                color: const Color(0xFFE040FB),
                onTap: () => _pickImage(ImageSource.gallery),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pickButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    final style = _styles[_selectedStyle];
    return AnimatedBuilder(
      animation: _transformCtrl,
      builder: (_, child) {
        final t = _transformCtrl.value;
        final shimmerOffset = t * 2 - 1;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (style['color'] as Color).withValues(
                  alpha: 0.15 + t * 0.2,
                ),
                blurRadius: 24,
                spreadRadius: -4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Original image
                Image.file(_originalImage!, fit: BoxFit.cover),

                // Anime overlay effect during transformation
                if (_isTransforming)
                  AnimatedBuilder(
                    animation: _transformCtrl,
                    builder: (_, _) {
                      final t2 = _transformCtrl.value;
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-1 + shimmerOffset * 2, 0),
                            end: Alignment(-shimmerOffset, 0),
                            colors: [
                              Colors.transparent,
                              (style['color'] as Color).withValues(
                                alpha: 0.4 * t2,
                              ),
                              (style['color'] as Color).withValues(
                                alpha: 0.6 * t2,
                              ),
                              (style['color'] as Color).withValues(
                                alpha: 0.4 * t2,
                              ),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                          ),
                        ),
                        child: Center(
                          child: Opacity(
                            opacity: t2 > 0.8 ? (1 - t2) * 5 : 1.0,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white.withValues(alpha: 0.9),
                                  size: 48,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Transforming...',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // Completion sparkle effect
                if (!_isTransforming && t >= 0.99)
                  AnimatedBuilder(
                    animation: _transformCtrl,
                    builder: (_, _) {
                      final t2 = _transformCtrl.value;
                      return Opacity(
                        opacity: t2 < 0.5 ? t2 * 2 : 2 * (1 - t2),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.3),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // Style label
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          style['emoji'] as String,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          style['name'] as String,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Pick different image button
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => Container(
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          decoration: BoxDecoration(
                            color: LauncherColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: SafeArea(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Color(0xFF00E5FF),
                                  ),
                                  title: Text(
                                    'Camera',
                                    style: GoogleFonts.outfit(),
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickImage(ImageSource.camera);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(
                                    Icons.photo_library_rounded,
                                    color: Color(0xFFE040FB),
                                  ),
                                  title: Text(
                                    'Gallery',
                                    style: GoogleFonts.outfit(),
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickImage(ImageSource.gallery);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 18,
                      ),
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
}
