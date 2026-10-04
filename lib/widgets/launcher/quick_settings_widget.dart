import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Launcher quick-settings panel.
///
/// All mutable state lives in [QuickSettingsController] (a dedicated
/// [ChangeNotifier]) instead of the widget's [State], so the panel itself is a
/// stateless renderer and the toggle/slider logic can be reused (and tested)
/// outside the widget tree.
class QuickSettingsWidget extends StatelessWidget {
  const QuickSettingsWidget({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<QuickSettingsController>(
        create: (_) => QuickSettingsController(),
        child: const _QuickSettingsPanel(),
      );
}

/// Holds the quick-settings values. Kept separate from the widget so business
/// state is not mixed into the render layer.
class QuickSettingsController extends ChangeNotifier {
  bool _wifiEnabled = true;
  bool _bluetoothEnabled = false;
  double _brightness = 0.7;
  double _volume = 0.5;

  bool get wifiEnabled => _wifiEnabled;
  bool get bluetoothEnabled => _bluetoothEnabled;
  double get brightness => _brightness;
  double get volume => _volume;

  void setWifiEnabled(bool value) {
    if (_wifiEnabled == value) return;
    _wifiEnabled = value;
    notifyListeners();
  }

  void setBluetoothEnabled(bool value) {
    if (_bluetoothEnabled == value) return;
    _bluetoothEnabled = value;
    notifyListeners();
  }

  void setBrightness(double value) {
    final double clamped = value.clamp(0.0, 1.0).toDouble();
    if (_brightness == clamped) return;
    _brightness = clamped;
    notifyListeners();
  }

  void setVolume(double value) {
    final double clamped = value.clamp(0.0, 1.0).toDouble();
    if (_volume == clamped) return;
    _volume = clamped;
    notifyListeners();
  }
}

class _QuickSettingsPanel extends StatelessWidget {
  const _QuickSettingsPanel();

  /// The panel never stretches wider than this, so tablets/foldables keep the
  /// toggles and sliders at a comfortable reading width instead of spreading
  /// the controls across the full viewport.
  static const double _maxPanelWidth = 420;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available = constraints.maxWidth;
        final Widget panel = _buildPanel(context);
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: <Color>[
                scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                scheme.primaryContainer.withValues(alpha: 0.25),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: available.isFinite && available > _maxPanelWidth
              ? SizedBox(width: _maxPanelWidth, child: panel)
              : panel,
        );
      },
    );
  }

  Widget _buildPanel(BuildContext context) {
    final QuickSettingsController c = context.watch<QuickSettingsController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Quick Settings',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          label: 'WiFi',
          value: c.wifiEnabled,
          onChanged: c.setWifiEnabled,
        ),
        _ToggleTile(
          label: 'Bluetooth',
          value: c.bluetoothEnabled,
          onChanged: c.setBluetoothEnabled,
        ),
        _SliderTile(
          label: 'Brightness',
          value: c.brightness,
          onChanged: c.setBrightness,
        ),
        _SliderTile(
          label: 'Volume',
          value: c.volume,
          onChanged: c.setVolume,
        ),
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        // SwitchListTile wraps itself in MergeSemantics, so the switch node
        // already carries the title as its label — no extra node needed and no
        // double announcement.
        title: Text(label),
        value: value,
        onChanged: onChanged,
        contentPadding: EdgeInsets.zero,
      );
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  static String _formatPercent(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: label,
            value: _formatPercent(value),
            excludeSemantics: true,
            child: Text('$label: ${_formatPercent(value)}'),
          ),
          Slider(
            value: value,
            onChanged: onChanged,
            label: '$label: ${_formatPercent(value)}',
            semanticFormatterCallback: _formatPercent,
          ),
        ],
      );
}