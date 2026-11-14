import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';

/// FEAT-VOX-005 — Anime Soundboard & Haptic Pack.
///
/// Grid of phrase buttons. Each tap fires a bundled sound effect from
/// assets/sounds/ plus a synced haptic pattern, and flashes the phrase
/// big on screen. Files are reused from the game's sound pack — no new
/// audio assets were invented.
class AnimeSoundboardPage extends StatefulWidget {
  const AnimeSoundboardPage({super.key});

  @override
  State<AnimeSoundboardPage> createState() => _AnimeSoundboardPageState();
}

class _SoundEntry {
  final String phrase;
  final String asset;
  final int haptic; // 0=light 1=medium 2=heavy
  final Color color;

  const _SoundEntry(this.phrase, this.asset, this.haptic, this.color);
}

class _AnimeSoundboardPageState extends State<AnimeSoundboardPage> {
  final AudioPlayer _player = AudioPlayer();
  String? _flashing;

  static final List<_SoundEntry> _sounds = [
    const _SoundEntry('Nani!?', 'assets/sounds/correct.ogg',
        2, AppPalette.cFFFF6B9D),
    const _SoundEntry('Tuturu~', 'assets/sounds/event_complete.ogg',
        1, AppPalette.cFF6BCBFF),
    const _SoundEntry('Darling!', 'assets/sounds/affection_increase.ogg',
        0, AppPalette.cFFFFB56B),
    const _SoundEntry('Combo Burst!', 'assets/sounds/combo_burst.ogg',
        2, AppPalette.cFFC56BFF),
    const _SoundEntry('Critical Hit!', 'assets/sounds/critical_hit.ogg',
        2, AppPalette.cFFFF5252),
    const _SoundEntry('Level Up!', 'assets/sounds/level_up.ogg',
        1, AppPalette.cFF8BFF6B),
    const _SoundEntry('Magic!', 'assets/sounds/magic.ogg',
        0, AppPalette.cFF6BFFE8),
    const _SoundEntry('Alert!', 'assets/sounds/alert.ogg',
        2, AppPalette.cFFFFD66B),
  ];

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(_SoundEntry entry) async {
    switch (entry.haptic) {
      case 0:
        await HapticFeedback.lightImpact();
        break;
      case 1:
        await HapticFeedback.mediumImpact();
        break;
      default:
        await HapticFeedback.heavyImpact();
    }
    if (!mounted) return;
    setState(() => _flashing = entry.phrase);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && _flashing == entry.phrase) {
        setState(() => _flashing = null);
      }
    });
    try {
      await _player.setAsset(entry.asset);
      await _player.setVolume(0.9);
      await _player.play();
    } catch (e, st) {
      AppLogger.warn('Soundboard', 'play failed for ${entry.asset}: $e', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Soundboard', style: GoogleFonts.outfit()),
        backgroundColor: V2Theme.primaryColor,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemCount: _sounds.length,
              itemBuilder: (context, i) {
                final entry = _sounds[i];
                return GestureDetector(
                  onTap: () => _play(entry),
                  child: Container(
                    decoration: BoxDecoration(
                      color: entry.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: entry.color.withValues(alpha: 0.6)),
                    ),
                    child: Center(
                      child: Text(
                        entry.phrase,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: entry.color,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_flashing case final flashing?)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  flashing,
                  style: GoogleFonts.outfit(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
