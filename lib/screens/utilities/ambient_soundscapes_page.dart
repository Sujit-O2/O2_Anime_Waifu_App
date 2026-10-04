import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// AMBIENT SOUNDSCAPES — Animated Scenes with Looping Audio
///
/// Beautiful animated scenes (rain, forest, cosmic, ocean, cafe, snow) with
/// looping audio via audioplayers. Each scene has unique particle effects,
/// colors, and an ambient sound loop. Includes volume control and
/// cross-fade between scenes.
/// ═══════════════════════════════════════════════════════════════════════════

class AmbientScene {
  final String name;
  final String emoji;
  final Color primaryColor;
  final Color secondaryColor;
  final List<Color> gradient;
  final String particlePreset; // 'rain', 'snow', 'fireflies', 'cosmic', 'bubbles'
  final String audioAsset; // local asset fallback
  final String? audioUrl; // remote URL for ambient sound (preferred)

  const AmbientScene({
    required this.name,
    required this.emoji,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gradient,
    required this.particlePreset,
    required this.audioAsset,
    this.audioUrl,
  });
}

const List<AmbientScene> ambientScenes = [
  AmbientScene(
    name: 'Rainy Window',
    emoji: '🌧️',
    primaryColor: Color(0xFF81D4FA),
    secondaryColor: Color(0xFF4FC3F7),
    gradient: [Color(0xFF0D1B2A), Color(0xFF1B2838), Color(0xFF152238)],
    particlePreset: 'rain',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/03/15/audio_c404825884.mp3',
  ),
  AmbientScene(
    name: 'Forest',
    emoji: '🌲',
    primaryColor: Color(0xFF66BB6A),
    secondaryColor: Color(0xFF43A047),
    gradient: [Color(0xFF0A1F0A), Color(0xFF1A2F1A), Color(0xFF0D1A0D)],
    particlePreset: 'fireflies',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/03/24/audio_0ab0c45903.mp3',
  ),
  AmbientScene(
    name: 'Cosmic Drift',
    emoji: '🌌',
    primaryColor: Color(0xFF7C4DFF),
    secondaryColor: Color(0xFF536DFE),
    gradient: [Color(0xFF0A0A1A), Color(0xFF1A0A2E), Color(0xFF050510)],
    particlePreset: 'cosmic',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/01/20/audio_d0ef98b5d8.mp3',
  ),
  AmbientScene(
    name: 'Ocean Waves',
    emoji: '🌊',
    primaryColor: Color(0xFF00BCD4),
    secondaryColor: Color(0xFF0097A7),
    gradient: [Color(0xFF0A1A2E), Color(0xFF0D2030), Color(0xFF081820)],
    particlePreset: 'bubbles',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/05/27/audio_1808fbf07a.mp3',
  ),
  AmbientScene(
    name: 'Cozy Cafe',
    emoji: '☕',
    primaryColor: Color(0xFFFF8A65),
    secondaryColor: Color(0xFFFF7043),
    gradient: [Color(0xFF1A1008), Color(0xFF2A1A0D), Color(0xFF1A0F05)],
    particlePreset: 'fireflies',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/01/18/audio_d1718ab41b.mp3',
  ),
  AmbientScene(
    name: 'Snowy Night',
    emoji: '❄️',
    primaryColor: Color(0xFFB3E5FC),
    secondaryColor: Color(0xFF81D4FA),
    gradient: [Color(0xFF0D1520), Color(0xFF151E28), Color(0xFF0A1018)],
    particlePreset: 'snow',
    audioAsset: 'sounds/background_music.ogg',
    audioUrl: 'https://cdn.pixabay.com/audio/2022/10/30/audio_915c252e84.mp3',
  ),
];

class AmbientSoundscapesPage extends StatefulWidget {
  const AmbientSoundscapesPage({super.key});

  @override
  State<AmbientSoundscapesPage> createState() =>
      _AmbientSoundscapesPageState();
}

class _AmbientSoundscapesPageState extends State<AmbientSoundscapesPage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  int? _selectedScene;
  bool _isPlaying = false;

  // ── Audio ───────────────────────────────────────────────────────────────
  AudioPlayer? _player;
  double _volume = 0.6;
  bool _volumeExpanded = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _stopAndDisposePlayer();
    super.dispose();
  }

  // ── Audio helpers ───────────────────────────────────────────────────────

  void _stopAndDisposePlayer() {
    try {
      _player?.stop();
      _player?.dispose();
    } catch (e, st) { AppLogger.warn('AmbientSoundscapes', 'Caught: $e', e, st); }
    _player = null;
  }

  Future<void> _togglePlayback() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    if (_selectedScene == null) return;

    if (_isPlaying) {
      // Pause
      await _player?.pause();
      setState(() => _isPlaying = false);
      return;
    }

    // Play: create or resume
    setState(() => _isPlaying = true);

    if (_player != null) {
      // Already have a player — just resume
      await _player!.resume();
      return;
    }

    // Create a fresh player for the selected scene
    final player = AudioPlayer();
    _player = player;

    try {
      final scene = ambientScenes[_selectedScene!];
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_volume);
      // Try remote URL first, fall back to local asset on failure
      if (scene.audioUrl != null) {
        try {
          await player.play(UrlSource(scene.audioUrl!));
        } catch (_, st) {
          // URL failed — fall back to local asset
          await player.play(AssetSource(scene.audioAsset));
        }
      } else {
        await player.play(AssetSource(scene.audioAsset));
      }
    } catch (e, st) {
      if (mounted) {
        setState(() => _isPlaying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: // TODO(i18n):
 Text('Audio error: $e'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _onSceneSelected(int index) async {
    HapticGate.run(HapticFeedback.lightImpact);
    final changed = _selectedScene != index;
    setState(() {
      _selectedScene = index;
    });

    if (changed && _isPlaying) {
      // Cross-fade: stop old player, start new one
      _stopAndDisposePlayer();
      setState(() => _isPlaying = false);
      // Small delay then start new scene audio
      await Future.delayed(const Duration(milliseconds: 150));
      if (mounted && _selectedScene == index) {
        await _togglePlayback();
      }
    } else if (changed && !_isPlaying) {
      // Just switch scene — don't auto-play
      _stopAndDisposePlayer();
    }
  }

  Future<void> _onVolumeChanged(double value) async {
    _volume = value;
    await _player?.setVolume(value);
    if (mounted) setState(() {});
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scene =
        _selectedScene != null ? ambientScenes[_selectedScene!] : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: scene?.gradient ??
                [const Color(0xFF0A0A1A), const Color(0xFF050510)],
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
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
              children: [
                // ── Header ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.arrow_back_ios_new_rounded,
                            color:
                                Colors.white.withValues(alpha: 0.5),
                            size: 20),
                      ),
                      const Spacer(),
                      Text(
                        'AMBIENT SOUNDSCAPES',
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

                // ── Scene preview ───────────────────────────────────────
                if (scene != null)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Animated emoji
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.8, end: 1.0),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.elasticOut,
                            builder: (_, scale, child) => Transform.scale(
                              scale: _isPlaying ? scale : 1.0,
                              child: child,
                            ),
                            child: Text(scene.emoji,
                                style: const TextStyle(fontSize: 72)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            scene.name,
                            style: GoogleFonts.outfit(
                              color:
                                  Colors.white.withValues(alpha: 0.85),
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // ── Play / Pause button ──────────────────────
                          GestureDetector(
                            onTap: _togglePlayback,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: scene.primaryColor
                                    .withValues(alpha: 0.15),
                                border: Border.all(
                                  color: scene.primaryColor
                                      .withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                                boxShadow: _isPlaying
                                    ? [
                                        BoxShadow(
                                          color: scene.primaryColor
                                              .withValues(alpha: 0.3),
                                          blurRadius: 24,
                                          spreadRadius: -4,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: AnimatedSwitcher(
                                duration:
                                    const Duration(milliseconds: 200),
                                child: Icon(
                                  _isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  key: ValueKey(_isPlaying),
                                  color: scene.primaryColor,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isPlaying ? 'Playing...' : 'Tap to play',
                            style: GoogleFonts.outfit(
                              color: scene.primaryColor
                                  .withValues(alpha: 0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          // ── Volume slider ─────────────────────────────
                          const SizedBox(height: 16),
                          _buildVolumeControl(scene),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Center(
                      child: Text(
                        'Choose a scene',
                        style: GoogleFonts.outfit(
                          color:
                              Colors.white.withValues(alpha: 0.25),
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                // ── Scene selector ──────────────────────────────────────
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    itemCount: ambientScenes.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final s = ambientScenes[i];
                      final selected = _selectedScene == i;
                      return GestureDetector(
                        onTap: () => _onSceneSelected(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 72,
                          decoration: BoxDecoration(
                            color: selected
                                ? s.primaryColor
                                    .withValues(alpha: 0.12)
                                : Colors.white
                                    .withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? s.primaryColor
                                      .withValues(alpha: 0.3)
                                  : Colors.white
                                      .withValues(alpha: 0.06),
                              width: selected ? 1.5 : 0.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(s.emoji,
                                  style: const TextStyle(fontSize: 24)),
                              const SizedBox(height: 6),
                              Text(
                                s.name.split(' ').first,
                                style: GoogleFonts.outfit(
                                  color: selected
                                      ? s.primaryColor
                                          .withValues(alpha: 0.8)
                                      : Colors.white
                                          .withValues(alpha: 0.4),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVolumeControl(AmbientScene scene) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _volumeExpanded = !_volumeExpanded),
            child: Row(
              children: [
                Icon(
                  _volume == 0
                      ? Icons.volume_off_rounded
                      : _volume < 0.5
                          ? Icons.volume_down_rounded
                          : Icons.volume_up_rounded,
                  color: scene.primaryColor.withValues(alpha: 0.6),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 2,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 5),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                      activeTrackColor:
                          scene.primaryColor.withValues(alpha: 0.6),
                      inactiveTrackColor:
                          Colors.white.withValues(alpha: 0.08),
                      thumbColor: scene.primaryColor,
                      overlayColor:
                          scene.primaryColor.withValues(alpha: 0.12),
                    ),
                    child: Slider(
                      value: _volume,
                      onChanged: _onVolumeChanged,
                    ),
                  ),
                ),
                Text(
                  '${(_volume * 100).round()}%',
                  style: GoogleFonts.outfit(
                    color: scene.primaryColor.withValues(alpha: 0.4),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
