import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/manga_service.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'manga_reader_page.dart';

const String _tag = 'MangaDetail';
const String _kReadingListKey = 'manga_reading_list_v1';

/// Tag style metrics — shared by the tag [Wrap] and its extent calculation so
/// the pinned header (S15) reserves exactly the height the inline wrap used.
const double _kTagHPadding = 8;
const double _kTagVPadding = 3;
const double _kTagBorder = 1;
const double _kTagSpacing = 6;
const double _kTagRunSpacing = 6;
const double _kTagFontSize = 10;
const double _kTagsHInset = 16;
const double _kTagsBottomPad = 8;
const int _kMaxTags = 8;

/// Pure status → badge label mapping. Hoisted out of the widget so it is never
/// rebuilt (S13); the regex that strips the leading symbol is compiled once at
/// library scope.
final RegExp _kLeadingSymbolPrefix = RegExp(r'^[^A-Za-z]+');

String _statusLabelFor(String status) {
  switch (status) {
    case 'ongoing':
      return '● Ongoing';
    case 'completed':
      return '✓ Completed';
    case 'hiatus':
      return '⏸ Hiatus';
    default:
      return status;
  }
}

class MangaDetailPage extends StatefulWidget {
  final MangaItem manga;
  final MangaSource source;
  const MangaDetailPage({
    super.key,
    required this.manga,
    this.source = MangaSource.dex,
  });
  @override
  State<MangaDetailPage> createState() => _MangaDetailPageState();
}

class _MangaDetailPageState extends State<MangaDetailPage> {
  List<ChapterItem> _chapters = [];
  bool _loadingChapters = true;
  bool _inReadingList = false;
  bool _showFullDesc = false;

  /// S13: both label variants depend only on [MangaItem.status], so they are
  /// derived once per manga (and again only when the status actually changes)
  /// instead of running the switch plus the regex on every rebuild.
  late String _statusLabel;
  late String _statusPlainLabel;

  /// S12: last-resort store used when [PrefsCache] cannot be initialized at
  /// all (deep links, early boot, tests). Reading-list membership survives for
  /// the lifetime of the page instead of throwing.
  final List<String> _inMemoryReadingList = <String>[];

  /// S11: the hero backdrop is a dim colour wash, not something the user
  /// inspects — decoding it at a few dozen logical pixels keeps a full-bleed
  /// cover from costing a multi-megabyte texture.
  static const int _kBackdropDecodeWidth = 96;

  @override
  void initState() {
    super.initState();
    _recomputeStatus();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant MangaDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.manga.status != widget.manga.status) _recomputeStatus();
  }

  void _recomputeStatus() {
    final label = _statusLabelFor(widget.manga.status);
    _statusLabel = label;
    _statusPlainLabel = label.replaceFirst(_kLeadingSymbolPrefix, '').trim();
  }

  // ── Reading list (S12) ────────────────────────────────────────────────────

  /// Returns the stored reading list, initializing [PrefsCache] on first use
  /// and degrading to in-memory defaults (logged, never thrown) if even that
  /// fails.
  Future<List<String>> _readReadingList() async {
    try {
      return PrefsCache.instance.getStringList(_kReadingListKey) ??
          _inMemoryReadingList;
    } catch (error, stackTrace) {
      AppLogger.error('Error in manga_detail_page.dart', '', error, stackTrace);
      // PrefsCache not initialized — try to initialize it once.
      try {
        final prefs = await PrefsCache.ensureInitialized();
        return prefs.getStringList(_kReadingListKey) ?? _inMemoryReadingList;
      } catch (error, stackTrace) {
        AppLogger.warn(
          _tag,
          'prefs unavailable, using in-memory list: $error',
          error,
          stackTrace,
        );
        return _inMemoryReadingList;
      }
    }
  }

  Future<void> _writeReadingList(List<String> ids) async {
    try {
      await PrefsCache.instance.setStringList(_kReadingListKey, ids);
      return;
    } catch (error, stackTrace) {
      AppLogger.error('Error in manga_detail_page.dart', '', error, stackTrace);
      // Not initialized yet.
    }
    try {
      final prefs = await PrefsCache.ensureInitialized();
      await prefs.setStringList(_kReadingListKey, ids);
    } catch (error, stackTrace) {
      AppLogger.warn(
        _tag,
        'prefs write failed, list kept in memory: $error',
        error,
        stackTrace,
      );
      _inMemoryReadingList
        ..clear()
        ..addAll(ids);
    }
  }

  Future<void> _loadData() async {
    final list = await _readReadingList();
    final chapters = await MangaService.getChapters(
      widget.manga.id,
      source: widget.source,
    );
    chapters.sort((a, b) {
      final left = double.tryParse(a.chapter ?? '');
      final right = double.tryParse(b.chapter ?? '');
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    });
    if (mounted) {
      setState(() {
        _inReadingList = list.contains(widget.manga.id);
        _chapters = chapters;
        _loadingChapters = false;
      });
    }
  }

  Future<void> _toggleReadingList() async {
    final list = List<String>.from(await _readReadingList());
    if (_inReadingList) {
      list.remove(widget.manga.id);
    } else {
      list.add(widget.manga.id);
    }
    await _writeReadingList(list);
    if (!mounted) return;
    setState(() => _inReadingList = !_inReadingList);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _inReadingList
              ? '📚 Added to Reading List'
              : 'Removed from Reading List',
          style: GoogleFonts.outfit(),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Height the tag [Wrap] needs at the current width. Measured with the same
  /// text style and spacing the real wrap uses, so the pinned header's
  /// min/max extents are exact and the layout does not shift (S15).
  double _tagsExtent(BuildContext context, List<String> tags) {
    final items = tags.take(_kMaxTags).toList();
    if (items.isEmpty) return 0;
    final available = MediaQuery.sizeOf(context).width - _kTagsHInset * 2;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var rows = 1;
    var rowWidth = 0.0;
    var rowHeight = 0.0;
    for (final tag in items) {
      painter.text = TextSpan(
        text: tag,
        style: GoogleFonts.outfit(
          color: const Color(0xFFFFFFFF),
          fontSize: _kTagFontSize,
        ),
      );
      painter.layout();
      final w = painter.width + _kTagHPadding * 2 + _kTagBorder * 2;
      final h = painter.height + _kTagVPadding * 2 + _kTagBorder * 2;
      if (rowHeight < h) rowHeight = h;
      if (rowWidth > 0 && rowWidth + w > available) {
        rows++;
        rowWidth = w;
      } else {
        rowWidth += rowWidth > 0 ? w + _kTagSpacing : w;
      }
    }
    painter.dispose();
    // +1px of slack so the pinned header can never clip the last tag row if the
    // real font resolves slightly differently than the painter assumed.
    return rows * rowHeight +
        (rows - 1) * _kTagRunSpacing +
        _kTagsBottomPad +
        1;
  }

  @override
  Widget build(BuildContext context) {
    final manga = widget.manga;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(manga),
          SliverToBoxAdapter(child: _buildInfo(manga)),
          if (manga.tags.isNotEmpty)
            SliverPersistentHeader(
              pinned: true,
              delegate: _TagsHeaderDelegate(
                extent: _tagsExtent(context, manga.tags),
                tags: manga.tags.take(_kMaxTags).toList(),
                backgroundColor: theme.scaffoldBackgroundColor,
              ),
            ),
          SliverToBoxAdapter(child: _buildDescription(manga)),
          SliverToBoxAdapter(child: _buildChapterHeader()),
          _buildChapterList(),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(MangaItem manga) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new, color: colors.onSurface),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _inReadingList
                ? Icons.bookmark_rounded
                : Icons.bookmark_outline_rounded,
            color: _inReadingList ? colors.primary : tokens.textMuted,
          ),
          onPressed: _toggleReadingList,
          tooltip: _inReadingList
              ? 'Remove from Reading List'
              : 'Add to Reading List',
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Dimmed cover backdrop. S11: no ImageFiltered / no full-resolution
            // decode — the cover is decoded at [_kBackdropDecodeWidth] px and
            // upscaled (a few tens of KB), and the wash is derived from the
            // theme surface so it dims on dark themes and lightens on light
            // ones, keeping the same contrast for the app-bar chrome.
            if (manga.coverUrl != null)
              Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: manga.coverUrl!,
                    httpHeaders: MangaService.coverImageHeaders(widget.source),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    memCacheWidth: _kBackdropDecodeWidth,
                    fadeInDuration: const Duration(milliseconds: 250),
                    fadeInCurve: Curves.easeOut,
                    placeholder: (_, _) =>
                        ColoredBox(color: tokens.panelElevated),
                    errorWidget: (_, _, _) =>
                        ColoredBox(color: tokens.panelElevated),
                  ),
                  ColoredBox(color: colors.surface.withValues(alpha: 0.55)),
                ],
              )
            else
              Container(color: tokens.panelElevated),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, theme.scaffoldBackgroundColor],
                  stops: const [0.4, 1.0],
                ),
              ),
            ),
            // Cover card centered
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Hero(
                  tag: 'manga_cover_${manga.id}',
                  child: Container(
                    width: 130,
                    height: 190,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.outlineStrong),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.28),
                          blurRadius: 30,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: manga.coverUrl != null
                          // 2× the painted size, so the decode matches the
                          // layout instead of the source resolution.
                          ? CachedNetworkImage(
                              imageUrl: manga.coverUrl!,
                              httpHeaders: MangaService.coverImageHeaders(
                                widget.source,
                              ),
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              memCacheWidth: 260,
                              memCacheHeight: 380,
                              fadeInDuration: const Duration(milliseconds: 250),
                              fadeInCurve: Curves.easeOut,
                              placeholder: (_, _) => _placeholder(),
                              errorWidget: (_, _, _) => _placeholder(),
                            )
                          : _placeholder(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    color: context.appTokens.panelElevated,
    child: Center(
      child: Icon(
        Icons.menu_book_outlined,
        color: context.appTokens.textMuted,
        size: 48,
      ),
    ),
  );

  Widget _buildInfo(MangaItem manga) {
    final colors = Theme.of(context).colorScheme;
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            manga.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: colors.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            children: [
              _infoBadge(
                _statusLabel,
                _statusColor(manga.status),
                icon: Icons.circle,
              ),
              if (manga.year != null)
                _infoBadge('${manga.year}', tokens.textMuted),
              _infoBadge(manga.contentRating.toUpperCase(), colors.secondary),
            ],
          ),
          const SizedBox(height: 14),
          // Start Reading button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _chapters.isNotEmpty
                  ? () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MangaReaderPage(
                          chapter: _chapters.first,
                          mangaTitle: manga.title,
                          manga: manga,
                          source: widget.source,
                        ),
                      ),
                    )
                  : null,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: Text(
                'Start Reading',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: tokens.glassGradient,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.outline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _metaStat(
                    'Chapters',
                    _loadingChapters ? '...' : '${_chapters.length}',
                    Icons.menu_book_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metaStat(
                    'Status',
                    _statusPlainLabel,
                    Icons.bolt_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metaStat(
                    'Rating',
                    manga.contentRating.toUpperCase(),
                    Icons.verified_user_rounded,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// S16: one labelled node per stat ("Chapters: 120") instead of a bare
  /// icon + number pair that a screen reader announces as two nameless items.
  Widget _metaStat(String label, String value, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    final tokens = context.appTokens;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Icon(icon, color: colors.primary, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: colors.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBadge(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, color: color, size: 8),
          if (icon != null) const SizedBox(width: 4),
          Text(text, style: GoogleFonts.outfit(color: color, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildDescription(MangaItem manga) {
    final colors = Theme.of(context).colorScheme;
    final tokens = context.appTokens;
    final desc = manga.description;
    if (desc.isEmpty) return const SizedBox.shrink();
    final truncated = desc.length > 200;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: tokens.glassGradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tokens.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SYNOPSIS',
              style: GoogleFonts.outfit(
                color: colors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _showFullDesc || !truncated
                  ? desc
                  : '${desc.substring(0, 200)}...',
              style: GoogleFonts.outfit(
                color: tokens.textSoft,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            if (truncated)
              GestureDetector(
                onTap: () => setState(() => _showFullDesc = !_showFullDesc),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _showFullDesc ? 'Show less ▲' : 'Read more ▼',
                    style: GoogleFonts.outfit(
                      color: colors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterHeader() {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Row(
        children: [
          Text(
            'CHAPTERS',
            style: GoogleFonts.outfit(
              color: colors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(width: 8),
          if (!_loadingChapters)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_chapters.length}',
                style: GoogleFonts.outfit(
                  color: colors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChapterList() {
    final tokens = context.appTokens;
    if (_loadingChapters) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: CircularProgressIndicator(
              color: tokens.tertiary,
              strokeWidth: 2,
            ),
          ),
        ),
      );
    }
    if (_chapters.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No English chapters available',
              style: GoogleFonts.outfit(color: context.appTokens.textMuted),
            ),
          ),
        ),
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (ctx, i) => _ChapterTile(
          chapter: _chapters[i],
          mangaTitle: widget.manga.title,
          manga: widget.manga,
          source: widget.source,
          index: i,
        ),
        childCount: _chapters.length,
      ),
    );
  }

  /// S14: the status hue comes from the theme's colour scheme instead of the
  /// raw accent constants, which are near-neon and effectively unreadable on
  /// light surfaces. Roles keep the same meaning (accent for active, primary
  /// for finished, error for stalled, muted for unknown) and follow the
  /// brightness in both themes.
  Color _statusColor(String s) {
    final colors = Theme.of(context).colorScheme;
    switch (s) {
      case 'ongoing':
        return colors.tertiary;
      case 'completed':
        return colors.primary;
      case 'hiatus':
        return colors.error;
      default:
        return context.appTokens.textMuted;
    }
  }
}

/// S15: pins the tag strip under the app bar with a
/// [SliverPersistentHeaderDelegate]. minExtent == maxExtent == the measured
/// wrap height, so the pinned state has exactly the size the inline adapter
/// used to occupy (no collapse, no layout jump); the hairline is painted in
/// [BoxDecoration.foregroundDecoration] so it costs no layout height.
class _TagsHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TagsHeaderDelegate({
    required this.extent,
    required this.tags,
    required this.backgroundColor,
  });

  final double extent;
  final List<String> tags;
  final Color backgroundColor;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  bool shouldRebuild(covariant _TagsHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent ||
      oldDelegate.backgroundColor != backgroundColor ||
      !listEquals(oldDelegate.tags, tags);

  static Widget _tagChip(String tag, Color fill, Color text, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _kTagHPadding,
        vertical: _kTagVPadding,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Text(
        tag,
        style: GoogleFonts.outfit(color: text, fontSize: _kTagFontSize),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final tokens = context.appTokens;
    return Container(
      color: backgroundColor,
      foregroundDecoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: shrinkOffset > 0
                ? tokens.outlineStrong
                : const Color(0x00000000),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: tags
              .map(
                (tag) => _tagChip(
                  tag,
                  tokens.panel,
                  tokens.textMuted,
                  tokens.outline,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

// ── Chapter tile ──────────────────────────────────────────────────────────────
class _ChapterTile extends StatelessWidget {
  final ChapterItem chapter;
  final String mangaTitle;
  final MangaItem manga;
  final MangaSource source;
  final int index;
  const _ChapterTile({
    required this.chapter,
    required this.mangaTitle,
    required this.manga,
    required this.source,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tokens = context.appTokens;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MangaReaderPage(
            chapter: chapter,
            mangaTitle: mangaTitle,
            manga: manga,
            source: source,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: tokens.glassGradient,
          border: Border.all(color: tokens.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.12),
              ),
              child: Center(
                child: Text(
                  chapter.chapter ?? '?',
                  style: GoogleFonts.outfit(
                    color: colors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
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
                    chapter.displayTitle,
                    style: GoogleFonts.outfit(
                      color: colors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (chapter.publishedAt != null)
                    Text(
                      _formatDate(chapter.publishedAt!),
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            if (chapter.pageCount > 0)
              Text(
                '${chapter.pageCount}p',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inDays == 0) return 'Today';
      if (diff.inDays == 1) return 'Yesterday';
      if (diff.inDays < 30) return '${diff.inDays}d ago';
      if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
      return '${(diff.inDays / 365).floor()}y ago';
    } catch (error, stackTrace) {
      AppLogger.error('Error in manga_detail_page.dart', '', error, stackTrace);
      return '';
    }
  }
}
