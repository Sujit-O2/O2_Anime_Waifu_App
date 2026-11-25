import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Expansive, fully interactive launcher music player widget.
/// Features animated spinning vinyl art, dynamic audio visualizer,
/// interactive seeking slider, full controls (play/pause, prev/next, shuffle, repeat),
/// and quick navigation to the complete in-app music player.
class MusicPlayerWidget extends StatefulWidget {
  const MusicPlayerWidget({super.key});

  @override
  State<MusicPlayerWidget> createState() => _MusicPlayerWidgetState();
}

class _MusicPlayerWidgetState extends State<MusicPlayerWidget>
    with SingleTickerProviderStateMixin {
  bool _isPlaying = false;
  double _progress = 0.0;
  bool _isDraggingSlider = false;
  double _dragProgress = 0.0;
  String _songTitle = 'Media remote';
  String _songArtist = 'Controls your music app';
  Duration _remoteElapsed = Duration.zero;
  Timer? _remoteTicker;

  bool _isShuffle = false;
  bool _isRepeat = false;
  int _songCount = 0;

  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    final svc = MusicPlayerService.instance;
    _isPlaying = svc.isPlaying.value;
    _songTitle = svc.currentSong.value?.title ?? 'Media remote';
    _songArtist = svc.currentSong.value?.artist ?? 'Controls your music app';
    _isShuffle = svc.isShuffle.value;
    _isRepeat = svc.isRepeat.value;
    _songCount = svc.songList.value.length;

    _progress = svc.duration.value.inMilliseconds > 0
        ? svc.position.value.inMilliseconds / svc.duration.value.inMilliseconds
        : 0.0;

    svc.isPlaying.addListener(_onPlayStateChanged);
    svc.position.addListener(_onPositionChanged);
    svc.currentSong.addListener(_onSongChanged);
    svc.isShuffle.addListener(_onShuffleChanged);
    svc.isRepeat.addListener(_onRepeatChanged);
    svc.songList.addListener(_onSongListChanged);

    if (_isPlaying) {
      _animController.repeat();
    }

    final isRemoteInit =
        svc.currentSong.value == null || svc.duration.value == Duration.zero;
    if (_isPlaying && isRemoteInit) _startRemoteTicker();

    // Eagerly initialize local music library in background if not already loaded
    unawaited(svc.init());
  }

  @override
  void dispose() {
    _remoteTicker?.cancel();
    _animController.dispose();
    final svc = MusicPlayerService.instance;
    svc.isPlaying.removeListener(_onPlayStateChanged);
    svc.position.removeListener(_onPositionChanged);
    svc.currentSong.removeListener(_onSongChanged);
    svc.isShuffle.removeListener(_onShuffleChanged);
    svc.isRepeat.removeListener(_onRepeatChanged);
    svc.songList.removeListener(_onSongListChanged);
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
    if (mounted) {
      setState(() => _isPlaying = playing);
      if (playing) {
        if (!_animController.isAnimating) _animController.repeat();
      } else {
        _animController.stop();
      }
    }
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
    if (_isDraggingSlider) return;
    final svc = MusicPlayerService.instance;
    final pos = svc.position.value;
    final dur = svc.duration.value;
    final isRemote = svc.currentSong.value == null || dur == Duration.zero;
    if (mounted) {
      setState(() {
        if (!isRemote && dur.inMilliseconds > 0) {
          _progress = (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
          _stopRemoteTicker();
        } else if (isRemote && _isPlaying) {
          _progress = ((_remoteElapsed.inSeconds % 60) / 60.0).clamp(0.0, 1.0);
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

  void _onShuffleChanged() {
    if (mounted) {
      setState(() => _isShuffle = MusicPlayerService.instance.isShuffle.value);
    }
  }

  void _onRepeatChanged() {
    if (mounted) {
      setState(() => _isRepeat = MusicPlayerService.instance.isRepeat.value);
    }
  }

  void _onSongListChanged() {
    if (mounted) {
      setState(
        () => _songCount = MusicPlayerService.instance.songList.value.length,
      );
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
    try {
      if (svc.currentSong.value != null) {
        if (_isPlaying) {
          await svc.pause();
        } else {
          await svc.play();
        }
      } else if (svc.songList.value.isNotEmpty) {
        await svc.playSongAt(0);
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
            if (!_animController.isAnimating) _animController.repeat();
          } else {
            _stopRemoteTicker();
            _animController.stop();
          }
        }
      }
    } catch (e) {
      // Fallback
    }
  }

  Future<void> _next() async {
    HapticGate.run(HapticFeedback.lightImpact);
    final svc = MusicPlayerService.instance;
    try {
      if (svc.currentSong.value != null) {
        await svc.skipToNext();
      } else {
        await AndroidBridge.instance.mediaNext();
        if (!mounted) return;
        setState(() => _remoteElapsed = Duration.zero);
        if (_isPlaying) _startRemoteTicker();
      }
    } catch (_) {
      /* remote player may have closed */
    }
  }

  Future<void> _prev() async {
    HapticGate.run(HapticFeedback.lightImpact);
    final svc = MusicPlayerService.instance;
    try {
      if (svc.currentSong.value != null) {
        await svc.skipToPrevious();
      } else {
        await AndroidBridge.instance.mediaPrevious();
        if (!mounted) return;
        setState(() => _remoteElapsed = Duration.zero);
        if (_isPlaying) _startRemoteTicker();
      }
    } catch (_) {
      /* remote player may have closed */
    }
  }

  void _toggleShuffle() {
    HapticGate.run(HapticFeedback.selectionClick);
    MusicPlayerService.instance.toggleShuffle();
  }

  void _toggleRepeat() {
    HapticGate.run(HapticFeedback.selectionClick);
    MusicPlayerService.instance.toggleRepeat();
  }

  void _seekTo(double value) {
    final svc = MusicPlayerService.instance;
    final dur = svc.duration.value;
    if (svc.currentSong.value != null && dur.inMilliseconds > 0) {
      final targetMs = (value * dur.inMilliseconds).round();
      svc.seek(Duration(milliseconds: targetMs));
    }
  }

  void _openFullMusicPlayer() {
    HapticGate.run(HapticFeedback.lightImpact);
    unawaited(AppRouter.push<void>(context, AppRouter.musicPlayer));
  }

  @override
  Widget build(BuildContext context) {
    final svc = MusicPlayerService.instance;
    final isRemote =
        svc.currentSong.value == null || svc.duration.value == Duration.zero;
    final displayPos = _isDraggingSlider
        ? Duration(
            milliseconds:
                (_dragProgress *
                        (isRemote ? 60000 : svc.duration.value.inMilliseconds))
                    .round(),
          )
        : (isRemote ? _remoteElapsed : svc.position.value);
    final displayDur = isRemote ? null : svc.duration.value;
    final activeProgress = _isDraggingSlider ? _dragProgress : _progress;

    // The entire card opens the player. Inner controls (play/pause, slider,
    // skip, shuffle) handle their own gestures and win over this one.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openFullMusicPlayer,
      child: PremiumGlassCard(
        accentColor: GlassAccents.pink,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Header with Live indicator and Open Player button ──
              Row(
                children: [
                  const Expanded(
                    child: GlassCardHeader(
                      title: 'MUSIC PLAYER',
                      icon: Icons.music_note_rounded,
                      accentColor: GlassAccents.pink,
                    ),
                  ),
                  // Live status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _isPlaying
                          ? LauncherColors.accent.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _isPlaying
                            ? LauncherColors.accent.withValues(alpha: 0.35)
                            : Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _isPlaying
                                ? LauncherColors.accent
                                : Colors.white.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                            boxShadow: _isPlaying
                                ? [
                                    BoxShadow(
                                      color: LauncherColors.accent.withValues(
                                        alpha: 0.8,
                                      ),
                                      blurRadius: 6,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _isPlaying ? 'NOW PLAYING' : 'READY',
                          style: GoogleFonts.outfit(
                            color: _isPlaying
                                ? Colors.white.withValues(alpha: 0.95)
                                : Colors.white.withValues(alpha: 0.5),
                            fontSize: 10,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Open full app button
                  GestureDetector(
                    onTap: _openFullMusicPlayer,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Icon(
                        Icons.open_in_new_rounded,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Primary Info Row: Large Vinyl Artwork + Track Details + EQ ──
              Row(
                children: [
                  // Animated Spinning Vinyl Artwork
                  GestureDetector(
                    onTap: _togglePlay,
                    child: AnimatedBuilder(
                      animation: _animController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _isPlaying
                              ? _animController.value * 2 * math.pi
                              : 0,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(
                            colors: [
                              Color(0xFF2A2A38),
                              Color(0xFF14141E),
                              Color(0xFF2A2A38),
                              Color(0xFF12121A),
                              Color(0xFF2A2A38),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_isPlaying
                                          ? LauncherColors.accent
                                          : Colors.black)
                                      .withValues(
                                        alpha: _isPlaying ? 0.35 : 0.4,
                                      ),
                              blurRadius: _isPlaying ? 16 : 8,
                              spreadRadius: _isPlaying ? 1 : -2,
                            ),
                          ],
                          border: Border.all(
                            color: _isPlaying
                                ? LauncherColors.accent.withValues(alpha: 0.7)
                                : Colors.white.withValues(alpha: 0.15),
                            width: 1.5,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Vinyl groove ring
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 1,
                                ),
                              ),
                            ),
                            // Vinyl center label
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    LauncherColors.accent,
                                    LauncherColors.secondary,
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.music_note_rounded
                                    : Icons.album_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                            // Spindle hole
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Title, Artist and Audio Equalizer — tap opens the full player
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openFullMusicPlayer,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _songTitle,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _songArtist,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),

                          // Animated Frequency Bars Equalizer
                          _buildEqualizer(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Interactive Progress Slider ──
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3.5,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                    elevation: 2,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                  activeTrackColor: LauncherColors.accent,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
                  thumbColor: Colors.white,
                  overlayColor: LauncherColors.accent.withValues(alpha: 0.25),
                ),
                child: Slider(
                  value: activeProgress.clamp(0.0, 1.0),
                  onChanged: (val) {
                    setState(() {
                      _isDraggingSlider = true;
                      _dragProgress = val;
                    });
                  },
                  onChangeEnd: (val) {
                    setState(() {
                      _isDraggingSlider = false;
                      _progress = val;
                    });
                    _seekTo(val);
                  },
                ),
              ),

              // Timestamps
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(displayPos),
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      displayDur == null
                          ? '--:--'
                          : _formatDuration(displayDur),
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Playback Controls: Shuffle, Prev, Play/Pause, Next, Repeat ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Shuffle Button
                  IconButton(
                    tooltip: 'Shuffle',
                    icon: Icon(
                      Icons.shuffle_rounded,
                      size: 20,
                      color: _isShuffle
                          ? LauncherColors.accent
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                    onPressed: _toggleShuffle,
                  ),

                  // Previous Button
                  IconButton(
                    tooltip: 'Previous',
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      size: 28,
                      color: Colors.white,
                    ),
                    onPressed: _prev,
                  ),

                  // Large Main Play/Pause Button
                  GestureDetector(
                    onTap: _togglePlay,
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _isPlaying
                              ? const [LauncherColors.accent, Color(0xFFE11D48)]
                              : [
                                  LauncherColors.accent.withValues(alpha: 0.8),
                                  LauncherColors.secondary,
                                ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LauncherColors.accent.withValues(
                              alpha: _isPlaying ? 0.45 : 0.25,
                            ),
                            blurRadius: 16,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),

                  // Next Button
                  IconButton(
                    tooltip: 'Next',
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      size: 28,
                      color: Colors.white,
                    ),
                    onPressed: _next,
                  ),

                  // Repeat Button
                  IconButton(
                    tooltip: 'Repeat',
                    icon: Icon(
                      Icons.repeat_rounded,
                      size: 20,
                      color: _isRepeat
                          ? LauncherColors.accent
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                    onPressed: _toggleRepeat,
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // ── Footer Bar: Library count & shortcut ──
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.queue_music_rounded,
                      size: 13,
                      color: LauncherColors.accent.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _songCount > 0
                            ? '$_songCount tracks available'
                            : (isRemote
                                  ? 'Controlling media remote'
                                  : 'No local audio'),
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _openFullMusicPlayer,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Open Player',
                            style: GoogleFonts.outfit(
                              color: LauncherColors.accent.withValues(
                                alpha: 0.9,
                              ),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 9,
                            color: LauncherColors.accent.withValues(alpha: 0.9),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEqualizer() {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        final t = _animController.value * 2 * math.pi;
        const barCount = 7;
        return Row(
          children: List.generate(barCount, (i) {
            final wave = _isPlaying
                ? (math.sin(t * (1.2 + i * 0.4) + i) + 1.0) / 2.0
                : 0.15;
            final height = 4.0 + (wave * 12.0);
            return Container(
              margin: const EdgeInsets.only(right: 3.5),
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: _isPlaying
                    ? LauncherColors.accent.withValues(
                        alpha: (0.4 + wave * 0.6).clamp(0.0, 1.0),
                      )
                    : Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}
