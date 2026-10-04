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
  bool _loaded = false;
  Timer? _refreshTimer;

  /// Minimum accessible tap target (Material accessibility guideline).
  static const double _minTapTarget = 48;

  /// Maximum number of app tiles rendered in the row.
  static const int _maxTiles = 4;

  @override
  void initState() {
    super.initState();
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.addObserver(this);
    unawaited(_loadRecentApps());
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(_loadRecentApps()),
    );
  }

  @override
  void dispose() {
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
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
      final List<RecentAppInfo> real =
          await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getRecentApps(limit: _maxTiles);
      if (real.isNotEmpty) {
        _setApps(
          real
              .map((RecentAppInfo a) =>
                  _RecentApp(name: a.name, packageName: a.packageName))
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

    // Offline / unsupported platform: fall back to the locally tracked usage.
    try {
      final List<Map<String, dynamic>> tracked =
          await LauncherMemoryService.instance.getRecentApps(
        limit: _maxTiles,
      );
      if (tracked.isNotEmpty) {
        _setApps(
          tracked
              .map(
                (Map<String, dynamic> a) => _RecentApp(
                  name: _stringField(a, const <String>['app_name', 'name']) ??
                      'App',
                  packageName:
                      _stringField(a, const <String>['package_name', 'packageName']) ??
                          '',
                ),
              )
              .toList(),
        );
        return;
      }
    } catch (e, st) {
      AppLogger.error(
        'RecentAppsWidget',
        'tracked recent-apps lookup failed',
        e,
        st,
      );
    }

    _setApps(const <_RecentApp>[]);
  }

  /// Reads the first key of [keys] that holds a non-empty string.
  static String? _stringField(Map<String, dynamic> map, List<String> keys) {
    for (final String key in keys) {
      final Object? value = map[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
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
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'Recent Apps',
                  icon: Icons.apps_rounded,
                  accentColor: LauncherColors.secondary,
                ),
              ),
              // Decorative only — the whole card is the refresh button.
              const ExcludeSemantics(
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
          else if (_recentApps.isEmpty)
            SizedBox(
              height: _minTapTarget + LauncherWidgetSpacing.large,
              child: Center(
                child: Text(
                  'No recent apps yet',
                  style: GoogleFonts.outfit(
                    color: LauncherColors.textSecondary,
                    fontSize: LauncherWidgetSpacing.fontMedium,
                  ),
                ),
              ),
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
  final double minTapTarget;

  const _RecentAppIcon({
    required this.name,
    required this.packageName,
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
          unawaited(// TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp(packageName));
        },
        child: Padding(
          padding:
              const EdgeInsets.symmetric(vertical: LauncherWidgetSpacing.tiny),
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
            ],
          ),
        ),
      ),
    );
  }
}