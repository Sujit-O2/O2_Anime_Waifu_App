import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'premium_glass_card.dart';

/// Mini music player widget with album art, play/pause, and progress bar.
class MusicPlayerWidget extends StatefulWidget {
  const MusicPlayerWidget({super.key});

  @override
  State<MusicPlayerWidget> createState() => _MusicPlayerWidgetState();
}

class _MusicPlayerWidgetState extends State<MusicPlayerWidget> {
  bool _isPlaying = false;
  double _progress = 0.0;
  String _songTitle = 'Media remote';
  String _songArtist = 'Controls your music app';

  @override
  void initState() {
    super.initState();
    final svc = MusicPlayerService.instance;
    _isPlaying = svc.isPlaying.value;
    _songTitle = svc.currentSong.value?.title ?? 'Media remote';
    _songArtist = svc.currentSong.value?.artist ?? 'Controls your music app';
    _progress = svc.duration.value.inMilliseconds > 0
        ? svc.position.value.inMilliseconds / svc.duration.value.inMilliseconds
        : 0.0;
    svc.isPlaying.addListener(_onPlayStateChanged);
    svc.position.addListener(_onPositionChanged);
    svc.currentSong.addListener(_onSongChanged);
  }

  @override
  void dispose() {
    final svc = MusicPlayerService.instance;
    svc.isPlaying.removeListener(_onPlayStateChanged);
    svc.position.removeListener(_onPositionChanged);
    svc.currentSong.removeListener(_onSongChanged);
    super.dispose();
  }

  void _onPlayStateChanged() {
    if (mounted) setState(() => _isPlaying = MusicPlayerService.instance.isPlaying.value);
  }

  void _onPositionChanged() {
    final svc = MusicPlayerService.instance;
    final pos = svc.position.value;
    final dur = svc.duration.value;
    if (mounted) {
      setState(() {
        _progress = dur.inMilliseconds > 0 ? pos.inMilliseconds / dur.inMilliseconds : 0.0;
      });
    }
  }

  void _onSongChanged() {
    final song = MusicPlayerService.instance.currentSong.value;
    if (mounted) {
      setState(() {
        _songTitle = song?.title ?? 'Media remote';
        _songArtist = song?.artist ?? 'Controls your music app';
      });
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _togglePlay() async {
    HapticFeedback.lightImpact();
    final svc = MusicPlayerService.instance;
    if (svc.currentSong.value != null) {
      // In-app song loaded → control the app's own player.
      if (_isPlaying) {
        await svc.pause();
      } else {
        await svc.play();
      }
    } else {
      // Nothing in-app → act as a remote for the phone's active music app.
      if (_isPlaying) {
        await AndroidBridge.instance.mediaPause();
      } else {
        await AndroidBridge.instance.mediaPlay();
      }
      if (mounted) setState(() => _isPlaying = !_isPlaying);
    }
  }

  Future<void> _next() async {
    HapticFeedback.lightImpact();
    await AndroidBridge.instance.mediaNext();
  }

  Future<void> _prev() async {
    HapticFeedback.lightImpact();
    await AndroidBridge.instance.mediaPrevious();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2D6F).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.music_note_rounded,
                  color: const Color(0xFFFF2D6F).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'NOW PLAYING',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Album art placeholder
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF2D6F), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF2D6F).withValues(alpha: 0.2),
                      blurRadius: 8,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.headphones_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _songTitle,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _songArtist,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Previous
              GestureDetector(
                onTap: _prev,
                child: Icon(
                  Icons.skip_previous_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 22,
                ),
              ),
              const SizedBox(width: 6),
              // Play/Pause
              GestureDetector(
                onTap: _togglePlay,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isPlaying
                          ? [const Color(0xFFFF2D6F), const Color(0xFFE11D48)]
                          : [
                              Colors.white.withValues(alpha: 0.1),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Next
              GestureDetector(
                onTap: _next,
                child: Icon(
                  Icons.skip_next_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: _progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                    valueColor: const AlwaysStoppedAnimation(
                      Color(0xFFFF2D6F),
                    ),
                    minHeight: 3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(MusicPlayerService.instance.position.value),
                style: GoogleFonts.orbitron(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                _formatDuration(MusicPlayerService.instance.duration.value),
                style: GoogleFonts.orbitron(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
