import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// LauncherSearchService — Unified search across apps, contacts, settings.
///
/// Provides real-time fuzzy search results as the user types in the
/// launcher search bar. Results are ranked by relevance and usage frequency.
class LauncherSearchService {
  LauncherSearchService._();
  static final LauncherSearchService instance = LauncherSearchService._();

  static const _appCacheKey = 'launcher_app_cache_v1';

  List<AppInfo> _cachedApps = [];
  bool _appsLoaded = false;
  bool _freshAppsLoaded = false;
  Future<void>? _preloadFuture;

  List<AppInfo> get cachedApps => List<AppInfo>.from(_cachedApps);

  bool get hasCachedApps => _appsLoaded && _cachedApps.isNotEmpty;

  // ── Cache Apps ──────────────────────────────────────────────────────

  Future<void> preloadApps() {
    if (_freshAppsLoaded) return Future.value();
    return _preloadFuture ??= _preloadApps();
  }

  Future<void> _preloadApps() async {
    try {
      if (_cachedApps.isEmpty) await _restoreCachedApps();
      final apps = await FlutterDeviceApps.listApps(
        includeSystem: true,
        onlyLaunchable: true,
        includeIcons: false,
      );
      if (apps.isNotEmpty) {
        _cachedApps = apps;
        await _persistApps(apps);
      }
      _appsLoaded = _cachedApps.isNotEmpty;
      _freshAppsLoaded = true;
    } catch (e, st) {
      AppLogger.warn('LauncherSearch', 'Caught: $e', e, st);
      _appsLoaded = _cachedApps.isNotEmpty;
    } finally {
      _preloadFuture = null;
    }
  }

  Future<void> _restoreCachedApps() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_appCacheKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    final restored = decoded
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (entry) => AppInfo(
            packageName: entry['packageName']?.toString(),
            appName: entry['appName']?.toString(),
          ),
        )
        .where((app) => (app.packageName ?? '').isNotEmpty)
        .toList();
    if (restored.isNotEmpty) {
      _cachedApps = restored;
      _appsLoaded = true;
    }
  }

  Future<void> _persistApps(List<AppInfo> apps) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        apps
            .where((app) => (app.packageName ?? '').isNotEmpty)
            .map(
              (app) => {
                'packageName': app.packageName ?? '',
                'appName': app.appName ?? '',
              },
            )
            .toList(),
      );
      await prefs.setString(_appCacheKey, encoded);
    } catch (e, st) {
      AppLogger.warn('LauncherSearch', 'App cache persist failed: $e', e, st);
    }
  }

  void invalidateCache() {
    _cachedApps = [];
    _appsLoaded = false;
    _freshAppsLoaded = false;
    _preloadFuture = null;
  }

  // ── Search ──────────────────────────────────────────────────────────

  /// Search across all sources and return ranked results.
  Future<List<SearchResult>> search(String query) async {
    if (query.trim().isEmpty) return [];

    await preloadApps();
    final lower = query.toLowerCase();
    final results = <SearchResult>[];

    // ── App search (fast, from cache) ──────────────────────────────
    for (final app in _cachedApps) {
      final appName = (app.appName ?? '').toLowerCase();
      final pkg = (app.packageName ?? '').toLowerCase();

      if (appName.contains(lower) || pkg.contains(lower)) {
        final score = _calculateScore(lower, appName, pkg);
        results.add(
          SearchResult(
            type: SearchResultType.app,
            title: app.appName ?? '',
            subtitle: app.packageName ?? '',
            packageName: app.packageName,
            score: score,
          ),
        );
      }
    }

    // ── Settings shortcuts ─────────────────────────────────────────
    results.addAll(_searchSettings(lower));

    // ── Quick actions ──────────────────────────────────────────────
    results.addAll(_searchQuickActions(lower));

    // ── Contacts (async, via bridge) ───────────────────────────────
    if (lower.length >= 2) {
      try {
        final contacts = await AndroidBridge.instance.lookupContact(lower);
        for (final c in contacts) {
          results.add(
            SearchResult(
              type: SearchResultType.contact,
              title: c.name,
              subtitle: c.phone,
              score: 0.7,
            ),
          );
        }
      } catch (e, st) {
        AppLogger.warn('LauncherSearch', 'Caught: $e', e, st);
      }
    }

    // Sort by score descending
    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(10).toList();
  }

  // ── Score Calculation ───────────────────────────────────────────────

  double _calculateScore(String query, String appName, String packageName) {
    double score = 0;

    // Exact match
    if (appName == query) return 1.0;

    // Starts with
    if (appName.startsWith(query)) score += 0.9;

    // Contains
    if (appName.contains(query)) score += 0.7;

    // Package name match
    if (packageName.contains(query)) score += 0.5;

    // Fuzzy: all chars present in order
    if (_fuzzyMatch(query, appName)) score += 0.3;

    return score.clamp(0.0, 1.0);
  }

  bool _fuzzyMatch(String query, String target) {
    int qi = 0;
    for (int ti = 0; ti < target.length && qi < query.length; ti++) {
      if (target[ti] == query[qi]) qi++;
    }
    return qi == query.length;
  }

  // ── Settings Search ─────────────────────────────────────────────────

  List<SearchResult> _searchSettings(String query) {
    final settings = [
      const _SettingItem('WiFi Settings', 'wifi', Icons.wifi_rounded),
      const _SettingItem('Bluetooth', 'bluetooth', Icons.bluetooth_rounded),
      const _SettingItem(
        'Brightness',
        'brightness',
        Icons.brightness_6_rounded,
      ),
      const _SettingItem('Volume', 'volume', Icons.volume_up_rounded),
      const _SettingItem('Battery', 'battery', Icons.battery_std_rounded),
      const _SettingItem('Display', 'display', Icons.display_settings_rounded),
      const _SettingItem('Sound', 'sound', Icons.equalizer_rounded),
      const _SettingItem('Storage', 'storage', Icons.storage_rounded),
      const _SettingItem('Apps', 'apps', Icons.apps_rounded),
      const _SettingItem(
        'Notifications',
        'notifications',
        Icons.notifications_rounded,
      ),
      const _SettingItem('Location', 'location', Icons.location_on_rounded),
      const _SettingItem('Security', 'security', Icons.security_rounded),
      const _SettingItem('Privacy', 'privacy', Icons.privacy_tip_rounded),
      const _SettingItem('About', 'about', Icons.info_rounded),
    ];

    return settings
        .where((s) => s.name.toLowerCase().contains(query))
        .map(
          (s) => SearchResult(
            type: SearchResultType.setting,
            title: s.name,
            subtitle: 'System Settings',
            iconData: s.icon,
            score: 0.6,
          ),
        )
        .toList();
  }

  // ── Quick Actions Search ────────────────────────────────────────────

  List<SearchResult> _searchQuickActions(String query) {
    final actions = [
      const _QuickActionItem(
        'Flashlight',
        'flashlight',
        Icons.flashlight_on_rounded,
      ),
      const _QuickActionItem(
        'Calculator',
        'calculator',
        Icons.calculate_rounded,
      ),
      const _QuickActionItem('Clock', 'clock', Icons.access_time_rounded),
      const _QuickActionItem(
        'Calendar',
        'calendar',
        Icons.calendar_month_rounded,
      ),
      const _QuickActionItem('Camera', 'camera', Icons.camera_alt_rounded),
      const _QuickActionItem('Record Audio', 'record', Icons.mic_rounded),
      const _QuickActionItem(
        'QR Scanner',
        'qr_scan',
        Icons.qr_code_scanner_rounded,
      ),
      const _QuickActionItem('Timer', 'timer', Icons.timer_rounded),
    ];

    return actions
        .where((a) => a.name.toLowerCase().contains(query))
        .map(
          (a) => SearchResult(
            type: SearchResultType.action,
            title: a.name,
            subtitle: 'Quick Action',
            actionKey: a.key,
            iconData: a.icon,
            score: 0.5,
          ),
        )
        .toList();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Search Result Models
// ═══════════════════════════════════════════════════════════════════════════

enum SearchResultType { app, contact, setting, action }

class SearchResult {
  final SearchResultType type;
  final String title;
  final String subtitle;
  final String? packageName;
  final String? actionKey;
  final IconData? iconData;
  final double score;

  const SearchResult({
    required this.type,
    required this.title,
    required this.subtitle,
    this.packageName,
    this.actionKey,
    this.iconData,
    this.score = 0.5,
  });
}

class _SettingItem {
  final String name;
  final String key;
  final IconData icon;
  const _SettingItem(this.name, this.key, this.icon);
}

class _QuickActionItem {
  final String name;
  final String key;
  final IconData icon;
  const _QuickActionItem(this.name, this.key, this.icon);
}
