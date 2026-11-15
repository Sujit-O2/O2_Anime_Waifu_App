import 'dart:async';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/audio_voice/audio_ducking_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/accessibility/semantic_helpers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';

/// FEAT-VOX-003 — Customizable Ambient Sound Mixer.
///
/// Four looping channels (procedurally generated in
/// tool/generate_ambient.py → assets/sounds/ambient/*.ogg), each with an
/// independent volume slider. Channels play in parallel via separate
/// [AudioPlayer] instances; all stop on dispose.
class AmbientMixerPage extends StatefulWidget {
  const AmbientMixerPage({super.key});

  @override
  State<AmbientMixerPage> createState() => _AmbientMixerPageState();
}

class _Channel {
  final String name;
  final String asset;
  final IconData icon;
  final AudioPlayer player = AudioPlayer();
  bool playing = false;
  double volume = 0.0;

  _Channel(this.name, this.asset, this.icon);
}

class _AmbientMixerPageState extends State<AmbientMixerPage> {
  final List<_Channel> _channels = [
    _Channel('Rain', 'assets/sounds/ambient/rain.ogg', Icons.water_drop_rounded),
    _Channel('Thunderstorm', 'assets/sounds/ambient/thunderstorm.ogg', Icons.flash_on_rounded),
    _Channel('Cafe', 'assets/sounds/ambient/cafe.ogg', Icons.local_cafe_rounded),
    _Channel('Campfire', 'assets/sounds/ambient/campfire.ogg', Icons.local_fire_department_rounded),
  ];

  @override
  void initState() {
    super.initState();
    // FEAT-VOX-007: duck every channel under waifu TTS while alive.
    for (final c in _channels) {
      AudioDuckingService.instance
          .registerJustAudio(c.player, label: 'ambient-${c.name}');
    }
    AudioDuckingService.instance.attachVoiceHooks();
  }

  @override
  void dispose() {
    AudioDuckingService.instance.detachVoiceHooks();
    for (final c in _channels) {
      AudioDuckingService.instance.unregisterJustAudio(c.player);
      c.player.dispose();
    }
    super.dispose();
  }

  Future<void> _toggle(_Channel c) async {
    try {
      if (c.playing) {
        await c.player.pause();
        if (!mounted) return;
        setState(() => c.playing = false);
      } else {
        await c.player.setLoopMode(LoopMode.one);
        await c.player.setAsset(c.asset);
        await c.player.setVolume(c.volume == 0 ? 0.5 : c.volume);
        if (!mounted) return;
        if (c.volume == 0) setState(() => c.volume = 0.5);
        await c.player.play();
        if (!mounted) return;
        setState(() => c.playing = true);
      }
    } catch (e, st) {
      AppLogger.warn('AmbientMixer', 'toggle ${c.name} failed: $e', e, st);
    }
  }

  Future<void> _setVolume(_Channel c, double v) async {
    setState(() => c.volume = v);
    try {
      await c.player.setVolume(v);
    } catch (e, stackTrace) {
        debugPrint('Ignoring error in ambient_mixer_page.dart: $e $stackTrace');
      }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ambient Mixer', style: GoogleFonts.outfit()),
        backgroundColor: V2Theme.primaryColor,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _channels.length,
        itemBuilder: (context, i) {
          final c = _channels[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(c.icon,
                          color: c.playing ? V2Theme.primaryColor : Colors.grey),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(c.name,
                            style: GoogleFonts.outfit(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      semanticIconButton(
                        label: c.playing ? 'Pause ${c.name}' : 'Play ${c.name}',
                        icon: Icon(
                          c.playing
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          color: V2Theme.primaryColor,
                          size: 36,
                        ),
                        onPressed: () => _toggle(c),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.volume_down, size: 18),
                      Expanded(
                        child: Slider(
                          value: c.volume,
                          onChanged: (v) => _setVolume(c, v),
                          activeColor: V2Theme.primaryColor,
                        ),
                      ),
                      const Icon(Icons.volume_up, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}