import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:battery_plus/battery_plus.dart';

class StatusBar extends StatefulWidget {
  final String? weatherText;
  final IconData? weatherIcon;

  const StatusBar({
    super.key,
    this.weatherText,
    this.weatherIcon,
  });

  @override
  State<StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends State<StatusBar> {
  final Battery _battery = Battery();
  int _batteryLevel = 100;
  BatteryState _batteryState = BatteryState.unknown;
  late Timer _clockTimer;
  String _time = '';
  String _seconds = '';

  @override
  void initState() {
    super.initState();
    _updateTime();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
    _initBattery();
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  void _updateTime() {
    final now = DateTime.now();
    final h = now.hour;
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    if (mounted) {
      setState(() {
        _time = '$h12:$m';
        _seconds = s;
      });
    }
  }

  Future<void> _initBattery() async {
    try {
      final level = await _battery.batteryLevel;
      if (mounted) setState(() => _batteryLevel = level);

      _battery.onBatteryStateChanged.listen((state) {
        if (mounted) setState(() => _batteryState = state);
      });
    } catch (_) {}
  }

  Color _batteryColor() {
    if (_batteryLevel > 60) return const Color(0xFF4CAF50);
    if (_batteryLevel > 25) return const Color(0xFFFFC107);
    return const Color(0xFFF44336);
  }

  IconData _batteryIcon() {
    if (_batteryState == BatteryState.charging) return Icons.battery_charging_full_rounded;
    if (_batteryLevel > 90) return Icons.battery_full_rounded;
    if (_batteryLevel > 60) return Icons.battery_5_bar_rounded;
    if (_batteryLevel > 30) return Icons.battery_3_bar_rounded;
    if (_batteryLevel > 10) return Icons.battery_2_bar_rounded;
    return Icons.battery_1_bar_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Row(
        children: [
          // Clock
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _time,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              Text(
                _seconds,
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ],
          ),

          const Spacer(),

          // Weather (if available)
          if (widget.weatherText != null) ...[
            Icon(
              widget.weatherIcon ?? Icons.cloud_rounded,
              size: 14,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(width: 4),
            Text(
              widget.weatherText!,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Battery
          Icon(
            _batteryIcon(),
            size: 14,
            color: _batteryColor().withValues(alpha: 0.8),
          ),
          const SizedBox(width: 4),
          Text(
            '$_batteryLevel%',
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: _batteryColor().withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
