import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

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
  Duration _remoteElapsed = Duration.zero;
  Timer? _remoteTicker;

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
    final isRemoteInit =
        svc.currentSong.value == null || svc.duration.value == Duration.zero;
    if (_isPlaying && isRemoteInit) _startRemoteTicker();
  }

  @override
  void dispose() {
    _remoteTicker?.cancel();
    final svc = MusicPlayerService.instance;
    svc.isPlaying.removeListener(_onPlayStateChanged);
    svc.position.removeListener(_onPositionChanged);
    svc.currentSong.removeListener(_onSongChanged);
    super.dispose();
  }

  void _startRemoteTicker() {
    _remoteTicker?.cancel();
    _remoteTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isPlaying) return;
      final svc = MusicPlayerService.instance;
      final isRemote =
          svc.currentSong.value == null || svc.duration.value == Duration.zero;
      if (!isRemote) {
        _stopRemoteTicker();
        return;
      }
      setState(() => _remoteElapsed += const Duration(seconds: 1));
    });
  }

  void _stopRemoteTicker() {
    _remoteTicker?.cancel();
    _remoteTicker = null;
  }

  void _resetRemote() {
    _stopRemoteTicker();
    _remoteElapsed = Duration.zero;
  }

  void _onPlayStateChanged() {
    final playing = MusicPlayerService.instance.isPlaying.value;
    if (mounted) setState(() => _isPlaying = playing);
    final svc = MusicPlayerService.instance;
    final isRemote =
        svc.currentSong.value == null || svc.duration.value == Duration.zero;
    if (isRemote) {
      if (playing) {
        _startRemoteTicker();
      } else {
        _stopRemoteTicker();
      }
    } else {
      _stopRemoteTicker();
    }
  }

  void _onPositionChanged() {
    final svc = MusicPlayerService.instance;
    final pos = svc.position.value;
    final dur = svc.duration.value;
    final isRemote = svc.currentSong.value == null || dur == Duration.zero;
    if (mounted) {
      setState(() {
        if (!isRemote && dur.inMilliseconds > 0) {
          _progress = pos.inMilliseconds / dur.inMilliseconds;
          _stopRemoteTicker();
        } else if (isRemote && _isPlaying) {
          _progress = (_remoteElapsed.inSeconds % 60) / 60.0;
          if (_remoteTicker == null) _startRemoteTicker();
        } else {
          _progress = 0.0;
        }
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
    if (song != null) {
      _resetRemote();
    } else {
      if (_isPlaying) _startRemoteTicker();
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _togglePlay() async {
    HapticGate.run(HapticFeedback.lightImpact);
    final svc = MusicPlayerService.instance;
    if (svc.currentSong.value != null) {
      if (_isPlaying) {
        await svc.pause();
      } else {
        await svc.play();
      }
    } else {
      final wasPlaying = _isPlaying;
      if (wasPlaying) {
        await AndroidBridge.instance.mediaPause();
      } else {
        await AndroidBridge.instance.mediaPlay();
      }
      if (mounted) {
        setState(() => _isPlaying = !wasPlaying);
        if (!wasPlaying) {
          _startRemoteTicker();
        } else {
          _stopRemoteTicker();
        }
      }
    }
  }

  Future<void> _next() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await AndroidBridge.instance.mediaNext();
    if (MusicPlayerService.instance.currentSong.value == null) {
      setState(() => _remoteElapsed = Duration.zero);
      if (_isPlaying) _startRemoteTicker();
    }
  }

  Future<void> _prev() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await AndroidBridge.instance.mediaPrevious();
    if (MusicPlayerService.instance.currentSong.value == null) {
      setState(() => _remoteElapsed = Duration.zero);
      if (_isPlaying) _startRemoteTicker();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(
            title: 'NOW PLAYING',
            icon: Icons.music_note_rounded,
            accentColor: GlassAccents.pink,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          Row(
            children: [
              Icon(
                _isPlaying ? Icons.graphic_eq_rounded : Icons.album_rounded,
                color: LauncherColors.accent.withValues(alpha: 0.9),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                _isPlaying ? 'PLAYING NOW' : 'READY WHEN YOU ARE',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.48),
                  fontSize: LauncherWidgetSpacing.fontTiny,
                  letterSpacing: 0.9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),
          Row(
            children: [
              // Rich fallback artwork tile when Android doesn't expose album art.
              Container(
                width: LauncherWidgetSpacing.iconContainerLarge,
                height: LauncherWidgetSpacing.iconContainerLarge,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [LauncherColors.accent, LauncherColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(
                    LauncherWidgetSpacing.radiusMedium,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: LauncherColors.accent.withValues(alpha: 0.2),
                      blurRadius: 8,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.album_rounded,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: LauncherWidgetSpacing.iconLarge,
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _songTitle,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: LauncherWidgetSpacing.fontSubtitle,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LauncherWidgetSpacing.tiny),
                    Text(
                      _songArtist,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: LauncherWidgetSpacing.fontMedium,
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
                  size: LauncherWidgetSpacing.iconLarge,
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.small),
              // Play/Pause
              GestureDetector(
                onTap: _togglePlay,
                child: Container(
                  width: LauncherWidgetSpacing.iconContainerLarge,
                  height: LauncherWidgetSpacing.iconContainerLarge,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isPlaying
                          ? [LauncherColors.accent, const Color(0xFFE11D48)]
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
                    size: LauncherWidgetSpacing.iconLarge,
                  ),
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.small),
              // Next
              GestureDetector(
                onTap: _next,
                child: Icon(
                  Icons.skip_next_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: LauncherWidgetSpacing.iconLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation(LauncherColors.accent),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Builder(
            builder: (context) {
              final svc = MusicPlayerService.instance;
              final isRemote =
                  svc.currentSong.value == null ||
                  svc.duration.value == Duration.zero;
              final displayPos = isRemote ? _remoteElapsed : svc.position.value;
              final displayDur = isRemote ? null : svc.duration.value;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(displayPos),
                    style: GoogleFonts.orbitron(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: LauncherWidgetSpacing.fontTiny,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    displayDur == null ? '--:--' : _formatDuration(displayDur),
                    style: GoogleFonts.orbitron(
                      color: Colors.white.withValues(alpha: 0.3),
                      fontSize: LauncherWidgetSpacing.fontTiny,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
