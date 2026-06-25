import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NetworkSpeedIndicator extends StatefulWidget {
  const NetworkSpeedIndicator({super.key});

  @override
  State<NetworkSpeedIndicator> createState() => _NetworkSpeedIndicatorState();
}

class _NetworkSpeedIndicatorState extends State<NetworkSpeedIndicator> {
  double _downloadSpeed = 0;
  double _uploadSpeed = 0;
  int _ping = 0;
  bool _isConnected = true;

  @override
  void initState() {
    super.initState();
    _simulateSpeed();
  }

  void _simulateSpeed() {
    Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        setState(() {
          _downloadSpeed = 50 + (DateTime.now().millisecond % 100) * 2;
          _uploadSpeed = 20 + (DateTime.now().millisecond % 50);
          _ping = 10 + (DateTime.now().millisecond % 30);
          _isConnected = true;
        });
      }
    });
  }

  Color _speedColor(double speed) {
    if (speed > 100) return const Color(0xFF4CAF50);
    if (speed > 50) return const Color(0xFF00D1FF);
    if (speed > 20) return const Color(0xFFFF9800);
    return const Color(0xFFFF0057);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: _isConnected
                ? const Color(0xFF4CAF50).withValues(alpha: 0.15)
                : const Color(0xFFFF0057).withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.wifi_rounded,
                  color: _isConnected
                      ? const Color(0xFF4CAF50).withValues(alpha: 0.6)
                      : const Color(0xFFFF0057).withValues(alpha: 0.6),
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  'NETWORK',
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3),
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isConnected
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFFFF0057),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _SpeedCard(
                  label: '↓ DOWN',
                  speed: '${_downloadSpeed.toStringAsFixed(0)}',
                  unit: 'Mbps',
                  color: _speedColor(_downloadSpeed),
                ),
                const SizedBox(width: 10),
                _SpeedCard(
                  label: '↑ UP',
                  speed: '${_uploadSpeed.toStringAsFixed(0)}',
                  unit: 'Mbps',
                  color: _speedColor(_uploadSpeed),
                ),
                const SizedBox(width: 10),
                _SpeedCard(
                  label: 'PING',
                  speed: '$_ping',
                  unit: 'ms',
                  color: _ping < 20
                      ? const Color(0xFF4CAF50)
                      : _ping < 50
                          ? const Color(0xFFFF9800)
                          : const Color(0xFFFF0057),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedCard extends StatelessWidget {
  final String label;
  final String speed;
  final String unit;
  final Color color;

  const _SpeedCard({
    required this.label,
    required this.speed,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: color.withValues(alpha: 0.08),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 8,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.6),
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  speed,
                  style: GoogleFonts.orbitron(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(width: 2),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    unit,
                    style: GoogleFonts.outfit(
                      fontSize: 9,
                      color: color.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
