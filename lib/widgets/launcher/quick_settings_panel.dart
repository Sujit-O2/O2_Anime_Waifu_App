import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// QuickSettingsPanel — Slide-up panel with toggles for WiFi, Bluetooth,
/// flashlight, brightness, and volume. Jarvis/Nothing OS inspired.
class QuickSettingsPanel extends StatefulWidget {
  const QuickSettingsPanel({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const QuickSettingsPanel(),
    );
  }

  @override
  State<QuickSettingsPanel> createState() => _QuickSettingsPanelState();
}

class _QuickSettingsPanelState extends State<QuickSettingsPanel> {
  bool _wifiEnabled = false;
  bool _bluetoothEnabled = false;
  bool _flashlightOn = false;
  int _volume = 50;
  double _brightness = 0.5;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final bridge = AndroidBridge.instance;
    final results = await Future.wait([
      bridge.isWifiEnabled(),
      bridge.isBluetoothEnabled(),
      bridge.getVolume(),
      bridge.getBrightness(),
    ]);

    if (mounted) {
      setState(() {
        _wifiEnabled = results[0] as bool;
        _bluetoothEnabled = results[1] as bool;
        _volume = results[2] as int;
        _brightness = results[3] as double;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      margin: EdgeInsets.only(top: topPadding + 40),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0020),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          // Drag Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 20),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'Quick Settings',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(
                    Icons.close_rounded,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 22,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(24),
              child: CircularProgressIndicator(
                color: Colors.white.withValues(alpha: 0.5),
                strokeWidth: 2,
              ),
            )
          else ...[
            // Toggle Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _ToggleTile(
                      icon: Icons.wifi_rounded,
                      label: 'WiFi',
                      isActive: _wifiEnabled,
                      activeColor: LauncherColors.cyan,
                      onTap: () async {
                        HapticGate.run(HapticFeedback.lightImpact);
                        final result = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.toggleWifi();
                        if (mounted) setState(() => _wifiEnabled = result);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ToggleTile(
                      icon: Icons.bluetooth_rounded,
                      label: 'Bluetooth',
                      isActive: _bluetoothEnabled,
                      activeColor: const Color(0xFF3B82F6),
                      onTap: () async {
                        HapticGate.run(HapticFeedback.lightImpact);
                        final result = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.toggleBluetooth();
                        if (mounted) setState(() => _bluetoothEnabled = result);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ToggleTile(
                      icon: Icons.flashlight_on_rounded,
                      label: 'Flashlight',
                      isActive: _flashlightOn,
                      activeColor: LauncherColors.gold,
                      onTap: () async {
                        HapticGate.run(HapticFeedback.lightImpact);
                        final newState = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.toggleFlashlight();
                        if (mounted) setState(() => _flashlightOn = newState);
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Brightness Slider
            _buildSlider(
              icon: Icons.brightness_6_rounded,
              label: 'Brightness',
              value: _brightness,
              onChanged: (v) async {
                setState(() => _brightness = v);
                await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.setBrightness(v);
              },
            ),

            const SizedBox(height: 12),

            // Volume Slider
            _buildSlider(
              icon: Icons.volume_up_rounded,
              label: 'Volume',
              value: _volume / 100,
              onChanged: (v) async {
                setState(() => _volume = (v * 100).toInt());
                await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.setVolume((v * 100).toInt());
              },
            ),

            const SizedBox(height: 32),
          ],
        ],
      ),
    );
  }

  Widget _buildSlider({
    required IconData icon,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Icon(
            icon,
            color: LauncherColors.accent.withValues(alpha: 0.7),
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: LauncherColors.accent,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
                thumbColor: Colors.white,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                trackHeight: 3,
              ),
              child: Slider(
                value: value.clamp(0.0, 1.0),
                onChanged: onChanged,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label == 'Volume' ? '${(value * 100).toInt()}%' : '${(value * 100).toInt()}',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isActive
              ? activeColor.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? activeColor.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
          children: [
            Icon(
              icon,
              color: isActive ? activeColor : Colors.white.withValues(alpha: 0.5),
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: isActive
                    ? activeColor.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.5),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
