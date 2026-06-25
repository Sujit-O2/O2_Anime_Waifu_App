import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class QuickSettings extends StatefulWidget {
  const QuickSettings({super.key});

  @override
  State<QuickSettings> createState() => _QuickSettingsState();
}

class _QuickSettingsState extends State<QuickSettings> {
  bool _flashlightOn = false;

  void _toggleFlashlight() {
    HapticFeedback.mediumImpact();
    setState(() => _flashlightOn = !_flashlightOn);
    // Flashlight toggle requires MethodChannel to native — placeholder
  }

  void _openWifiSettings() {
    HapticFeedback.lightImpact();
    try {
      // Use MethodChannel or direct intent via native bridge
    } catch (_) {}
  }

  void _openBluetoothSettings() {
    HapticFeedback.lightImpact();
    try {
      // Use MethodChannel or direct intent via native bridge
    } catch (_) {}
  }

  void _openBrightnessSettings() {
    HapticFeedback.lightImpact();
    try {
      // Use MethodChannel or direct intent via native bridge
    } catch (_) {}
  }

  void _toggleDnd() {
    HapticFeedback.mediumImpact();
    try {
      // Use MethodChannel or direct intent via native bridge
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QUICK SETTINGS',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.3),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _SettingTile(
                icon: Icons.flashlight_on_rounded,
                label: 'Torch',
                isActive: _flashlightOn,
                onTap: _toggleFlashlight,
              ),
              const SizedBox(width: 10),
              _SettingTile(
                icon: Icons.wifi_rounded,
                label: 'WiFi',
                onTap: _openWifiSettings,
              ),
              const SizedBox(width: 10),
              _SettingTile(
                icon: Icons.bluetooth_rounded,
                label: 'BT',
                onTap: _openBluetoothSettings,
              ),
              const SizedBox(width: 10),
              _SettingTile(
                icon: Icons.brightness_6_rounded,
                label: 'Screen',
                onTap: _openBrightnessSettings,
              ),
              const SizedBox(width: 10),
              _SettingTile(
                icon: Icons.do_not_disturb_on_rounded,
                label: 'DND',
                onTap: _toggleDnd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback? onTap;

  const _SettingTile({
    required this.icon,
    required this.label,
    this.isActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isActive
                ? const Color(0xFFFF0057).withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.06),
            border: Border.all(
              color: isActive
                  ? const Color(0xFFFF0057).withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive
                    ? const Color(0xFFFF0057)
                    : Colors.white.withValues(alpha: 0.6),
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: isActive
                      ? const Color(0xFFFF0057)
                      : Colors.white.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
