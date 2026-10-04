import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class CollaborativePlaylistPage extends StatefulWidget {
  const CollaborativePlaylistPage({super.key});
  @override
  State<CollaborativePlaylistPage> createState() =>
      _CollaborativePlaylistPageState();
}

class _CollaborativePlaylistPageState extends State<CollaborativePlaylistPage>
    with SingleTickerProviderStateMixin {
  final _songCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  List<Map<String, dynamic>> _songs = [];
  String _sortBy = 'recent';
  late AnimationController _listAnimCtrl;

  static final _playlistThemes = [
    <String, dynamic>{'name': 'Romance', 'emoji': '💕', 'color': 0xFFFF0057},
    <String, dynamic>{'name': 'Chill', 'emoji': '🌊', 'color': 0xFF2196F3},
    <String, dynamic>{'name': 'Hype', 'emoji': '🔥', 'color': 0xFFFF6D00},
    <String, dynamic>{'name': 'Sad', 'emoji': '😢', 'color': 0xFF9C27B0},
    <String, dynamic>{'name': 'Workout', 'emoji': '💪', 'color': 0xFF4CAF50},
    <String, dynamic>{'name': 'Study', 'emoji': '📚', 'color': 0xFFFFEB3B},
  ];

  @override
  void initState() {
    super.initState();
    _listAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _loadSongs();
  }

  @override
  void dispose() {
    _songCtrl.dispose();
    _artistCtrl.dispose();
    _listAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('collab_playlist') ?? '[]';
    try {
      final decoded = jsonDecode(raw) as List;
      _songs = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e, st) {
      AppLogger.error(
        'Error in lib/screens/social/collaborative_playlist_page.dart',
        '',
        e,
        st,
      );
      AppLogger.debug('Auto', '[Playlist] _loadSongs decode failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveSongs() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('collab_playlist', jsonEncode(_songs));
  }

  void _addSong() {
    if (_songCtrl.text.trim().isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _songs.insert(0, {
        'title': _songCtrl.text.trim(),
        'artist': _artistCtrl.text.trim().isEmpty
            ? 'Unknown'
            : _artistCtrl.text.trim(),
        'addedBy': 'You',
        'likes': 0,
        'time': DateTime.now().millisecondsSinceEpoch,
        'liked': false,
      });
    });
    _songCtrl.clear();
    _artistCtrl.clear();
    _saveSongs();
  }

  void _likeSong(int idx) {
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() {
      final song = _songs[idx];
      song['liked'] = !(song['liked'] as bool);
      song['likes'] = (song['likes'] as int) + (song['liked'] as bool ? 1 : -1);
    });
    _saveSongs();
  }

  void _removeSong(int idx) {
    setState(() => _songs.removeAt(idx));
    _saveSongs();
  }

  List<Map<String, dynamic>> get _sortedSongs {
    final sorted = [..._songs];
    if (_sortBy == 'likes') {
      sorted.sort((a, b) => (b['likes'] as int).compareTo(a['likes'] as int));
    } else if (_sortBy == 'alpha') {
      sorted.sort(
        (a, b) => (a['title'] as String).compareTo(b['title'] as String),
      );
    }
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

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
              _buildThemeBar(tokens),
              _buildAddSong(tokens, theme),
              _buildSortBar(tokens, theme),
              Expanded(child: _buildSongList(tokens)),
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
          Icon(Icons.queue_music, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Collaborative Playlist',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            '${_songs.length} songs',
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeBar(AppDesignTokens tokens) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _playlistThemes.length,
        itemBuilder: (_, i) {
          final t = _playlistThemes[i];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Color(t['color'] as int).withValues(alpha: 0.15),
              border: Border.all(
                color: Color(t['color'] as int).withValues(alpha: 0.4),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(t['color'] as int).withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t['emoji'] as String,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(width: 6),
                Text(
                  t['name'] as String,
                  style: GoogleFonts.outfit(
                    color: Color(t['color'] as int),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddSong(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _songCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Song title',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                filled: true,
                fillColor: tokens.panelElevated,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _artistCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Artist',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                filled: true,
                fillColor: tokens.panelElevated,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _addSong,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortBar(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: ['recent', 'likes', 'alpha'].map((s) {
          final selected = _sortBy == s;
          final labels = {
            'recent': 'Recent',
            'likes': 'Most Liked',
            'alpha': 'A-Z',
          };
          return GestureDetector(
            onTap: () => setState(() => _sortBy = s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : null,
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : tokens.outline,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                labels[s]!,
                style: GoogleFonts.outfit(
                  color: selected
                      ? theme.colorScheme.primary
                      : tokens.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSongList(AppDesignTokens tokens) {
    if (_sortedSongs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.music_off, size: 48, color: tokens.textMuted),
            const SizedBox(height: 8),
            Text(
              'No songs yet',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 14),
            ),
            Text(
              'Add songs to build your playlist!',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return AnimatedBuilder(
      animation: _listAnimCtrl,
      builder: (_, _) {
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _sortedSongs.length,
          itemBuilder: (_, i) {
            final song = _sortedSongs[i];
            final staggerDelay = (i / _sortedSongs.length).clamp(0.0, 0.7);
            final itemProgress = (_listAnimCtrl.value - staggerDelay).clamp(
              0.0,
              1.0,
            );
            final slideOffset =
                (1 - Curves.easeOutCubic.transform(itemProgress)) * 30;

            return Transform.translate(
              offset: Offset(0, slideOffset),
              child: Opacity(
                opacity: itemProgress,
                child: Dismissible(
                  key: Key('${song['time']}'),
                  onDismissed: (_) => _removeSong(i),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.2),
                    ),
                    child: Icon(
                      Icons.delete,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  child: GlassCard(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: tokens.panelMuted,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: GoogleFonts.outfit(
                                color: tokens.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song['title'] ?? '',
                                style: GoogleFonts.outfit(
                                  color: tokens.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${song['artist']} • by ${song['addedBy']}',
                                style: GoogleFonts.outfit(
                                  color: tokens.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _likeSong(i),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                (song['liked'] as bool)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: (song['liked'] as bool)
                                    ? Theme.of(context).colorScheme.primary
                                    : tokens.textMuted,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${song['likes']}',
                                style: GoogleFonts.outfit(
                                  color: tokens.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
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
  }
}
