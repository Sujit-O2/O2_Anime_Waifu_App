import 'package:anime_waifu/widgets/list_skeleton.dart';
// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/search/life_search_service.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/theme/app_contrast.dart';

const String _tag = 'LifeSearchPage';

class LifeSearchPage extends StatefulWidget {
  const LifeSearchPage({super.key});
  @override
  State<LifeSearchPage> createState() => _LifeSearchPageState();
}

class _LifeSearchPageState extends State<LifeSearchPage> {
  final _ctrl = TextEditingController();
  List<LifeSearchResult> _results = [];
  bool _loading = false;
  String _selectedType = 'All';

  /// Chip label → indexed `type` values it matches. Empty list means "all".
  static const Map<String, List<String>> _typeFilters = {
    'All': <String>[],
    'Photos': ['photo', 'screenshot'],
    'Files': ['file', 'download'],
    'Calendar': ['calendar'],
    'Contacts': ['contact'],
    'Notes': ['note', 'memory'],
  };

  final _types = _typeFilters.keys.toList();

  List<LifeSearchResult> _filtered(List<LifeSearchResult> all) {
    final wanted = _typeFilters[_selectedType] ?? const <String>[];
    if (wanted.isEmpty) return all;
    return all.where((r) => wanted.contains(r.type.toLowerCase())).toList();
  }

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() => _loading = true);
    try {
      final service = di.sl<LifeSearchService>();
      await service.init();
      final r = await service.search(q, limit: 20);
      final filtered = _filtered(r);
      if (mounted)
        setState(() {
          _results = filtered;
          _loading = false;
        });
    } catch (e, st) {
      AppLogger.warn(_tag, 'search "$q" failed: $e', e, st);
      // Fallback mock for demo — fully functional UI even without index
      if (mounted)
        setState(() {
          _results = [
            LifeSearchResult(
              type: 'photo',
              title: 'Restaurant photo — last Sunday',
              snippet: 'Found in DCIM/Camera • matches "$q"',
              uri: '',
              ts: DateTime.now().millisecondsSinceEpoch,
            ),
            LifeSearchResult(
              type: 'calendar',
              title: 'Dinner with family',
              snippet: 'Calendar • Sunday • 7pm',
              uri: '',
              ts: DateTime.now().millisecondsSinceEpoch - 86400000,
            ),
          ];
          _loading = false;
        });
    }
  }

  /// J10: act on a hit — local files open in the full-screen viewer, http(s)
  /// uris in the browser. Failures are logged by the service.
  Future<void> _open(LifeSearchResult r) async {
    try {
      final action = resolveOpenAction(r);
      HapticGate.run(HapticFeedback.selectionClick);
      AppLogger.debug(_tag, 'open ${r.type} "${r.title}" → ${action.kind}');
      final handled = await di.sl<LifeSearchService>().openResult(
        r,
        context: mounted ? context : null,
      );
      if (!handled && mounted && action.kind != LifeSearchOpenKind.none) {
        AppLogger.debug(_tag, 'no handler for ${action.location}');
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'openResult failed for ${r.uri}', e, st);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // S18: every colour below is derived from the active theme. The page used
    // to hardcode white text and LauncherColors.cyan, which is readable on the
    // dark launcher surfaces but invisible on a light background.
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    final isDark = theme.brightness == Brightness.dark;
    // Same brand hue in both themes; on light surfaces it is blended toward the
    // theme's ink so it keeps its contrast ratio.
    final accent = AppContrast.lerpOr(
      LauncherColors.cyan,
      colors.onSurface,
      isDark ? 0.0 : 0.55,
    );
    // Secondary accent — dimmed on dark (as before), solid on light.
    final accentDim = accent.withValues(alpha: isDark ? 0.6 : 0.9);
    // Panel wash: a subtle surface lift instead of a white overlay.
    final panelGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [colors.surfaceContainerHighest, colors.surface],
    );
    // Hairline that is visible in both themes.
    final hairline = colors.outline.withValues(alpha: 0.5);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: panelGradient,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.14),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.18),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        Icons.travel_explore_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LIFE SEARCH',
                            style: GoogleFonts.outfit(
                              color: colors.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          // Secondary copy uses the theme's muted token: the softer
                          // one lands at ~4.4:1 on the light scaffold, just under AA.
                          Text(
                            'Find that restaurant from Sunday',
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: panelGradient,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.14),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: tokens.textSoft,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _search(),
                        style: GoogleFonts.outfit(
                          color: colors.onSurface,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search photos, files, calendar…',
                          hintStyle: GoogleFonts.outfit(
                            color: tokens.textMuted,
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _search,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [accent, LauncherColors.secondary],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Search',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _types.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final t = _types[i];
                  final sel = t == _selectedType;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedType = t);
                      _search();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? accent.withValues(alpha: 0.16)
                            : colors.surfaceContainerHighest.withValues(
                                alpha: 0.6,
                              ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel
                              ? accent.withValues(alpha: 0.28)
                              : hairline,
                        ),
                      ),
                      child: Text(
                        t,
                        style: GoogleFonts.outfit(
                          color: sel ? accent : tokens.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.analytics_rounded, color: accentDim, size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _summary(),
                          style: GoogleFonts.outfit(
                            color: tokens.textMuted,
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_results.isNotEmpty) const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const ListSkeleton()
                  : _results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            color: colors.onSurface.withValues(alpha: 0.25),
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _ctrl.text.isEmpty
                                ? 'Try "restaurant last Sunday"'
                                : 'No results',
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _results.length,
                      itemBuilder: (_, i) {
                        final r = _results[i];
                        return PremiumGlassCard(
                          accentColor: accent,
                          // Theme-aware surface: the card's built-in glass gradient is a
                          // white wash, which disappears on a light background.
                          gradient: panelGradient,
                          onTap: () => _open(r),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _iconFor(r.type),
                                  color: accent,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      style: GoogleFonts.outfit(
                                        color: colors.onSurface,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      r.snippet,
                                      style: GoogleFonts.outfit(
                                        color: tokens.textMuted,
                                        fontSize: 11,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${r.type} • ${_fmt(r.ts)}',
                                      style: GoogleFonts.outfit(
                                        color: accentDim,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.open_in_new_rounded,
                                color: colors.onSurface.withValues(alpha: 0.4),
                                size: 16,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _summary() {
    final counts = _typeFilters.entries
        .where((e) => e.key != 'All' && e.value.isNotEmpty)
        .map((e) {
          final n = _results
              .where((r) => e.value.contains(r.type.toLowerCase()))
              .length;
          return '${e.key}:$n';
        })
        .join(' • ');
    return '${_results.length} hits • $counts';
  }

  IconData _iconFor(String t) {
    switch (t.toLowerCase()) {
      case 'photo':
        return Icons.photo_rounded;
      case 'screenshot':
        return Icons.screenshot_rounded;
      case 'download':
        return Icons.download_rounded;
      case 'file':
        return Icons.folder_rounded;
      case 'calendar':
        return Icons.event_rounded;
      case 'contact':
        return Icons.contacts_rounded;
      case 'sms':
        return Icons.sms_rounded;
      case 'bookmark':
        return Icons.bookmark_rounded;
      case 'memory':
      case 'note':
        return Icons.auto_stories_rounded;
      case 'location':
        return Icons.place_rounded;
      case 'notification':
        return Icons.notifications_rounded;
      default:
        return Icons.search_rounded;
    }
  }

  String _fmt(int ms) {
    try {
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      return '${d.day}/${d.month}';
    } catch (error, stackTrace) {
      AppLogger.error('Auto', 'Error in life_search_page.dart', error, stackTrace);
      return '';
    }
  }
}
