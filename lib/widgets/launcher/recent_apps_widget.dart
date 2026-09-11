import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'launcher_widget_spacing.dart';

class RecentAppsWidget extends StatefulWidget {
  const RecentAppsWidget({super.key});

  @override
  State<RecentAppsWidget> createState() => _RecentAppsWidgetState();
}

class _RecentAppsWidgetState extends State<RecentAppsWidget>
    with WidgetsBindingObserver {
  final List<_RecentApp> _recentApps = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadRecentApps();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadRecentApps();
  }

  Future<void> _loadRecentApps() async {
    _loaded = false;
    try {
      final real = await AndroidBridge.instance.getRecentApps(limit: 4);
      if (real.isNotEmpty) {
        _setApps(real
            .map((a) => _RecentApp(name: a.name, packageName: a.packageName))
            .toList());
        return;
      }
    } catch (_) {}

    try {
      final tracked =
          await LauncherMemoryService.instance.getRecentApps(limit: 4);
      if (tracked.isNotEmpty) {
        _setApps(tracked
            .map((a) => _RecentApp(
                  name: a['app_name'] ?? a['name'] ?? 'App',
                  packageName: a['package_name'] ?? a['packageName'] ?? '',
                ))
            .toList());
        return;
      }
    } catch (_) {}

    _setApps([]);
  }

  void _setApps(List<_RecentApp> apps) {
    if (!mounted) return;
    setState(() {
      _recentApps
        ..clear()
        ..addAll(apps);
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RECENT APPS',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: LauncherWidgetSpacing.fontSmall,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
        if (!_loaded)
          const SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (_recentApps.isEmpty)
          SizedBox(
            height: 64,
            child: Center(
              child: Text(
                'No recent apps yet',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.25),
                  fontSize: LauncherWidgetSpacing.fontMedium,
                ),
              ),
            ),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _recentApps.take(4).map((app) {
              return _RecentAppIcon(
                name: app.name,
                packageName: app.packageName,
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _RecentApp {
  final String name;
  final String packageName;
  const _RecentApp({required this.name, required this.packageName});
}

class _RecentAppIcon extends StatelessWidget {
  final String name;
  final String packageName;

  const _RecentAppIcon({required this.name, required this.packageName});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        LauncherMemoryService.instance.recordAppOpen(packageName, name);
        AndroidBridge.instance.openApp(packageName);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(name: name, packageName: packageName, size: 48),
          const SizedBox(height: LauncherWidgetSpacing.small),
          SizedBox(
            width: 56,
            child: Text(
              name,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: LauncherWidgetSpacing.fontSmall,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
