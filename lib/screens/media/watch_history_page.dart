import 'dart:async' show unawaited;
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/anime_media/watch_history_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/config/app_themes.dart';

const String _tag = 'WatchHistory';

/// A history entry plus the pre-computed strings the search filter matches on.
///
/// S7: the filter used to call `toLowerCase()` on the query *and* on every
/// title on every keystroke, so a full history list re-allocated one
/// lower-cased copy of every title per rebuild. These are built once per data
/// load, leaving only string comparisons in the hot path.
class _HistoryRow {
  const _HistoryRow({
    required this.entry,
    required this.searchableTitle,
    required this.episodeLabel,
  });

  final WatchHistoryEntry entry;
  final String searchableTitle;
  final String episodeLabel;
}

class WatchHistoryPage extends StatefulWidget {
  const WatchHistoryPage({super.key});

  @override
  State<WatchHistoryPage> createState() => _WatchHistoryPageState();
}

class _WatchHistoryPageState extends State<WatchHistoryPage> {
  List<WatchHistoryEntry> _continueWatching = <WatchHistoryEntry>[];
  List<WatchHistoryEntry> _history = <WatchHistoryEntry>[];
  List<_HistoryRow> _rows = <_HistoryRow>[];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Telemetry must not break the page, nor surface an unhandled error when
    // the local DB is unavailable.
    unawaited(
      // TODO(Architecture): Migrate AppDB.instance to DI
AppDB.instance.recordUsage('watch_history').catchError((Object e) {
        AppLogger.debug(_tag, 'recordUsage failed: $e');
      }),
    );
    _load();
  }

  /// Single mounted guard per await boundary (S6): one before the state
  /// write, one on the error path — never two stacked checks in a row.
  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final List<WatchHistoryEntry> cw = await WatchHistoryService.getContinueWatching();
      final List<WatchHistoryEntry> hist = await WatchHistoryService.getHistory();
      if (!mounted) return;
      setState(() {
        _continueWatching = cw;
        _history = hist;
        _rows = hist
            .map((entry) => _HistoryRow(
                  entry: entry,
                  searchableTitle: entry.animeTitle.toLowerCase(),
                  episodeLabel: 'episode ${entry.episodeNumber}',
                ))
            .toList();
        _loading = false;
      });
    } catch (e, st) {
      AppLogger.warn(_tag, 'load failed: $e', e, st);
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<WatchHistoryEntry> get _filteredHistory {
    if (_searchQuery.isEmpty) {
      return _history;
    }
    final String query = _searchQuery.toLowerCase();
    return _rows
        .where((row) =>
            row.searchableTitle.contains(query) ||
            row.episodeLabel.contains(query))
        .map((row) => row.entry)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final AppDesignTokens tokens = Theme.of(context).extension<AppDesignTokens>() ?? const AppDesignTokens();
    final List<WatchHistoryEntry> filtered = _filteredHistory;
    return Scaffold(
      backgroundColor: const Color(0xFF09111A),
      body: WaifuBackground(
        opacity: 0.06,
        tint: const Color(0xFF08111A),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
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
                            // TODO(i18n):
                            'WATCH HISTORY',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          Text(
                            // TODO(i18n):
                            'Pick up exactly where you left off',
                            style: GoogleFonts.outfit(
                              color: Colors.cyanAccent.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_history.isNotEmpty)
                      IconButton(
                        onPressed: _showClearDialog,
                        icon: Icon(
                          Icons.delete_sweep_rounded,
                          color: Colors.white.withValues(alpha: 0.54),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: V2SearchBar(
                  // TODO(i18n):
                  hintText: 'Search by anime or episode...',
                  onChanged: (String value) =>
                      setState(() => _searchQuery = value.trim()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _StatCard(
                        // TODO(i18n):
                        label: 'Continue',
                        value: '${_continueWatching.length}',
                        color: Colors.cyanAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        // TODO(i18n):
                        label: 'History',
                        value: '${_history.length}',
                        color: tokens.glowColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        // TODO(i18n):
                        label: 'Tracked',
                        value: '${filtered.length}',
                        color: Colors.greenAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),

              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: Colors.cyanAccent),
                      )
                    : filtered.isEmpty
                        ? EmptyState(
                            icon: Icons.history_toggle_off_rounded,
                            // TODO(i18n):
                            title: _history.isEmpty
                                ? 'No watch history yet'
                                : 'No history matches your search',
                            // TODO(i18n):
                            subtitle: _history.isEmpty
                                ? 'Start watching anime and I will keep your progress ready for later.'
                                : 'Try a different title or clear the search.',
                            // TODO(i18n):
                            buttonText:
                                _history.isEmpty ? null : 'Clear Search',
                            onButtonPressed: _history.isEmpty
                                ? null
                                : () => setState(() => _searchQuery = ''),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: Colors.cyanAccent,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              children: <Widget>[
                                if (_continueWatching.isNotEmpty) ...<Widget>[
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 8),
                                    child: Text(
                                      // TODO(i18n):
                                      'Continue Watching',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height: 180,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _continueWatching.length,
                                      itemBuilder: (_, int i) => _ContinueCard(
                                        entry: _continueWatching[i],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                Padding(
                                  padding:
                                      const EdgeInsets.only(left: 4, bottom: 8),
                                  child: Text(
                                    // TODO(i18n):
                                    'All History',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                ...filtered
                                    .map((entry) => _HistoryTile(entry: entry)),
                              ],
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showClearDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141B24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          /* TODO(i18n) */ 'Clear history?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          /* TODO(i18n) */ 'This will remove your continue watching queue and history list.',
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.60)),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              /* TODO(i18n) */ 'Cancel',
              style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.54)),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              // S10: destructive confirm gets a web-aware warning haptic
              // (medium + light double tap) so it is felt, not just seen.
              unawaited(O2Haptics.warning());
              await WatchHistoryService.clearHistory();
              if (!mounted) return;
              showSuccessSnackbar(context, 'Watch history cleared');
              await _load();
            },
            child: Text(
              /* TODO(i18n) */ 'Clear',
              style: GoogleFonts.outfit(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({this.label, this.value, this.color});
  final String? label;
  final String? value;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(value!,
                style: GoogleFonts.outfit(
                    color: color ?? Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          if (label != null) ...[
            const SizedBox(height: 2),
            Text(label!,
                style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.entry});

  final WatchHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final watchedPercent = (entry.progress.clamp(0.0, 1.0) * 100).round();
    // S8: the whole card is announced as one node — "<title>, episode <n>"
    // plus the progress bar's own label (S9) folded in by MergeSemantics —
    // instead of three separate items (cover, title line, episode line,
    // progress bar). The two Text widgets are excluded because everything
    // they show is already part of that single label.
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: '${entry.animeTitle}, episode ${entry.episodeNumber}',
        child: Container(
          width: 132,
          margin: const EdgeInsets.only(right: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    entry.animeCoverUrl.isNotEmpty
                        ? AppCachedImage(
                            url: entry.animeCoverUrl,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          )
                        : Container(color: Colors.grey.shade900),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                        value: entry.progress,
                        backgroundColor: Colors.black54,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.cyanAccent),
                        minHeight: 4,
                        semanticsLabel: '$watchedPercent percent watched',
                      ),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(
                entry.animeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ExcludeSemantics(
              child: Text(
                /* TODO(i18n) */ 'Ep ${entry.episodeNumber} • ${entry.progressText}',
                style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.38), fontSize: 10),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final WatchHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final ago = DateTime.now().difference(entry.watchedAt);
    final timeAgo = ago.inMinutes < 60
        ? '${ago.inMinutes}m ago'
        : ago.inHours < 24
            ? '${ago.inHours}h ago'
            : '${ago.inDays}d ago';

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        tileColor: Colors.white.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: entry.animeCoverUrl.isNotEmpty
              ? AppCachedImage(
                  url: entry.animeCoverUrl,
                  width: 45,
                  height: 60,
                  fit: BoxFit.cover,
                )
              : Container(width: 45, height: 60, color: Colors.grey.shade900),
        ),
        title: Text(
          entry.animeTitle,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          /* TODO(i18n) */ 'Episode ${entry.episodeNumber} • ${entry.progressText}',
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.38), fontSize: 11),
        ),
        trailing: Text(
          timeAgo,
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.30), fontSize: 10),
        ),
      ),
    );
  }
}



