import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

/// SystemMonitorWidget — live device stats from real Android data.
///
/// Shows Memory, Storage, Battery and Network. Values refresh quietly in
/// place (no loading flash, fixed layout) so nothing jumps up and down.
class SystemMonitorWidget extends StatefulWidget {
  const SystemMonitorWidget({super.key});

  @override
  State<SystemMonitorWidget> createState() => _SystemMonitorWidgetState();
}

class _SystemMonitorWidgetState extends State<SystemMonitorWidget> {
  int _memory = 0;
  int _storage = 0;
  int _battery = 0;
  bool _charging = false;
  String _network = '—';
  bool _loaded = false;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadStats();
    // Refresh quietly every 8s — slow enough to avoid churn, no UI flash.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _loadStats(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        bridge.getRamInfo(),
        bridge.getStorageInfo(),
        bridge.getBatteryInfo(),
        bridge.getConnectivityInfo(),
      ]);
      if (!mounted) return;

      final ram = results[0] as Map<String, dynamic>? ?? const <String, dynamic>{};
      final storage = results[1] as Map<String, dynamic>? ?? const <String, dynamic>{};
      final battery = results[2] as BatteryInfo? ?? const BatteryInfo(level: 0, isCharging: false);
      final conn = results[3] as ConnectivityInfo? ?? const ConnectivityInfo(isConnected: false, type: 'none');

      setState(() {
        _memory = (ram['totalMb'] ?? 0) > 0
            ? ((ram['usedPercent'] as num?)?.toDouble() ?? 0).round()
            : 0;
        _storage = (storage['totalGb'] ?? 0) > 0
            ? (((storage['usedGb'] as num?)?.toDouble() ?? 0) /
                      ((storage['totalGb'] as num?)?.toDouble() ?? 1) *
                      100)
                  .round()
            : 0;
        _battery = battery.level < 0 ? 0 : battery.level;
        _charging = battery.isCharging;
        _network = _networkLabel(conn);
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  String _networkLabel(ConnectivityInfo conn) {
    if (!conn.isConnected) return 'Off';
    switch (conn.type.toLowerCase()) {
      case 'wifi':
        return 'Wi-Fi';
      case 'cellular':
      case 'mobile':
        return 'Data';
      case 'ethernet':
        return 'LAN';
      default:
        return 'On';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GlassCardHeader(
              title: 'SYSTEM',
              icon: Icons.monitor_heart_rounded,
            ),
            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: LauncherWidgetSpacing.small,
              crossAxisSpacing: LauncherWidgetSpacing.small,
              childAspectRatio: 1.6,
              children: [
                _tile(
                  'Memory',
                  _loaded ? '$_memory%' : '—',
                  Icons.memory_rounded,
                  LauncherColors.cyan,
                ),
                _tile(
                  'Storage',
                  _loaded ? '$_storage%' : '—',
                  Icons.storage_rounded,
                  AppPalette.cFF10B981,
                ),
                _tile(
                  'Battery',
                  _loaded ? '$_battery%' : '—',
                  _charging
                      ? Icons.battery_charging_full_rounded
                      : Icons.battery_full_rounded,
                  _charging ? LauncherColors.green : LauncherColors.gold,
                ),
                _tile(
                  'Network',
                  _loaded ? _network : '—',
                  Icons.wifi_rounded,
                  LauncherColors.secondary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(LauncherWidgetSpacing.small),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusLarge),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: LauncherWidgetSpacing.iconMedium),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Text(
            value,
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: LauncherWidgetSpacing.fontTitle,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: LauncherWidgetSpacing.fontTiny,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
