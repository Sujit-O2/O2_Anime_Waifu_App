import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';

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

/// Premium recent apps widget rendered in an elegant vertical list format.
class RecentAppsWidget extends StatefulWidget {
  const RecentAppsWidget({super.key});

  @override
  State<RecentAppsWidget> createState() => _RecentAppsWidgetState();
}

class _RecentAppsWidgetState extends State<RecentAppsWidget>
    with WidgetsBindingObserver {
  final List<_RecentApp> _recentApps = [];
  final ScrollController _scrollController = ScrollController();
  Map<String, int> _usageMsByPackage = const {};
  bool _loaded = false;
  bool _hasUsagePermission = false;
  Timer? _refreshTimer;

  /// Maximum number of recent apps rendered in the vertical list.
  static const int _maxListItems = 12;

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
    _scrollController.dispose();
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
          .getRecentApps(limit: _maxListItems);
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

  String _formatUsage(int ms) {
    final minutes = ms ~/ 60000;
    if (minutes < 1) return '< 1m today';
    return minutes < 60
        ? '${minutes}m today'
        : '${minutes ~/ 60}h ${minutes % 60}m today';
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: LauncherColors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Row ──
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'RECENT APPS',
                  icon: Icons.history_rounded,
                  accentColor: LauncherColors.secondary,
                ),
              ),
              if (_loaded && _recentApps.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: LauncherColors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: LauncherColors.secondary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    '${_recentApps.length} Apps',
                    style: GoogleFonts.orbitron(
                      color: LauncherColors.secondary.withValues(alpha: 0.9),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              // Manual refresh button
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  unawaited(_loadRecentApps());
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 14,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Loading state ──
          if (!_loaded)
            Container(
              height: 120,
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation(LauncherColors.secondary),
                ),
              ),
            )
          // ── No Permission state ──
          else if (!_hasUsagePermission)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: LauncherColors.secondary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: LauncherColors.secondary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.security_rounded,
                      color: LauncherColors.secondary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Usage Access Required',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Grant permission to see recently used apps and usage breakdown.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      HapticGate.run(HapticFeedback.lightImpact);
                      AndroidBridge.instance.openUsageAccessSettings();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            LauncherColors.secondary,
                            LauncherColors.secondary.withValues(alpha: 0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: LauncherColors.secondary.withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 10,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Grant Permission',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          // ── Empty list state ──
          else if (_recentApps.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.apps_rounded,
                    size: 32,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No Recent Apps Yet',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Launched applications will show up here automatically.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            )
          // ── Beautiful Scrollable Vertical List Format ──
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 185),
              child: Scrollbar(
                controller: _scrollController,
                radius: const Radius.circular(4),
                thickness: 3,
                child: ListView.separated(
                  controller: _scrollController,
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(right: 4),
                  itemCount: _recentApps.length.clamp(0, _maxListItems),
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final app = _recentApps[index];
                    final usedMs = _usageMsByPackage[app.packageName] ?? 0;
                    return _RecentAppListItem(
                      name: app.name,
                      packageName: app.packageName,
                      usedText: usedMs > 0
                          ? _formatUsage(usedMs)
                          : 'Recently active',
                      hasActiveUsage: usedMs > 0,
                    );
                  },
                ),
              ),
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

class _RecentAppListItem extends StatelessWidget {
  final String name;
  final String packageName;
  final String usedText;
  final bool hasActiveUsage;

  const _RecentAppListItem({
    required this.name,
    required this.packageName,
    required this.usedText,
    required this.hasActiveUsage,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open $name',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticGate.run(HapticFeedback.lightImpact);
            unawaited(
              LauncherMemoryService.instance.recordAppOpen(packageName, name),
            );
            unawaited(AndroidBridge.instance.openApp(packageName));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  LauncherColors.secondary.withValues(alpha: 0.09),
                  Colors.white.withValues(alpha: 0.025),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: LauncherColors.secondary.withValues(alpha: 0.14),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                // App Icon in Squircle Container
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.08),
                        Colors.white.withValues(alpha: 0.03),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Center(
                    child: AppIcon(
                      name: name,
                      packageName: packageName,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Name & Usage Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            hasActiveUsage
                                ? Icons.schedule_rounded
                                : Icons.radio_button_checked_rounded,
                            size: 10,
                            color: hasActiveUsage
                                ? LauncherColors.secondary.withValues(
                                    alpha: 0.85,
                                  )
                                : AppPalette.cFF10B981,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              usedText,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Trailing Launch Arrow
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 12,
                      color: LauncherColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
