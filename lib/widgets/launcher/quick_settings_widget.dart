import 'package:flutter/material.dart';

class QuickSettingsWidget extends StatefulWidget {
  const QuickSettingsWidget({super.key});

  @override
  State<QuickSettingsWidget> createState() => _QuickSettingsWidgetState();
}

class _QuickSettingsWidgetState extends State<QuickSettingsWidget> {
  bool _wifiEnabled = true;
  bool _bluetoothEnabled = false;
  double _brightness = 0.7;
  double _volume = 0.5;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.grey.withAlpha(50), Colors.blueGrey.withAlpha(30)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
        children: [
          const Text('Quick Settings', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildToggle('WiFi', _wifiEnabled, (v) => setState(() => _wifiEnabled = v)),
          _buildToggle('Bluetooth', _bluetoothEnabled, (v) => setState(() => _bluetoothEnabled = v)),
          _buildSlider('Brightness', _brightness, (v) => setState(() => _brightness = v)),
          _buildSlider('Volume', _volume, (v) => setState(() => _volume = v)),
        ],
      ),
    );
  }

  Widget _buildToggle(String label, bool value, Function(bool) onChanged) {
    return SwitchListTile(title: Text(label), value: value, onChanged: onChanged);
  }

  Widget _buildSlider(String label, double value, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${(value * 100).round()}%'),
        Slider(value: value, onChanged: onChanged),
      ],
    );
  }
}