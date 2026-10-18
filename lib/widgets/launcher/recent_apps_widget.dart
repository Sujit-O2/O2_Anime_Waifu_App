import 'dart:async';

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class RecentAppsWidget extends StatefulWidget {
  const RecentAppsWidget({super.key});

  @override
  State<RecentAppsWidget> createState() => _RecentAppsWidgetState();
}

class _RecentAppsWidgetState extends State<RecentAppsWidget>
    with WidgetsBindingObserver {
  final List<_RecentApp> _recentApps = [];
  Map<String, int> _usageMsByPackage = const {};
  bool _loaded = false;
  bool _hasUsagePermission = false;
  Timer? _refreshTimer;

  /// Minimum accessible tap target (Material accessibility guideline).
  static const double _minTapTarget = 48;

  /// Maximum number of app tiles rendered in the row.
  static const int _maxTiles = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadRecentApps());
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(_loadRecentApps()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_loadRecentApps());
  }

  Future<void> _loadRecentApps() async {
    _loaded = false;
    try {
      _hasUsagePermission = await AndroidBridge.instance.hasUsageAccess();
      if (!_hasUsagePermission) {
        _usageMsByPackage = const {};
        _setApps(const <_RecentApp>[]);
        return;
      }
      final usage = await AndroidBridge.instance.getUsageStats();
      _usageMsByPackage = {
        for (final app in usage.apps) app.packageName: app.ms,
      };
      final List<RecentAppInfo> real = await AndroidBridge.instance
          .getRecentApps(limit: _maxTiles);
      if (real.isNotEmpty) {
        _setApps(
          real
              .map(
                (RecentAppInfo a) =>
                    _RecentApp(name: a.name, packageName: a.packageName),
              )
              .toList(),
        );
        return;
      }
    } catch (e, st) {
      AppLogger.error(
        'RecentAppsWidget',
        'platform recent-apps lookup failed',
        e,
        st,
      );
    }

    _setApps(const <_RecentApp>[]);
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
    return PremiumGlassCard(
      accentColor: LauncherColors.secondary,
      onTap: () => unawaited(_loadRecentApps()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: GlassCardHeader(
                  title: 'Recent Apps',
                  icon: Icons.apps_rounded,
                  accentColor: LauncherColors.secondary,
                ),
              ),
              // Decorative only — the whole card is the refresh button.
              ExcludeSemantics(
                child: Icon(
                  Icons.refresh_rounded,
                  size: LauncherWidgetSpacing.iconSmall,
                  color: LauncherColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (!_loaded)
            const SizedBox(
              height: _minTapTarget + LauncherWidgetSpacing.large,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_recentApps.isEmpty && _hasUsagePermission)
            SizedBox(
              height: _minTapTarget + LauncherWidgetSpacing.large,
              child: Center(
                child: Text(
                  'No recent apps available',
                  style: GoogleFonts.outfit(
                    color: LauncherColors.textSecondary,
                    fontSize: LauncherWidgetSpacing.fontMedium,
                  ),
                ),
              ),
            )
          else if (_recentApps.isEmpty)
            Column(
              children: [
                Text(
                  'Allow Usage Access to show opened apps and time used.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: LauncherColors.textSecondary,
                    fontSize: LauncherWidgetSpacing.fontSmall,
                  ),
                ),
                const SizedBox(height: LauncherWidgetSpacing.small),
                TextButton.icon(
                  onPressed: AndroidBridge.instance.openUsageAccessSettings,
                  icon: const Icon(Icons.security_rounded, size: 16),
                  label: const Text('Grant Usage Access'),
                  style: TextButton.styleFrom(
                    foregroundColor: LauncherColors.secondary,
                    minimumSize: const Size(48, 40),
                  ),
                ),
              ],
            )
          else
            Row(
              children: _recentApps
                  .take(_maxTiles)
                  .map(
                    (_RecentApp app) => Expanded(
                      child: _RecentAppIcon(
                        name: app.name,
                        packageName: app.packageName,
                        usedMs: _usageMsByPackage[app.packageName] ?? 0,
                        minTapTarget: _minTapTarget,
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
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
  final int usedMs;
  final double minTapTarget;

  const _RecentAppIcon({
    required this.name,
    required this.packageName,
    this.usedMs = 0,
    this.minTapTarget = 48,
  });

  /// Visual icon size; the touch area is padded out to [minTapTarget].
  static const double _iconSize = 40;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open $name',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          unawaited(
            LauncherMemoryService.instance.recordAppOpen(packageName, name),
          );
          unawaited(AndroidBridge.instance.openApp(packageName));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: LauncherWidgetSpacing.tiny,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: minTapTarget,
                child: Center(
                  child: AppIcon(
                    name: name,
                    packageName: packageName,
                    size: _iconSize,
                  ),
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.tiny),
              Text(
                name,
                style: GoogleFonts.outfit(
                  color: LauncherColors.textSecondary,
                  fontSize: LauncherWidgetSpacing.fontSmall,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              if (usedMs > 0)
                Text(
                  _formatUsage(usedMs),
                  style: GoogleFonts.outfit(
                    color: LauncherColors.textSecondary.withValues(alpha: 0.8),
                    fontSize: LauncherWidgetSpacing.fontTiny,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatUsage(int ms) {
    final minutes = ms ~/ 60000;
    return minutes < 60
        ? '${minutes}m today'
        : '${minutes ~/ 60}h ${minutes % 60}m today';
  }
}
