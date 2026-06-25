import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:battery_plus/battery_plus.dart';

class BatteryTips extends StatefulWidget {
  const BatteryTips({super.key});

  @override
  State<BatteryTips> createState() => _BatteryTipsState();
}

class _BatteryTipsState extends State<BatteryTips> {
  final _battery = Battery();
  int _batteryLevel = 100;
  BatteryState _batteryState = BatteryState.discharging;

  static const _tips = [
    _BatteryTip(
      minLevel: 0,
      maxLevel: 15,
      icon: Icons.battery_alert_rounded,
      color: Color(0xFFFF0057),
      title: 'Critical Battery',
      tip: 'Enable dark mode & reduce brightness to extend battery life.',
    ),
    _BatteryTip(
      minLevel: 15,
      maxLevel: 30,
      icon: Icons.battery_2_bar_rounded,
      color: Color(0xFFFF9800),
      title: 'Low Battery',
      tip: 'Close background apps and disable location services.',
    ),
    _BatteryTip(
      minLevel: 30,
      maxLevel: 50,
      icon: Icons.battery_3_bar_rounded,
      color: Color(0xFFFFC107),
      title: 'Moderate Battery',
      tip: 'Consider turning off Bluetooth and WiFi when not in use.',
    ),
    _BatteryTip(
      minLevel: 50,
      maxLevel: 75,
      icon: Icons.battery_4_bar_rounded,
      color: Color(0xFF00D1FF),
      title: 'Good Battery',
      tip: 'Battery is healthy. Optimal time for heavy usage.',
    ),
    _BatteryTip(
      minLevel: 75,
      maxLevel: 101,
      icon: Icons.battery_full_rounded,
      color: Color(0xFF4CAF50),
      title: 'Full Battery',
      tip: 'Fully charged. Unplug to preserve battery health.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadBattery();
  }

  Future<void> _loadBattery() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (mounted) setState(() {
        _batteryLevel = level;
        _batteryState = state;
      });
    } catch (_) {}
  }

  _BatteryTip get _currentTip {
    for (final tip in _tips) {
      if (_batteryLevel >= tip.minLevel && _batteryLevel < tip.maxLevel) {
        return tip;
      }
    }
    return _tips.last;
  }

  @override
  Widget build(BuildContext context) {
    final tip = _currentTip;
    final isCharging = _batteryState == BatteryState.charging;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: tip.color.withValues(alpha: 0.08),
          border: Border.all(color: tip.color.withValues(alpha: 0.15)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: tip.color.withValues(alpha: 0.15),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(tip.icon, color: tip.color, size: 24),
                  if (isCharging)
                    const Positioned(
                      right: 2,
                      top: 2,
                      child: Icon(Icons.bolt_rounded,
                        color: Color(0xFF4CAF50), size: 12),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tip.title,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tip.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$_batteryLevel%',
                        style: GoogleFonts.orbitron(
                          fontSize: 12,
                          color: tip.color.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tip.tip,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatteryTip {
  final int minLevel;
  final int maxLevel;
  final IconData icon;
  final Color color;
  final String title;
  final String tip;

  const _BatteryTip({
    required this.minLevel,
    required this.maxLevel,
    required this.icon,
    required this.color,
    required this.title,
    required this.tip,
  });
}
