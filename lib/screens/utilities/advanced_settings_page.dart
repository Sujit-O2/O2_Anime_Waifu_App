import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:io';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class AdvancedSettingsPage extends StatefulWidget {
  const AdvancedSettingsPage({super.key});

  @override
  State<AdvancedSettingsPage> createState() => _AdvancedSettingsPageState();
}

class _AdvancedSettingsPageState extends State<AdvancedSettingsPage> {
  int _memoryLimit = 15;
  bool _debugLogs = false;
  bool _strictWake = false;
  CacheStatistics? _cacheStats;
  int _tempStorageBytes = 0;
  bool _storageBusy = false;
  int _lastMaintenanceEpochMs = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    setState(() {
      _memoryLimit = prefs.getInt('flutter.advanced_memory_limit') ?? 15;
      _debugLogs = prefs.getBool('flutter.advanced_debug_logs') ?? false;
      _strictWake = prefs.getBool('flutter.advanced_strict_wake') ?? false;
      _lastMaintenanceEpochMs =
          prefs.getInt('storage_maintenance_last_run_epoch_ms') ?? 0;
    });
    await _refreshStorageMetrics();
  }

  Future<void> _saveMemoryLimit(double value) async {
    HapticGate.run(HapticFeedback.selectionClick);
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    setState(() => _memoryLimit = value.toInt());
    await prefs.setInt('flutter.advanced_memory_limit', _memoryLimit);
  }

  Future<void> _saveDebugLogs(bool value) async {
    HapticGate.run(HapticFeedback.selectionClick);
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    setState(() => _debugLogs = value);
    await prefs.setBool('flutter.advanced_debug_logs', _debugLogs);
    AppLogger.setVerbose(value);
  }

  Future<void> _saveStrictWake(bool value) async {
    HapticGate.run(HapticFeedback.selectionClick);
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    setState(() => _strictWake = value);
    await prefs.setBool('flutter.advanced_strict_wake', _strictWake);
    // Apply threshold changes immediately to the running wake word engine
    try {
      WakeWordService().setStrictMode(value);
    } catch (e, st) {
      AppLogger.warn('AdvancedSettings', 'Caught: $e', e, st);
    }
  }

  Future<void> _refresh() => _loadSettings();

  Future<void> _refreshStorageMetrics() async {
    try {
      final stats = await ImageCacheManager().getCacheStatistics();
      final tempDir = await getTemporaryDirectory();
      final totalBytes = _calculateDirectoryBytes(tempDir);
      if (!mounted) return;
      setState(() {
        _cacheStats = stats;
        _tempStorageBytes = totalBytes;
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Storage metrics refresh failed: $e');
    }
  }

  int _calculateDirectoryBytes(Directory dir) {
    int total = 0;
    try {
      final entities = dir.listSync(recursive: true, followLinks: false);
      for (final entity in entities) {
        if (entity is File) {
          total += entity.lengthSync();
        }
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[Settings] _calculateDirectoryBytes failed: $e',
        );
    }
    return total;
  }

  Future<void> _quickCleanup() async {
    if (_storageBusy) return;
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() => _storageBusy = true);
    try {
      ImageCacheManager().clearMemoryCache();
      ImageCacheManager().cleanupExpiredCache();
      await _refreshStorageMetrics();
      final prefs = PrefsCache.instance;
      await prefs.setInt(
        'storage_maintenance_last_run_epoch_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    } finally {
      if (mounted) setState(() => _storageBusy = false);
    }
  }

  Future<void> _deepCleanup() async {
    if (_storageBusy) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() => _storageBusy = true);
    try {
      await ImageCacheManager().clearAllCaches();
      final tempDir = await getTemporaryDirectory();
      final entities = tempDir.listSync(recursive: false, followLinks: false);
      for (final entity in entities) {
        try {
          entity.deleteSync(recursive: true);
        } catch (e, st) {
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              '[Settings] deep cleanup entity delete failed: $e',
            );
        }
      }
      await _refreshStorageMetrics();
      final prefs = PrefsCache.instance;
      await prefs.setInt(
        'storage_maintenance_last_run_epoch_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    } finally {
      if (mounted) setState(() => _storageBusy = false);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    double size = bytes.toDouble();
    int unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.08,
        tint: const Color(0xFF081019),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: V2Theme.primaryColor,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.08),
                        Colors.white.withValues(alpha: 0.035),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: V2Theme.primaryColor.withValues(alpha: 0.14),
                      width: 0.9,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: V2Theme.primaryColor.withValues(alpha: 0.08),
                        blurRadius: 18,
                        spreadRadius: -8,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: V2Theme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: V2Theme.primaryColor.withValues(alpha: 0.18),
                            width: 0.8,
                          ),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 42,
                            minHeight: 42,
                          ),
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white.withValues(alpha: 0.85),
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ADVANCED SETTINGS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            Text(
                              'Fine tune memory, wake sensitivity, and debug behavior',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: V2Theme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: V2Theme.primaryColor.withValues(alpha: 0.18),
                          ),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: V2Theme.primaryColor,
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  margin: EdgeInsets.zero,
                  glow: true,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Core tuning profile',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _debugLogs || _strictWake
                                  ? 'Manual control enabled'
                                  : 'Balanced default profile',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Current memory retention is $_memoryLimit messages with ${_debugLogs ? 'debug traces on' : 'debug traces off'} and ${_strictWake ? 'strict wake sensitivity' : 'relaxed wake sensitivity'}.',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      ProgressRing(
                        progress: _memoryLimit / 40,
                        foreground: V2Theme.secondaryColor,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.memory_rounded,
                              color: V2Theme.secondaryColor,
                              size: 28,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$_memoryLimit',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Msgs',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.54),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Memory',
                        value: '$_memoryLimit',
                        icon: Icons.psychology_alt_rounded,
                        color: V2Theme.secondaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Debug',
                        value: _debugLogs ? 'On' : 'Off',
                        icon: Icons.bug_report_outlined,
                        color: Colors.purpleAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Wake',
                        value: _strictWake ? 'Strict' : 'Balanced',
                        icon: Icons.hearing_rounded,
                        color: V2Theme.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Risk',
                        value: _debugLogs || _strictWake ? 'Manual' : 'Low',
                        icon: Icons.shield_outlined,
                        color: Colors.lightGreenAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GlassCard(
                  margin: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Context Memory Limit',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Higher retention improves continuity but increases token usage and prompt cost.',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Message retention',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '$_memoryLimit msgs',
                            style: GoogleFonts.outfit(
                              color: V2Theme.secondaryColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: V2Theme.secondaryColor,
                          inactiveTrackColor: Colors.white12,
                          thumbColor: Colors.white,
                          overlayColor: V2Theme.secondaryColor.withValues(
                            alpha: 0.18,
                          ),
                        ),
                        child: Slider(
                          value: _memoryLimit.toDouble(),
                          min: 5,
                          max: 40,
                          divisions: 35,
                          onChanged: _saveMemoryLimit,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _toggleCard(
                  title: 'Enable Debug Logs',
                  subtitle:
                      'Print internal reasoning traces and API details to the console.',
                  value: _debugLogs,
                  accentColor: Colors.purpleAccent,
                  onChanged: _saveDebugLogs,
                ),
                const SizedBox(height: 12),
                GlassCard(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    onTap: () {
                      Navigator.pushNamed(context, AppRouter.appLogs);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.cyanAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.terminal_rounded,
                              color: Colors.cyanAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Live Application Logs',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Inspect real-time logs, errors, and system events buffer',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.60),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white38,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _toggleCard(
                  title: 'Strict Wake Word Sensitivity',
                  subtitle:
                      'Reduce false positives, but require a clearer Zero Two wake phrase.',
                  value: _strictWake,
                  accentColor: V2Theme.primaryColor,
                  onChanged: _saveStrictWake,
                ),
                const SizedBox(height: 12),
                _toggleCard(
                  title: 'Daily Ritual Auto-Show',
                  subtitle: 'Show morning briefing on app open (5-11 AM)',
                  value: context.watch<SettingsProvider>().dailyRitualAutoShow,
                  accentColor: Colors.amberAccent,
                  onChanged: (_) => context
                      .read<SettingsProvider>()
                      .toggleDailyRitualAutoShow(),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  margin: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Performance & Storage',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Live cache usage and cleanup controls for smoother performance.',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Memory cache objects: ${_cacheStats?.memoryCacheSize ?? 0}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: ((_cacheStats?.memoryCacheSize ?? 0) / 60).clamp(
                          0.0,
                          1.0,
                        ),
                        minHeight: 5,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          V2Theme.secondaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Disk cache objects: ${_cacheStats?.diskCacheSize ?? 0}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: ((_cacheStats?.diskCacheSize ?? 0) / 40).clamp(
                          0.0,
                          1.0,
                        ),
                        minHeight: 5,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.tealAccent,
                        ),
                      ),
                      Text(
                        'Temporary storage: ${_formatBytes(_tempStorageBytes)}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'Last maintenance: ${_lastMaintenanceEpochMs == 0 ? 'never' : DateTime.fromMillisecondsSinceEpoch(_lastMaintenanceEpochMs).toLocal().toString().split('.').first}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.54),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Quick cleanup cached data',
                            child: FilledButton.icon(
                              onPressed: _storageBusy ? null : _quickCleanup,
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                                size: 16,
                              ),
                              label: Text(
                                'Quick Cleanup',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Deep cleanup temporary storage and cache',
                            child: OutlinedButton.icon(
                              onPressed: _storageBusy ? null : _deepCleanup,
                              icon: const Icon(
                                Icons.delete_sweep_outlined,
                                size: 16,
                              ),
                              label: Text(
                                'Deep Cleanup',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Refresh storage metrics',
                            child: TextButton.icon(
                              onPressed: _storageBusy
                                  ? null
                                  : _refreshStorageMetrics,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: Text(
                                'Refresh',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggleCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color accentColor,
  }) {
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: accentColor,
            inactiveTrackColor: Colors.white12,
            inactiveThumbColor: Colors.white.withValues(alpha: 0.54),
          ),
        ],
      ),
    );
  }
}
