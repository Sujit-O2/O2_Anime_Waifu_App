import 'dart:async';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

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
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadApps() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final apps = await FlutterDeviceApps.listApps(
        // Include system apps too — Play Store, Settings, Camera, Clock etc.
        // are FLAG_SYSTEM but DO have launch intents, so they belong in the
        // drawer. onlyLaunchable still filters out services/providers.
        includeSystem: true,
        onlyLaunchable: true,
        includeIcons: true,
      );
      apps.sort((a, b) => (a.appName ?? '').toLowerCase().compareTo((b.appName ?? '').toLowerCase()));
      if (mounted) {
        setState(() {
          _allApps = apps;
          _filteredApps = apps;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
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
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _searchQuery = query.toLowerCase();
          if (_searchQuery.isEmpty) {
            _filteredApps = _allApps;
          } else {
            _filteredApps = _allApps
                .where((app) => (app.appName ?? '').toLowerCase().contains(_searchQuery))
                .toList();
          }
        });
      }
    });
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
                gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.04)]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: LauncherColors.secondary.withValues(alpha: 0.14), width: 0.9),
                boxShadow: [BoxShadow(color: LauncherColors.secondary.withValues(alpha: 0.08), blurRadius: 18, spreadRadius: -8)],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => widget.onClose != null ? widget.onClose!() : Navigator.of(context).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: LauncherColors.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: LauncherColors.secondary.withValues(alpha: 0.18), width: 0.8),
                      ),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white.withValues(alpha: 0.85), size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All Apps',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.2),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: LauncherColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: LauncherColors.secondary.withValues(alpha: 0.18)),
                    ),
                    child: Text('${_allApps.length}', style: GoogleFonts.orbitron(color: LauncherColors.secondary.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.w700)),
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
                gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.07), Colors.white.withValues(alpha: 0.04)]),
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

          // TODO(Issue #108): Extract _buildAppList() (38 lines) into its own widget for better readability and reuse.
          // App Grid
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: Colors.white.withValues(alpha: 0.5),
                      strokeWidth: 2,
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent.withValues(alpha: 0.7),
                              size: 44,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Failed to load apps',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                _error!,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadApps,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text('Retry',
                                  style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w700)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: LauncherColors.secondary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filteredApps.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  color: Colors.white.withValues(alpha: 0.25),
                                  size: 44,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No apps found',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Try a different search',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.3),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              final crossAxisCount = w < 340
                                  ? 3
                                  : w < 600
                                      ? 4
                                      : w < 900
                                          ? 5
                                          : 6;
                              return GridView.builder(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.85,
                                ),
                                itemCount: _filteredApps.length,
                                itemBuilder: (context, index) {
                                  final app = _filteredApps[index];
                                  return _AppTile(
                                    app: app,
                                    onTap: () => _launchApp(app),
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

  void _launchApp(AppInfo app) {
    HapticFeedback.lightImpact();
    final pkg = app.packageName;
    if (pkg != null) FlutterDeviceApps.openApp(pkg);
  }
}

class _AppTile extends StatelessWidget {
  final AppInfo app;
  final VoidCallback onTap;

  const _AppTile({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: app.iconBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          app.iconBytes!,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Text(
                        (app.appName ?? '').isNotEmpty
                            ? (app.appName ?? '')[0].toUpperCase()
                            : '?',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                app.appName ?? '',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 11,
                  height: 1.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
