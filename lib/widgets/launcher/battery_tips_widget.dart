import 'package:flutter/material.dart';
import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

/// BatteryTipsWidget — Shows battery info and smart tips with premium glass UI.
class BatteryTipsWidget extends StatefulWidget {
  const BatteryTipsWidget({super.key});

  @override
  State<BatteryTipsWidget> createState() => _BatteryTipsWidgetState();
}

class _BatteryTipsWidgetState extends State<BatteryTipsWidget> {
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batteryStateSub;
  BatteryInfo _batteryInfo = const BatteryInfo(level: -1, isCharging: false);

  @override
  void initState() {
    super.initState();
    _loadBattery();
    _batteryStateSub = _battery.onBatteryStateChanged.listen((state) {
      if (!mounted) return;
      _loadBattery(); // re-fetch level and charging status
    });
  }
  
  @override
  void dispose() {
    _batteryStateSub?.cancel();
    super.dispose();
  }

  Future<void> _loadBattery() async {
    try {
      final info = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getBatteryInfo();
      if (mounted) setState(() => _batteryInfo = info);
    } catch (e, st) { AppLogger.warn('BatteryTipsWidget', 'Caught: $e', e, st); }
  }

  String get _tip {
      // TODO(i18n): Translate this string
    if (_batteryInfo.level < 0) return 'Checking battery...';
    if (_batteryInfo.isCharging) return 'Charging — all good! ⚡';
    if (_batteryInfo.level > 80) return 'Full charge — you\'re set! 🔋';
    if (_batteryInfo.level > 50) return 'Good level — keep going 💪';
    if (_batteryInfo.level > 20) return 'Getting low — consider charging 🔌';
    if (_batteryInfo.level > 10) return 'Low! Find a charger soon ⚠️';
    return 'Critical! Charge now! 🔴';
  }

  Color get _color {
    if (_batteryInfo.level < 0) return Colors.white54;
    if (_batteryInfo.isCharging) return const Color(0xFF10B981);
    if (_batteryInfo.level > 50) return const Color(0xFF10B981);
    if (_batteryInfo.level > 20) return LauncherColors.gold;
    return LauncherColors.red;
  }

  @override
  Widget build(BuildContext context) {
    final level = _batteryInfo.level;
    final fraction = level >= 0 ? level / 100.0 : 0.0;

    return PremiumGlassCard(
      accentColor: GlassAccents.green,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with live % on the right
            Row(
              children: [
                GlassCardHeader(
                  title: 'BATTERY',
                  icon: _batteryInfo.isCharging
                      ? Icons.battery_charging_full_rounded
                      : Icons.battery_std_rounded,
                  accentColor: _color,
                ),
                const Spacer(),
                if (level >= 0)
                  Text(
                    '$level%',
                    style: GoogleFonts.orbitron(
                      color: _color,
                      fontSize: LauncherWidgetSpacing.fontTitle,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

            // Battery level bar
            if (level >= 0) ...[
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(LauncherWidgetSpacing.tiny - 1),
                child: LinearProgressIndicator(
                  value: fraction,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(_color),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.small),
            ],

            // Status tip
            Text(
              _tip,
              style: GoogleFonts.outfit(
                color: _color.withValues(alpha: 0.8),
                fontSize: LauncherWidgetSpacing.fontBody,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
