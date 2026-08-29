import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// Quick settings grid — WiFi, Bluetooth, Flashlight, Airplane, DND, Auto-rotate.
///
/// Compact 2×3 grid with animated toggle states.
class QuickSettingsGrid extends StatefulWidget {
  const QuickSettingsGrid({super.key});

  @override
  State<QuickSettingsGrid> createState() => _QuickSettingsGridState();
}

class _QuickSettingsGridState extends State<QuickSettingsGrid> {
  final Map<String, bool> _toggles = {
    'WiFi': false,
    'Bluetooth': false,
    'Flashlight': false,
    'Airplane': false,
    'DND': false,
    'Auto-rotate': true,
    'Dark Mode': false,
  };

  final Map<String, IconData> _icons = {
    'WiFi': Icons.wifi_rounded,
    'Bluetooth': Icons.bluetooth_rounded,
    'Flashlight': Icons.flashlight_on_rounded,
    'Airplane': Icons.airplanemode_active_rounded,
    'DND': Icons.do_not_disturb_on_rounded,
    'Auto-rotate': Icons.screen_rotation_rounded,
    'Dark Mode': Icons.dark_mode_rounded,
  };

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        bridge.isWifiEnabled(),
        bridge.isBluetoothEnabled(),
      ]);
      if (mounted) {
        setState(() {
          _toggles['WiFi'] = results[0] == true;
          _toggles['Bluetooth'] = results[1] == true;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggle(String key, bool current) async {
    HapticFeedback.lightImpact();
    bool newState;
    switch (key) {
      case 'WiFi':
        newState = await AndroidBridge.instance.toggleWifi();
        break;
      case 'Bluetooth':
        newState = await AndroidBridge.instance.toggleBluetooth();
        break;
      case 'Flashlight':
        newState = await AndroidBridge.instance.toggleFlashlight();
        break;
      case 'Airplane':
        try {
          final result = await AndroidBridge.instance.toggleAirplaneMode();
          newState = result;
        } catch (_) {
          newState = !current;
        }
        break;
      case 'DND':
        try {
          await AndroidBridge.instance.toggleDnd();
          newState = !current;
        } catch (_) {
          newState = !current;
        }
        break;
      case 'Dark Mode': {
        final sp = context.read<SettingsProvider>();
        sp.darkModeEnabled = !sp.darkModeEnabled;
        sp.toggleThemeMode();
        newState = sp.darkModeEnabled;
        break;
      }
      case 'Auto-rotate':
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$key toggle requires system permission'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        newState = _toggles[key]!;
        break;
      default:
        newState = !current;
    }
    if (mounted) {
      setState(() => _toggles[key] = newState);
    }
  }

  @override
  Widget build(BuildContext context) {
    final _sp = context.read<SettingsProvider>();
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: LauncherColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: LauncherColors.cyan.withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'QUICK SETTINGS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.4,
            children: [
              ..._toggles.entries.map((entry) {
                final isDarkMode = entry.key == 'Dark Mode';
                final isOn = isDarkMode ? _sp.darkModeEnabled : entry.value;
                return _ToggleTile(
                  icon: _icons[entry.key]!,
                  label: entry.key,
                  isOn: isOn,
                  onTap: _isLoading
                      ? null
                      : () => _toggle(entry.key, isOn),
                );
              }),
              _ToggleTile(
                icon: Icons.settings_rounded,
                label: 'Settings',
                isOn: false,
                onTap: () async {
                  try {
                    await launchUrl(
                      Uri.parse('android.settings.SETTINGS'),
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Open system settings manually'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isOn;
  final VoidCallback? onTap;

  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.isOn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOn
        ? LauncherColors.cyan
        : Colors.white.withValues(alpha: 0.3);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isOn
              ? LauncherColors.cyan.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOn
                ? LauncherColors.cyan.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color.withValues(alpha: 0.8),
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
