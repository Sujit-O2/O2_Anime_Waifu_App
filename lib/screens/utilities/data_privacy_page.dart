import 'package:flutter/material.dart';

import 'package:anime_waifu/core/profile/profile_export_handler.dart';

/// FEAT-SEC-005 — GDPR Data Privacy: one-tap export + guarded purge.
class DataPrivacyPage extends StatefulWidget {
  const DataPrivacyPage({super.key});

  @override
  State<DataPrivacyPage> createState() => _DataPrivacyPageState();
}

class _DataPrivacyPageState extends State<DataPrivacyPage> {
  bool _busy = false;

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.redAccent : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await ProfileExportHandler.instance.exportAll();
      _snack('Export ready — choose where to save it.');
    } catch (e) {
      _snack('Export failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmPurge() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This permanently erases your profile, chat history, affection '
          'progress, settings and local databases from this device. '
          'This cannot be undone. Export first if you need a copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final result = await ProfileExportHandler.instance.purgeAll();
      _snack(
        result.ok
            ? 'All local data deleted.'
            : 'Purge finished with warnings: ${result.failedSteps.join(', ')}',
        error: !result.ok,
      );
    } catch (e) {
      _snack('Purge failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data & Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Your data stays on this device. Export a full copy anytime, '
            'or permanently erase everything in one tap.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.file_download_rounded),
            label: const Text('Export all my data (JSON)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => Navigator.pushNamed(context, '/e2e-sync'),
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text('E2E Encrypted Sync (QR)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => Navigator.pushNamed(context, '/privacy-mode'),
            icon: const Icon(Icons.privacy_tip_rounded),
            label: const Text('Zero-Telemetry Privacy Mode'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _confirmPurge,
            icon: const Icon(Icons.delete_forever_rounded,
                color: Colors.redAccent),
            label: const Text('Delete all my data',
                style: TextStyle(color: Colors.redAccent)),
          ),
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
