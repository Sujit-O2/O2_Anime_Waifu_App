import 'package:anime_waifu/screens/chat/chat_home_page.dart'; // To access ChatHomePage
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:on_audio_query/on_audio_query.dart';

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key});

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage>
    with SingleTickerProviderStateMixin {
  final _service = MusicPlayerService();
  late AnimationController _rotateCtrl;
  bool _showList = false;
  int _selectedTab = 0; // 0: Songs, 1: Folders
  String? _openFolderName;
  List<SongModel>? _openFolderSongs;
  // A11Y-002: distinguishes "still loading the library" from "no music", so
  // the empty state can announce honestly instead of prematurely.
  bool _libraryLoading = true;
  bool _libraryFailed = false;

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _service.isPlaying.addListener(_onPlayState);
    unawaited(
      _service
          .init()
          .catchError((Object e, StackTrace st) {
            // e.g. missing media plugin — the library can never load.
            AppLogger.warn('MusicPlayerPage', 'Library load failed: $e', e, st);
            setState(() => _libraryFailed = true);
          })
          .whenComplete(() {
            if (!mounted) return;
            setState(() => _libraryLoading = false);
          }),
    );
  }

  void _onPlayState() {
    if (_service.isPlaying.value) {
      _rotateCtrl.repeat();
    } else {
      _rotateCtrl.stop();
    }
  }

  @override
  void dispose() {
    _rotateCtrl.dispose();
    _service.isPlaying.removeListener(_onPlayState);
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const ChatHomePage()),
            (r) => false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            // Animated gradient bg
            Positioned.fill(
              child: ValueListenableBuilder<SongModel?>(
                valueListenable: _service.currentSong,
                builder: (_, song, _) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF1a0038),
                          Color(0xFF0A0A0F),
                          Color(0xFF001a30),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Top bar ──────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 20,
                          ),
                          tooltip: 'Back',
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ChatHomePage(),
                                ),
                                (r) => false,
                              );
                            }
                          },
                        ),
                        Expanded(
                          child: Text(
                            'NOW PLAYING',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _showList
                                ? Icons.music_note_rounded
                                : Icons.queue_music_rounded,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 22,
                          ),
                          tooltip: _showList
                              ? 'Show player'
                              : 'Show music library',
                          onPressed: () =>
                              setState(() => _showList = !_showList),
                        ),
                      ],
                    ),
                  ),

                  if (_showList) ...[
                    // Tab Selector
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          _tabBtn('Songs', 0),
                          const SizedBox(width: 12),
                          _tabBtn('Folders', 1),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_showList)
                    (_selectedTab == 0
                        ? _buildSongList()
                        : (_openFolderName == null
                              ? _buildFolderList()
                              : _buildFolderSongsView()))
                  else
                    _buildPlayer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayer() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Album art (animated vinyl) — purely decorative; the song
            // title below already carries the announcement.
            ValueListenableBuilder<SongModel?>(
              valueListenable: _service.currentSong,
              builder: (_, song, _) {
                return ExcludeSemantics(
                  child: RotationTransition(
                  turns: _rotateCtrl,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purpleAccent.withValues(alpha: 0.5),
                          blurRadius: 50,
                          spreadRadius: 12,
                        ),
                        BoxShadow(
                          color: Colors.purpleAccent.withValues(alpha: 0.2),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: song != null
                          ? QueryArtworkWidget(
                              id: song.id,
                              type: ArtworkType.AUDIO,
                              nullArtworkWidget: _defaultArtwork(),
                              artworkBorder: BorderRadius.circular(999),
                              artworkWidth: 220,
                              artworkHeight: 220,
                              artworkFit: BoxFit.cover,
                            )
                          : _defaultArtwork(),
                    ),
                  ),
                ),
              );
            },
            ),

            // Title + Artist
            ValueListenableBuilder<SongModel?>(
              valueListenable: _service.currentSong,
              builder: (_, song, _) {
                return Column(
                  children: [
                    Text(
                      song?.title ?? 'No Song Selected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      song?.artist ?? 'Unknown Artist',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 14,
                      ),
                    ),
                  ],
                );
              },
            ),

            // Seek bar
            ValueListenableBuilder<Duration>(
              valueListenable: _service.position,
              builder: (_, pos, _) {
                return ValueListenableBuilder<Duration>(
                  valueListenable: _service.duration,
                  builder: (_, dur, _) {
                    final total = dur.inMilliseconds.toDouble();
                    final current = pos.inMilliseconds.toDouble().clamp(
                      0.0,
                      (total.isFinite && total > 0) ? total : 1.0,
                    );
                    return Column(
                      children: [
                        SliderTheme(
                          data: SliderThemeData(
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 14,
                            ),
                            activeTrackColor: Colors.purpleAccent,
                            inactiveTrackColor: Colors.white12,
                            thumbColor: Colors.white,
                            overlayColor: Colors.purpleAccent.withValues(
                              alpha: 0.2,
                            ),
                          ),
                          child: Slider(
                            value: current,
                            min: 0,
                            max: (total.isFinite && total > 0) ? total : 1,
                            onChanged: (v) => _service.seekTo(
                              Duration(milliseconds: v.toInt()),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _fmt(pos),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                _fmt(dur),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            // Controls
            ValueListenableBuilder<bool>(
              valueListenable: _service.isShuffle,
              builder: (_, shuffle, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _service.isRepeat,
                  builder: (_, repeat, _) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Shuffle
                        IconButton(
                          icon: Icon(
                            shuffle
                                ? Icons.shuffle_on_rounded
                                : Icons.shuffle_rounded,
                            color: shuffle
                                ? Colors.purpleAccent
                                : Colors.white.withValues(alpha: 0.38),
                            size: 24,
                          ),
                          tooltip: shuffle
                              ? 'Turn shuffle off'
                              : 'Turn shuffle on',
                          onPressed: _service.toggleShuffle,
                        ),
                        _ctrlBtnLabeled(
                          Icons.skip_previous_rounded,
                          36,
                          () => _service.skipPrevious(),
                          'Previous song',
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: _service.isPlaying,
                          builder:
                              (_, playing, _) => Semantics(
                                // A11Y: the big play/pause orb is a plain
                                // GestureDetector otherwise, so give it a
                                // button role and a state-aware label.
                                button: true,
                                excludeSemantics: true,
                                label: playing ? 'Pause' : 'Play',
                                child: GestureDetector(
                                  onTap: () => _service.playPause(),
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          tokens.tertiary,
                                          const Color(0xFF3498DB),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.purpleAccent
                                              .withValues(alpha: 0.5),
                                          blurRadius: 20,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 36,
                                    ),
                                  ),
                                ),
                              ),
                        ),
                        _ctrlBtnLabeled(
                          Icons.skip_next_rounded,
                          36,
                          () => _service.skipNext(),
                          'Next song',
                        ),
                        // Repeat
                        IconButton(
                          icon: Icon(
                            repeat
                                ? Icons.repeat_one_on_rounded
                                : Icons.repeat_rounded,
                            color: repeat
                                ? Colors.purpleAccent
                                : Colors.white.withValues(alpha: 0.38),
                            size: 24,
                          ),
                          tooltip: repeat
                              ? 'Turn repeat off'
                              : 'Turn repeat on',
                          onPressed: _service.toggleRepeat,
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSongList() {
    return Expanded(
      child: ValueListenableBuilder<List<SongModel>>(
        valueListenable: _service.songList,
        builder: (_, songs, _) {
          if (songs.isEmpty) {
            // A11Y-002: the empty state is announced once it settles —
            // no music found vs. the library failed to load.
            final emptyLabel = _libraryLoading
                ? 'Looking for music on your device'
                : _libraryFailed
                ? 'Could not load your music'
                : 'No music found on device';
            return Semantics(
              liveRegion: true,
              label: emptyLabel,
              excludeSemantics: true,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.music_off_rounded,
                        color: Colors.white.withValues(alpha: 0.24),
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      emptyLabel,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add some music files to your device',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.24),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final song = songs[i];
              return ValueListenableBuilder<SongModel?>(
                valueListenable: _service.currentSong,
                builder: (_, current, _) {
                  final isActive = current?.id == song.id;
                  return ListTile(
                    onTap: () {
                      _service.playSongAt(i);
                      setState(() => _showList = false);
                    },
                    leading: ExcludeSemantics(
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: QueryArtworkWidget(
                            id: song.id,
                            type: ArtworkType.AUDIO,
                            nullArtworkWidget: Container(
                              color: Colors.white10,
                              child: Icon(
                                Icons.music_note_rounded,
                                color: Colors.white.withValues(alpha: 0.30),
                                size: 24,
                              ),
                            ),
                            artworkFit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: isActive ? Colors.purpleAccent : Colors.white,
                        fontSize: 13,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      song.artist ?? 'Unknown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 11,
                      ),
                    ),
                    trailing: isActive
                        ? Semantics(
                            // A11Y: the pulsing equalizer is a visual
                            // "now playing" hint — give it an honest label.
                            label: 'Now playing',
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _service.isPlaying,
                              builder: (_, playing, _) => Icon(
                                playing
                                    ? Icons.equalizer_rounded
                                    : Icons.pause_rounded,
                                color: Colors.purpleAccent,
                                size: 20,
                              ),
                            ),
                          )
                        : null,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _defaultArtwork() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            tokens.tertiary,
            const Color(0xFF3498DB),
            const Color(0xFF1abc9c),
            tokens.tertiary,
          ],
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withValues(alpha: 0.30),
        size: 80,
      ),
    );
  }

  Widget _ctrlBtn(IconData icon, double size, VoidCallback onTap) {
    return IconButton(
      icon: Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: size),
      onPressed: onTap,
    );
  }

  Widget _ctrlBtnLabeled(
    IconData icon,
    double size,
    VoidCallback onTap,
    String tooltip,
  ) {
    return IconButton(
      icon: Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: size),
      tooltip: tooltip,
      onPressed: onTap,
    );
  }

  Widget _tabBtn(String label, int index) {
    final active = _selectedTab == index;
    // A11Y: tabs announce their active state.
    return Semantics(
      button: true,
      selected: active,
      excludeSemantics: true,
      label: '$label tab',
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedTab = index;
          _openFolderName = null;
          _openFolderSongs = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? Colors.purpleAccent
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? Colors.purpleAccent
                  : Colors.white.withValues(alpha: 0.1),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.outfit(
              color: active
                  ? Colors.black
                  : Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFolderList() {
    return Expanded(
      child: ValueListenableBuilder<Map<String, List<SongModel>>>(
        valueListenable: _service.folders,
        builder: (_, folders, _) {
          if (folders.isEmpty) {
            // A11Y-002: folders view settles to its own honest announcement.
            final emptyLabel = _libraryLoading
                ? 'Looking for music on your device'
                : _libraryFailed
                ? 'Could not load your music'
                : 'No folders found';
            return Semantics(
              liveRegion: true,
              label: emptyLabel,
              excludeSemantics: true,
              child: Center(
                child: Text(
                  emptyLabel,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
              ),
            );
          }
          final paths = folders.keys.toList()..sort();
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: paths.length,
            itemBuilder: (context, i) {
              final path = paths[i];
              final songs = folders[path]!;
              final folderName = path.split('/').last;
              return ListTile(
                onTap: () {
                  setState(() {
                    _openFolderName = folderName;
                    _openFolderSongs = songs;
                  });
                },
                leading: const ExcludeSemantics(
                  child: Icon(
                    Icons.folder_rounded,
                    color: Colors.amberAccent,
                    size: 28,
                  ),
                ),
                title: Text(
                  folderName,
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                ),
                subtitle: Text(
                  '${songs.length} songs',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                  ),
                ),
                trailing: ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.24),
                    size: 20,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFolderSongsView() {
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: 'Back to folders',
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _openFolderName = null;
                      _openFolderSongs = null;
                    }),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.purpleAccent,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _openFolderName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.purpleAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _openFolderSongs?.length ?? 0,
              itemBuilder: (context, i) {
                final song = _openFolderSongs![i];
                return ValueListenableBuilder<SongModel?>(
                  valueListenable: _service.currentSong,
                  builder: (_, current, _) {
                    final isActive = current?.id == song.id;
                    return ListTile(
                      onTap: () {
                        _service.playSongAt(i, playlist: _openFolderSongs);
                        setState(() => _showList = false);
                      },
                      leading: ExcludeSemantics(
                        child: Icon(
                          Icons.music_note_rounded,
                          color: Colors.white.withValues(alpha: 0.24),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: isActive ? Colors.purpleAccent : Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        song.artist ?? 'Unknown',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 11,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact mini-player bar — shown at the bottom of the chat when music is playing.
class MiniMusicPlayer extends StatelessWidget {
  final VoidCallback onTap;
  const MiniMusicPlayer({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final service = MusicPlayerService();
    return ValueListenableBuilder<bool>(
      valueListenable: service.isMiniPlayerVisible,
      builder: (_, isVisible, _) {
        if (!isVisible) return const SizedBox.shrink();

        return ValueListenableBuilder<SongModel?>(
          valueListenable: service.currentSong,
          builder: (_, song, _) {
            if (song == null) return const SizedBox.shrink();

            return ValueListenableBuilder<bool>(
              valueListenable: service.isMiniPlayerMinimized,
              builder: (_, isMinimized, _) {
                if (isMinimized) {
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      // A11Y: the minimized orb is icon-only — its label states
                      // the action, not the decoration.
                      button: true,
                      excludeSemantics: true,
                      label: 'Open music player',
                      child: GestureDetector(
                        onTap: service.toggleMinimize,
                        child: Container(
                          margin: const EdgeInsets.only(right: 12, bottom: 6),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2D1B69),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.purpleAccent.withValues(alpha: 0.5),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purpleAccent.withValues(alpha: 0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return Dismissible(
                  key: const Key('mini_music_player_dismiss'),
                  direction: DismissDirection.horizontal,
                  onDismissed: (_) => service.hideMiniPlayer(),
                  child: Semantics(
                    // A11Y: the whole bar is one button that opens the full
                    // player; the song title/artist texts stay announced.
                    button: true,
                    label: 'Open music player',
                    child: GestureDetector(
                      onTap: onTap,
                      child: Container(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2D1B69), Color(0xFF11113B)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.purpleAccent.withValues(alpha: 0.3),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purpleAccent.withValues(alpha: 0.2),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Artwork
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: QueryArtworkWidget(
                                id: song.id,
                                type: ArtworkType.AUDIO,
                                nullArtworkWidget: Container(
                                  color: tokens.tertiary,
                                  child: Icon(
                                    Icons.music_note_rounded,
                                    color: Colors.white.withValues(alpha: 0.54),
                                    size: 20,
                                  ),
                                ),
                                artworkFit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Title + Artist
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  song.artist ?? 'Unknown',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Controls
                          ValueListenableBuilder<bool>(
                            valueListenable: service.isPlaying,
                            builder: (_, playing, _) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.skip_previous_rounded,
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      size: 20,
                                    ),
                                    tooltip: 'Previous song',
                                    onPressed: service.skipPrevious,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: Icon(
                                      playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.purpleAccent,
                                      size: 26,
                                    ),
                                    tooltip: playing ? 'Pause' : 'Play',
                                    onPressed: service.playPause,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: Icon(
                                      Icons.skip_next_rounded,
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      size: 20,
                                    ),
                                    tooltip: 'Next song',
                                    onPressed: service.skipNext,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                      size: 24,
                                    ),
                                    tooltip: 'Minimize player',
                                    onPressed: service.toggleMinimize,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
