import 'dart:async';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/screens/launcher/widgets/app_list_view.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/utils/app_logger.dart';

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
      apps.sort(
        (a, b) => (a.appName ?? '').toLowerCase().compareTo(
          (b.appName ?? '').toLowerCase(),
        ),
      );
      if (mounted) {
        setState(() {
          _allApps = apps;
          _filteredApps = apps;
          _isLoading = false;
          _error = null;
        });
      }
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
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _searchQuery = query.toLowerCase();
          if (_searchQuery.isEmpty) {
            _filteredApps = _allApps;
          } else {
            _filteredApps = _allApps
                .where(
                  (app) =>
                      (app.appName ?? '').toLowerCase().contains(_searchQuery),
                )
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
                    onTap: () => widget.onClose != null
                        ? widget.onClose!()
                        : Navigator.of(context).pop(),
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
