import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;

class SmartHomeWidget extends StatefulWidget {
  const SmartHomeWidget({super.key});

  @override
  State<SmartHomeWidget> createState() => _SmartHomeWidgetState();
}

class _SmartHomeWidgetState extends State<SmartHomeWidget> {
  bool _lightsOn = true;
  bool _acOn = true;
  int _acTemp = 22;
  bool _tvOn = false;
  bool _loaded = false;

  static const _lightsKey = 'smart_home_lights';
  static const _acKey = 'smart_home_ac';
  static const _acTempKey = 'smart_home_ac_temp';
  static const _tvKey = 'smart_home_tv';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _load();
      _loaded = true;
    }
  }

  void _load() {
    final prefs = PrefsCache.instance;
    setState(() {
      _lightsOn = prefs.getBool(_lightsKey) ?? true;
      _acOn = prefs.getBool(_acKey) ?? true;
      _acTemp = prefs.getInt(_acTempKey) ?? 22;
      _tvOn = prefs.getBool(_tvKey) ?? false;
    });
  }

  void _saveAndUpdate(VoidCallback update) {
    update();
    final prefs = PrefsCache.instance;
    prefs.setBool(_lightsKey, _lightsOn);
    prefs.setBool(_acKey, _acOn);
    prefs.setInt(_acTempKey, _acTemp);
    prefs.setBool(_tvKey, _tvOn);
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF34D399)],
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.home_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Text('Smart Home',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          _deviceRow(
            Icons.lightbulb_outline,
            'Lights',
            _lightsOn,
            () => _saveAndUpdate(() => _lightsOn = !_lightsOn),
          ),
          const SizedBox(height: 8),
          _deviceRow(
            Icons.ac_unit_rounded,
            'AC $_acTemp\u00b0C',
            _acOn,
            () => _saveAndUpdate(() {
                  _acOn = !_acOn;
                  HapticFeedback.lightImpact();
                }),
            trailing: GestureDetector(
              onTap: () {
                _saveAndUpdate(() => _acTemp = (_acTemp % 30) + 18);
                HapticFeedback.selectionClick();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_acTemp\u00b0',
                  style: GoogleFonts.outfit(
                    color: const Color(0xFF10B981),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _deviceRow(
            Icons.tv_rounded,
            'TV',
            _tvOn,
            () => _saveAndUpdate(() => _tvOn = !_tvOn),
          ),
        ],
      ),
    );
  }

  Widget _deviceRow(
    IconData icon,
    String label,
    bool isOn,
    VoidCallback onToggle, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon,
            size: 16,
            color: isOn
                ? const Color(0xFF10B981)
                : Colors.white.withValues(alpha: 0.3)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: GoogleFonts.outfit(
                  color: isOn
                      ? Colors.white.withValues(alpha: 0.85)
                      : Colors.white.withValues(alpha: 0.4),
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ),
        if (trailing != null) ...[
          trailing,
          const SizedBox(width: 8),
        ],
        SizedBox(
          height: 22,
          child: Switch.adaptive(
            value: isOn,
            onChanged: (_) => onToggle(),
            activeColor: const Color(0xFF10B981),
          ),
        ),
      ],
    );
  }
}
