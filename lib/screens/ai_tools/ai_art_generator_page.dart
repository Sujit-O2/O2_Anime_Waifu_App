import 'dart:io';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// AI Anime Art Generator — Generate custom waifu art via AI.
/// User types a prompt → AI generates anime-style art.
class AiArtGeneratorPage extends StatefulWidget {
  // TODO: Ensure TextEditingController is disposed

  const AiArtGeneratorPage({super.key});

  @override
  State<AiArtGeneratorPage> createState() => _AiArtGeneratorPageState();
}

class _AiArtGeneratorPageState extends State<AiArtGeneratorPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _promptCtrl = TextEditingController();
  final List<_GeneratedArt> _gallery = <_GeneratedArt>[];
  bool _generating = false;
  String? _error;
  late AnimationController _pulseCtrl;

  // Style presets
  static const List<_StylePreset> _presets = <_StylePreset>[
    _StylePreset('🌸 Anime', 'anime style, vibrant colors, detailed'),
    _StylePreset('🌙 Dark', 'dark anime aesthetic, moody, cinematic lighting'),
    _StylePreset(
      '💜 Cyberpunk',
      'cyberpunk anime, neon lights, futuristic city',
    ),
    _StylePreset('🌊 Ghibli', 'studio ghibli style, watercolor, peaceful'),
    _StylePreset('⚔️ Shonen', 'shonen anime style, action pose, dynamic'),
    _StylePreset('🎀 Kawaii', 'cute kawaii anime, pastel colors, chibi'),
    _StylePreset(
      '🔥 Chainsaw',
      'dark manga style, horror, chainsaw man aesthetic',
    ),
    _StylePreset('🌌 Space', 'cosmic anime, galaxy background, stars'),
  ];

  String _selectedStyle = _presets[0].suffix;
  ImageGenProvider _provider = ImageGenProvider.automatic;
  final Map<ImageGenProvider, bool> _configuredProviders = {};

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadProviderStatus();
  }

  Future<void> _loadProviderStatus() async {
    for (final provider in const [
      ImageGenProvider.novita,
      ImageGenProvider.fal,
      ImageGenProvider.stability,
      ImageGenProvider.replicate,
    ]) {
      final configured = await ImageGenService.isConfigured(provider);
      if (mounted) setState(() => _configuredProviders[provider] = configured);
    }
  }

  Future<void> _showProviderSettings() async {
    final controllers = <ImageGenProvider, TextEditingController>{};
    for (final provider in const [
      ImageGenProvider.novita,
      ImageGenProvider.fal,
      ImageGenProvider.stability,
      ImageGenProvider.replicate,
    ]) {
      controllers[provider] = TextEditingController(
        text: await AppConfig().readSecret(provider.keyName!),
      );
    }
    if (!mounted) {
      for (final controller in controllers.values) {
        controller.dispose();
      }
      return;
    }
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191621),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Image providers (Replicate also powers AI Music & Video)',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Keys are encrypted on this device. Never put production keys in a published app build.',
                  style: GoogleFonts.outfit(color: Colors.white60),
                ),
                const SizedBox(height: 16),
                for (final provider in const [
                  ImageGenProvider.novita,
                  ImageGenProvider.fal,
                  ImageGenProvider.stability,
                  ImageGenProvider.replicate,
                ]) ...[
                  TextField(
                    controller: controllers[provider],
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: '${provider.label} API key',
                      helperText: provider.description,
                      helperMaxLines: 2,
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: .06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: Icon(
                        _configuredProviders[provider] == true
                            ? Icons.verified_rounded
                            : Icons.key_rounded,
                        color: _configuredProviders[provider] == true
                            ? Colors.lightGreenAccent
                            : Colors.white38,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    TextButton(
                      onPressed: () async {
                        for (final provider in controllers.keys) {
                          await SecureKeyService.instance.delete(
                            provider.keyName!,
                          );
                          controllers[provider]!.clear();
                        }
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext, true);
                        }
                      },
                      child: const Text('Clear all keys'),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        for (final entry in controllers.entries) {
                          final key = entry.value.text.trim();
                          if (key.isEmpty) {
                            await SecureKeyService.instance.delete(
                              entry.key.keyName!,
                            );
                          } else {
                            await SecureKeyService.instance.write(
                              entry.key.keyName!,
                              key,
                            );
                          }
                        }
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext, true);
                        }
                      },
                      child: const Text('Save securely'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    if (save == true && mounted) await _loadProviderStatus();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      return;
    }

    setState(() {
      _generating = true;
      _error = null;
    });
    HapticGate.run(HapticFeedback.mediumImpact);

    try {
      final fullPrompt = '$prompt, $_selectedStyle, high quality, masterpiece';
      final result = await ImageGenService.generateImage(
        fullPrompt,
        provider: _provider,
      );

      if (result != null) {
        if (!mounted) return;
        setState(() {
          _gallery.insert(
            0,
            _GeneratedArt(
              url: result.url,
              bytes: result.bytes,
              prompt: prompt,
              revisedPrompt: fullPrompt,
              timestamp: DateTime.now(),
            ),
          );
        });
        HapticGate.run(HapticFeedback.heavyImpact);
      } else {
        setState(() {
          _error =
              'Generation failed. Check the selected provider and try again.';
        });
      }
    } catch (e, st) {
      AppLogger.error('Error in ai_art_generator_page', '', e, st);
      if (mounted) setState(() => _error = e.toString());
    }

    if (mounted) {
      setState(() => _generating = false);
    }
  }

  Future<void> _downloadImage(_GeneratedArt art) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final imgDir = Directory('${dir.path}/saved_images');
      if (!await imgDir.exists()) {
        await imgDir.create(recursive: true);
      }
      final fileName = 'ai_art_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${imgDir.path}/$fileName');
      await file.writeAsBytes(art.bytes);

      // Also try saving to external Pictures folder for gallery visibility
      try {
        final extDir = Directory('/storage/emulated/0/Pictures/AnimeWaifu');
        if (!await extDir.exists()) {
          await extDir.create(recursive: true);
        }
        final extFile = File('${extDir.path}/$fileName');
        await extFile.writeAsBytes(art.bytes);
      } catch (e, st) {
        AppLogger.error('Error in ai_art_generator_page', '', e, st);
        if (kDebugMode)
          AppLogger.debug('Auto', '[AiArt] external save failed: $e');
      }

      if (mounted) {
        showSuccessSnackbar(context, 'Image saved to Pictures/AnimeWaifu!');
      }
    } catch (e, st) {
      AppLogger.error('Error in ai_art_generator_page', '', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: ${e.toString().split(':').first}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showFullArt(_GeneratedArt art) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(art.bytes, fit: BoxFit.contain),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      GestureDetector(
                        onTap: () => _downloadImage(art),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black54,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: const Icon(
                            Icons.download_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          if (!mounted) return;
                          setState(() => _gallery.remove(art));
                          Navigator.pop(ctx);
                          HapticGate.run(HapticFeedback.lightImpact);
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.redAccent.withValues(alpha: 0.7),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black54,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              art.revisedPrompt,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.08,
        tint: V2Theme.surfaceDark,
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'AI Art Generator',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Generate custom anime art.',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Configure image providers',
                      onPressed: _showProviderSettings,
                      icon: const Icon(Icons.tune_rounded),
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),

              // Style Presets
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _presets.length,
                  itemBuilder: (_, i) {
                    final p = _presets[i];
                    final isActive = _selectedStyle == p.suffix;
                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () {
                        HapticGate.run(HapticFeedback.selectionClick);
                        setState(() => _selectedStyle = p.suffix);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Semantics(
                          button: true,
                          label: 'Art style ${p.label}',
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: isActive
                                      ? V2Theme.primaryColor.withValues(
                                          alpha: 0.22,
                                        )
                                      : Colors.white.withValues(alpha: 0.05),
                                  border: Border.all(
                                    color: isActive
                                        ? V2Theme.primaryColor
                                        : Colors.white10,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    p.label,
                                    style: GoogleFonts.outfit(
                                      color: isActive
                                          ? Colors.white
                                          : Colors.white.withValues(
                                              alpha: 0.60,
                                            ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .055),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .08),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hub_rounded,
                        color: V2Theme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<ImageGenProvider>(
                            value: _provider,
                            dropdownColor: const Color(0xFF25212F),
                            isExpanded: true,
                            style: GoogleFonts.outfit(color: Colors.white),
                            items: [
                              for (final provider in ImageGenProvider.values)
                                DropdownMenuItem(
                                  value: provider,
                                  child: Text(
                                    '${provider.label} · ${provider.description}',
                                  ),
                                ),
                            ],
                            onChanged: _generating
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => _provider = value);
                                      HapticGate.run(
                                        HapticFeedback.selectionClick,
                                      );
                                    }
                                  },
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Provider API keys',
                        onPressed: _showProviderSettings,
                        icon: const Icon(Icons.key_rounded),
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Prompt Input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _promptCtrl,
                        style: GoogleFonts.outfit(color: Colors.white),
                        maxLines: 2,
                        minLines: 1,
                        cursorColor: V2Theme.primaryColor,
                        decoration: InputDecoration(
                          hintText: 'Describe your anime art...',
                          hintStyle: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        onSubmitted: (_) => _generate(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Semantics(
                      button: true,
                      label: _generating ? 'Generating art' : 'Generate art',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _generating ? null : _generate,
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) => Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    V2Theme.primaryColor,
                                    V2Theme.secondaryColor.withValues(
                                      alpha: _generating
                                          ? 0.3 + _pulseCtrl.value * 0.7
                                          : 1.0,
                                    ),
                                  ],
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: V2Theme.primaryColor.withValues(
                                      alpha: _generating ? 0.4 : 0.2,
                                    ),
                                    blurRadius: _generating ? 18 : 8,
                                    spreadRadius: _generating ? 2 : 0,
                                  ),
                                ],
                              ),
                              child: Icon(
                                _generating
                                    ? Icons.hourglass_top_rounded
                                    : Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    _error!,
                    style: GoogleFonts.outfit(
                      color: Colors.redAccent,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Gallery
              Expanded(
                child: _gallery.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Text('🎨', style: TextStyle(fontSize: 54)),
                            const SizedBox(height: 16),
                            Text(
                              'Type a prompt to generate art',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Powered by advanced AI rendering models.',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: _gallery.length,
                        itemBuilder: (_, i) {
                          final art = _gallery[i];
                          return AnimatedEntry(
                            index: i,
                            child: GestureDetector(
                              onTap: () => _showFullArt(art),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: <Widget>[
                                    Image.memory(
                                      art.bytes,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: Colors.black45,
                                        child: Center(
                                          child: Icon(
                                            Icons.broken_image_rounded,
                                            color: Colors.white.withValues(
                                              alpha: 0.38,
                                            ),
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() => _gallery.removeAt(i));
                                          HapticGate.run(
                                            HapticFeedback.lightImpact,
                                          );
                                        },
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.black54,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.24,
                                              ),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          16,
                                          10,
                                          10,
                                        ),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: <Color>[
                                              Colors.black87,
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                        child: Text(
                                          art.prompt,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StylePreset {
  const _StylePreset(this.label, this.suffix);
  final String label;
  final String suffix;
}

class _GeneratedArt {
  const _GeneratedArt({
    required this.url,
    required this.bytes,
    required this.prompt,
    required this.revisedPrompt,
    required this.timestamp,
  });
  final String url;
  final Uint8List bytes;
  final String prompt;
  final String revisedPrompt;
  final DateTime timestamp;
}
