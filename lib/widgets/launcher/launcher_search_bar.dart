import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:anime_waifu/services/launcher/launcher_search_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// LauncherSearchBar — Full-screen search overlay with real-time results.
///
/// Covers the launcher home with a frosted glass search interface.
/// Shows apps, contacts, settings, and quick actions as results.
class LauncherSearchBar extends StatefulWidget {
  const LauncherSearchBar({super.key});

  static void show(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (_, _, _) => const LauncherSearchBar(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.05),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  State<LauncherSearchBar> createState() => _LauncherSearchBarState();
}

class _LauncherSearchBarState extends State<LauncherSearchBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<SearchResult> _results = [];
  bool _isSearching = false;
  Timer? _debounce;
  final Map<String, Uint8List?> _appIconCache = {};

  Future<Uint8List?> _getAppIcon(String packageName) async {
    if (_appIconCache.containsKey(packageName)) return _appIconCache[packageName];
    final icon = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getAppIcon(packageName);
    _appIconCache[packageName] = icon;
    return icon;
  }

  @override
  void initState() {
    super.initState();
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 150), () async {
      final results = await LauncherSearchService.instance.search(query);
      if (mounted) {
        setState(() {
          _results = results;
          _isSearching = false;
        });
      }
    });
  }

  void _onResultTap(SearchResult result) {
    HapticGate.run(HapticFeedback.lightImpact);
    Navigator.of(context).pop();

    switch (result.type) {
      case SearchResultType.app:
        if (result.packageName != null) {
          FlutterDeviceApps.openApp(result.packageName!);
        }
        break;
      case SearchResultType.contact:
        if (result.subtitle.isNotEmpty) {
          // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.makeCall(result.subtitle);
        }
        break;
      case SearchResultType.setting:
        _openSetting(result.title);
        break;
      case SearchResultType.action:
        _handleQuickAction(result.actionKey ?? '');
        break;
    }
  }

  void _openSetting(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('wifi')) {
      // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.android.settings');
    } else if (lower.contains('bluetooth')) {
      // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.android.settings');
    } else if (lower.contains('brightness')) {
      // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.android.settings');
    }
  }

  void _handleQuickAction(String key) {
    switch (key) {
      case 'flashlight':
        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.toggleFlashlight();
        break;
      case 'calculator':
        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.android.calculator2');
        break;
      case 'clock':
        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.google.android.deskclock');
        break;
      case 'calendar':
        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.google.android.calendar');
        break;
      case 'camera':
        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp('com.android.camera');
        break;
      case 'record':
        break;
      case 'qr_scan':
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 0.85),
        body: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Column(
            children: [
              SizedBox(height: topPadding + 12),

              // Search Input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: LauncherColors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Icon(
                        Icons.search_rounded,
                        color: LauncherColors.accent.withValues(alpha: 0.7),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          onChanged: _onQueryChanged,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search apps, contacts, settings...',
                            hintStyle: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 16,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_controller.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _controller.clear();
                            _onQueryChanged('');
                          },
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: 20,
                          ),
                        ),
                      const SizedBox(width: 12),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Search Results
              Expanded(
                child: _isSearching
                    ? Center(
                        child: CircularProgressIndicator(
                          color: LauncherColors.accent.withValues(alpha: 0.6),
                          strokeWidth: 2,
                        ),
                      )
                    : _results.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _results.length,
                            itemBuilder: (context, index) {
                              return _buildResultTile(_results[index]);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_rounded,
            color: Colors.white.withValues(alpha: 0.15),
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Start typing to search...',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultTile(SearchResult result) {
    final isApp = result.type == SearchResultType.app;

    IconData icon;
    Color iconColor;

    switch (result.type) {
      case SearchResultType.app:
        icon = Icons.apps_rounded;
        iconColor = LauncherColors.secondary;
        break;
      case SearchResultType.contact:
        icon = Icons.person_rounded;
        iconColor = LauncherColors.cyan;
        break;
      case SearchResultType.setting:
        icon = result.iconData ?? Icons.settings_rounded;
        iconColor = LauncherColors.gold;
        break;
      case SearchResultType.action:
        icon = result.iconData ?? Icons.flash_on_rounded;
        iconColor = LauncherColors.accent;
        break;
    }

    return GestureDetector(
      onTap: () => _onResultTap(result),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            if (isApp && result.packageName != null)
              FutureBuilder<Uint8List?>(
                future: _getAppIcon(result.packageName!),
                builder: (_, snap) {
                  if (snap.hasData && snap.data != null) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(snap.data!, width: 36, height: 36),
                    );
                  }
                  return _iconContainer(icon, iconColor);
                },
              )
            else
              _iconContainer(icon, iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.title,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    result.subtitle,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withValues(alpha: 0.2),
              size: 12,
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconContainer(IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }
}
