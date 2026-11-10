import 'package:flutter/material.dart';

import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';

/// FEAT-SEC-002 — Zero-Telemetry Local Privacy Mode settings page.
///
/// One switch: while on, Crashlytics collection is disabled and
/// cloud/Firestore sync is paused (local data keeps working).
class PrivacyModePage extends StatefulWidget {
  const PrivacyModePage({super.key});

  static const routeName = '/privacy-mode';

  @override
  State<PrivacyModePage> createState() => _PrivacyModePageState();
}

class _PrivacyModePageState extends State<PrivacyModePage> {
  final _service = PrivacyModeService.instance;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onChanged);
  }

  @override
  void dispose() {
    _service.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle(bool value) async {
    await _service.setEnabled(value);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Zero-telemetry mode on — crash reporting and cloud sync paused.'
              : 'Zero-telemetry mode off — normal sync resumed.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _service.isEnabled;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Mode'),
        actions: [
          if (enabled) const Padding(
            padding: EdgeInsets.only(right: 12),
            child: PrivacyModeBadge(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Zero-Telemetry Mode'),
            subtitle: const Text(
              'Disables crash reporting and pauses cloud sync. '
              'Everything stays on this device.',
            ),
            value: enabled,
            onChanged: _toggle,
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              enabled ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
            ),
            title: const Text('Cloud sync'),
            subtitle: Text(enabled ? 'Paused (local-only)' : 'On'),
          ),
          ListTile(
            leading: Icon(
              enabled ? Icons.bug_report_outlined : Icons.bug_report_rounded,
            ),
            title: const Text('Crash reporting'),
            subtitle: Text(enabled ? 'Disabled' : 'Follows Privacy settings'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Note: features you invoke directly (chat, image generation) '
            'still use the network. This mode stops telemetry and '
            'background cloud sync.',
          ),
        ],
      ),
    );
  }
}

/// Small offline/privacy badge for app bars and settings headers.
/// Renders nothing when zero-telemetry mode is off.
class PrivacyModeBadge extends StatelessWidget {
  const PrivacyModeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PrivacyModeService.instance,
      builder: (context, _) {
        if (!PrivacyModeService.instance.isEnabled) {
          return const SizedBox.shrink();
        }
        return const Chip(
          avatar: Icon(Icons.privacy_tip_rounded, size: 16),
          label: Text('OFFLINE / PRIVATE'),
          visualDensity: VisualDensity.compact,
        );
      },
    );
  }
}
