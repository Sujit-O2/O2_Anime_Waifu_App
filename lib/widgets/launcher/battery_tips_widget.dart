import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// BatteryTipsWidget — Shows battery info and smart tips with premium glass UI.
class BatteryTipsWidget extends StatefulWidget {
  const BatteryTipsWidget({super.key});

  @override
  State<BatteryTipsWidget> createState() => _BatteryTipsWidgetState();
}

class _BatteryTipsWidgetState extends State<BatteryTipsWidget> {
  BatteryInfo _batteryInfo = const BatteryInfo(level: -1, isCharging: false);

  @override
  void initState() {
    super.initState();
    _loadBattery();
  }

  Future<void> _loadBattery() async {
    try {
      final info = await AndroidBridge.instance.getBatteryInfo();
      if (mounted) setState(() => _batteryInfo = info);
    } catch (_) {}
  }

  String get _tip {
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
    if (_batteryInfo.level > 20) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    final level = _batteryInfo.level;
    final fraction = level >= 0 ? level / 100.0 : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _color.withValues(alpha: 0.04),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _color.withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _color.withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  _batteryInfo.isCharging
                      ? Icons.battery_charging_full_rounded
                      : Icons.battery_std_rounded,
                  color: _color.withValues(alpha: 0.9),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'BATTERY',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              if (level >= 0)
                Text(
                  '$level%',
                  style: GoogleFonts.orbitron(
                    color: _color,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (level >= 0) ...[
            // Battery bar
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction,
                backgroundColor: Colors.white.withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation(_color),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            _tip,
            style: GoogleFonts.outfit(
              color: _color.withValues(alpha: 0.8),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
