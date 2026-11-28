import 'dart:async';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/screens/launcher/widgets/app_list_view.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/launcher/launcher_search_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// App Drawer — displays all installed applications in a searchable grid.
/// Uses flutter_device_apps package directly for reliable app listing.
class AppDrawerPage extends StatefulWidget {
  final VoidCallback? onClose;
  const AppDrawerPage({super.key, this.onClose});

  @override
  State<AppDrawerPage> createState() => _AppDrawerPageState();
}

class _AppDrawerPageState extends State<AppDrawerPage> {
  List<AppInfo> _allApps = [];
  List<AppInfo> _filteredApps = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  // FEAT-OS-003: FTS5 index + category filter.
  static const _categories = ['All', 'Games', 'Media', 'Work', 'Social'];
  String _selectedCategory = 'All';
  Database? _ftsDb;
  bool _ftsReady = false;
  final Map<String, String> _appCategory = {};

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    _ftsDb?.close();
    super.dispose();
  }

  // ── FEAT-OS-003: category inference ──────────────────────────────────
  /// Infer a coarse category from package prefixes + label keywords.
  static String inferCategory(AppInfo app) {
    final pkg = (app.packageName ?? '').toLowerCase();
    final label = (app.appName ?? '').toLowerCase();
    bool hasPkg(List<String> keys) => keys.any(pkg.contains);
    bool hasLabel(List<String> keys) => keys.any(label.contains);
    if (hasPkg([
          '.game', '.games', 'gameloft', 'epicgames', 'steam', 'riotgames',
          'pubg', 'genshin', 'hoyoverse', 'supercell', 'king.com', 'mihoyo',
        ]) ||
        hasLabel(['game', 'games', 'play games'])) {
      return 'Games';
    }
    if (hasPkg([
          'youtube', 'spotify', 'netflix', 'vlc', 'music', 'video', 'gallery',
          'photos', 'camera', 'twitch', 'soundcloud', 'deezer', 'primevideo',
          'disney', 'hulu', 'podcast', 'radio', 'media',
        ]) ||
        hasLabel(['music', 'video', 'photos', 'camera', 'gallery', 'podcast'])) {
      return 'Media';
    }
    if (hasPkg([
          'gmail', 'mail', 'drive', 'docs', 'sheets', 'slides', 'calendar',
          'slack', 'zoom', 'teams', 'notion', 'office', 'keep', 'todo',
          'tasks', 'meet', 'hangouts', 'outlook', 'yahoo.mail',
        ]) ||
        hasLabel(['mail', 'calendar', 'drive', 'docs', 'notes', 'tasks', 'meet'])) {
      return 'Work';
    }
    if (hasPkg([
          'facebook', 'instagram', 'whatsapp', 'telegram', 'twitter',
          'discord', 'reddit', 'snapchat', 'tiktok', 'messenger', 'viber',
          'line', 'wechat', 'signal', 'skype', 'linkedin',
        ]) ||
        hasLabel(['chat', 'messenger', 'social'])) {
      return 'Social';
    }
    return 'Other';
  }

  // ── FEAT-OS-003: FTS5 index ──────────────────────────────────────────
  Future<void> _initFts() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = p.join(dbPath, 'app_drawer_fts.db');
      try {
        _ftsDb = await openDatabase(
          path,
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE VIRTUAL TABLE app_search USING fts5(
                label, package_name, category
              )
            ''');
          },
        );
        _ftsReady = true;
      } catch (_) {
        // FTS5 unavailable on some OEM SQLite builds — regular table fallback.
        _ftsDb = await openDatabase(
          path,
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE app_search (
                label TEXT, package_name TEXT, category TEXT
              )
            ''');
          },
        );
        _ftsReady = false;
      }
    } catch (e) {
      AppLogger.warn('AppDrawer', 'FTS init failed, using in-memory filter: $e');
      _ftsDb = null;
      _ftsReady = false;
    }
  }

  Future<void> _rebuildFtsIndex(List<AppInfo> apps) async {
    final db = _ftsDb;
    if (db == null) return;
    try {
      final batch = db.batch();
      batch.delete('app_search');
      for (final app in apps) {
        final pkg = app.packageName ?? '';
        if (pkg.isEmpty) continue;
        batch.insert('app_search', {
          'label': app.appName ?? '',
          'package_name': pkg,
          'category': _appCategory[pkg] ?? 'Other',
        });
      }
      await batch.commit(noResult: true);
    } catch (e) {
      AppLogger.warn('AppDrawer', 'FTS reindex failed: $e');
    }
  }

  /// FTS5 MATCH with prefix search; falls back to LIKE/in-memory on failure.
  Future<List<AppInfo>> _ftsSearch(String query) async {
    final tokens = query
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return _allApps;
    final db = _ftsDb;
    if (db != null && _ftsReady) {
      try {
        final ftsQuery = tokens.map((t) => '"$t"*').join(' OR ');
        final rows = await db.query(
          'app_search',
          columns: ['package_name'],
          where: 'app_search MATCH ?',
          whereArgs: [ftsQuery],
        );
        final pkgs = rows.map((r) => r['package_name'] as String).toSet();
        return _allApps.where((a) => pkgs.contains(a.packageName)).toList();
      } catch (e) {
        AppLogger.warn('AppDrawer', 'FTS MATCH failed, LIKE fallback: $e');
      }
    }
    // Fallback: substring match on label + package.
    final q = query.toLowerCase();
    return _allApps
        .where(
          (app) =>
              (app.appName ?? '').toLowerCase().contains(q) ||
              (app.packageName ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> _applyFilters() async {
    var result = _searchQuery.isEmpty
        ? _allApps
        : await _ftsSearch(_searchQuery);
    if (_selectedCategory != 'All') {
      result = result
          .where((a) => (_appCategory[a.packageName] ?? 'Other') == _selectedCategory)
          .toList();
    }
    if (mounted) {
      setState(() => _filteredApps = result);
    }
  }

  List<AppInfo> _sortedApps(Iterable<AppInfo> apps) {
    final sorted = apps.toList();
    sorted.sort(
      (a, b) => (a.appName ?? '').toLowerCase().compareTo(
        (b.appName ?? '').toLowerCase(),
      ),
    );
    return sorted;
  }

  void _cacheCategories(Iterable<AppInfo> apps) {
    for (final app in apps) {
      final pkg = app.packageName ?? '';
      if (pkg.isNotEmpty) _appCategory[pkg] = inferCategory(app);
    }
  }

  Future<void> _loadApps() async {
    final cached = LauncherSearchService.instance.cachedApps;
    if (cached.isNotEmpty) {
      final cachedApps = _sortedApps(cached);
      _cacheCategories(cachedApps);
      if (mounted) {
        setState(() {
          _allApps = cachedApps;
          _filteredApps = cachedApps;
          _isLoading = false;
          _error = null;
        });
      }
    } else if (mounted) {
      setState(() => _error = null);
    }

    try {
      await LauncherSearchService.instance.preloadApps();
      var loaded = LauncherSearchService.instance.cachedApps;
      if (loaded.isEmpty) {
        loaded = await FlutterDeviceApps.listApps(
          includeSystem: true,
          onlyLaunchable: true,
          includeIcons: false,
        );
      }
      final apps = _sortedApps(loaded);
      _cacheCategories(apps);
      if (mounted) {
        setState(() {
          _allApps = apps;
          if (_searchQuery.isEmpty && _selectedCategory == 'All') {
            _filteredApps = apps;
          }
          _isLoading = false;
          _error = null;
        });
        await _applyFilters();
      }
      await _initFts();
      await _rebuildFtsIndex(apps);
    } catch (e, st) {
      AppLogger.error('AppDrawerPage._loadApps', '', e, st);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _filterApps(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 200), () async {
      if (mounted) {
        setState(() => _searchQuery = query.toLowerCase());
        await _applyFilters();
      }
    });
  }

  void _selectCategory(String category) {
    setState(() => _selectedCategory = category);
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: LauncherColors.surfaceDark,
      body: Column(
        children: [
          // BEAST Header — glass pill
          Padding(
            padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.white.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: LauncherColors.secondary.withValues(alpha: 0.14),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.secondary.withValues(alpha: 0.08),
                    blurRadius: 18,
                    spreadRadius: -8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      final onClose = widget.onClose;
                      if (onClose != null) {
                        onClose();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: LauncherColors.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: LauncherColors.secondary.withValues(
                            alpha: 0.18,
                          ),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white.withValues(alpha: 0.85),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All Apps',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: LauncherColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: LauncherColors.secondary.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      '${_allApps.length}',
                      style: GoogleFonts.orbitron(
                        color: LauncherColors.secondary.withValues(alpha: 0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // BEAST Search — liquid glass pill
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.07),
                    Colors.white.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: LauncherColors.secondary.withValues(alpha: 0.14),
                  width: 0.9,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  Icon(
                    Icons.search_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _filterApps,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search apps...',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _filterApps('');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.4),
                        size: 18,
                      ),
                    ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // FEAT-OS-003: category chips
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final selected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => _selectCategory(cat),
                  labelStyle: GoogleFonts.outfit(
                    color: selected ? Colors.black : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedColor: LauncherColors.secondary,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  side: BorderSide(
                    color: LauncherColors.secondary.withValues(alpha: 0.3),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // App Grid — extracted to AppListView for scroll performance (A4).
          Expanded(
            child: AppListView(
              isLoading: _isLoading,
              error: _error,
              apps: _filteredApps,
              onRetry: _loadApps,
              onAppTap: _launchApp,
            ),
          ),
        ],
      ),
    );
  }

  void _launchApp(AppInfo app) {
    HapticGate.run(HapticFeedback.lightImpact);
    final pkg = app.packageName;
    if (pkg != null) FlutterDeviceApps.openApp(pkg);
  }
}
