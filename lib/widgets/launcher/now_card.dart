import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/launcher_card.dart';

class NowCard extends StatefulWidget {
  const NowCard({super.key});

  @override
  State<NowCard> createState() => _NowCardState();
}

class _NowCardState extends State<NowCard> {
  String _battery = '--';
  bool _isCharging = false;
  bool _loaded = false;
  bool _refreshing = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _load();
    // Keep the at-a-glance information useful without polling aggressively.
    _refreshTimer = Timer.periodic(const Duration(minutes: 10), (_) => _load());
  }

  Future<void> _load() async {
    if (_refreshing) return;
    if (mounted) {
      setState(() => _refreshing = true);
    } else {
      _refreshing = true;
    }
    try {
      final bridge = AndroidBridge.instance;
      final battery = await bridge.getBatteryInfo();

      if (!mounted) return;

      setState(() {
        _battery = '${battery.level}%';
        _isCharging = battery.isCharging;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      } else {
        _refreshing = false;
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return LauncherCard(
      accentColor: LauncherColors.cyan,
      onTap: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'DEVICE STATUS',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: LauncherColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _refreshing ? 'SYNCING' : 'LIVE',
                      style: GoogleFonts.orbitron(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: LauncherColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _isCharging
                      ? LauncherColors.green.withValues(alpha: 0.15)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isCharging
                          ? Icons.bolt_rounded
                          : Icons.battery_std_rounded,
                      size: 14,
                      color: _isCharging
                          ? LauncherColors.green
                          : Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _battery,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isCharging
                            ? LauncherColors.green
                            : Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.sync_rounded,
                size: 11,
                color: Colors.white.withValues(alpha: 0.35),
              ),
              const SizedBox(width: 5),
              Text(
                'Tap to refresh device status',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.38),
                ),
              ),
              const Spacer(),
              if (_refreshing)
                const SizedBox(
                  height: 12,
                  width: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: LauncherColors.cyan,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
