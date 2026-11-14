// C74 — User Privacy Controls UI.
//
// A full Material 3 settings screen that gives users granular control over
// what data the app collects, processes, and stores.

library;

import 'dart:convert' show jsonEncode;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:anime_waifu/core/security/data_retention_service.dart';
import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:anime_waifu/services/utilities_core/crash_reporting_service.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'PrivacyControlsScreen';

/// Device-only fallback uid for the data-retention store when the user is not
/// signed in to Firebase Auth. Firestore queries keyed by this value match
/// nothing by design; local SQLite rows key on it and stay addressable by
/// export/erasure.
const String _signedOutUid = 'local_signed_out_user';

// ---------------------------------------------------------------------------
// PrivacyControlsScreen
// ---------------------------------------------------------------------------

/// C74 — Privacy settings screen.
///
/// Sections:
///  1. Data Collection — analytics & crash reporting toggles.
///  2. AI Processing   — personalisation & voice recording toggles.
///  3. Data Management — export data, delete account, clear local data.
class PrivacyControlsScreen extends StatefulWidget {
  const PrivacyControlsScreen({super.key});

  static const routeName = '/privacy-controls';

  @override
  State<PrivacyControlsScreen> createState() => _PrivacyControlsScreenState();
}

class _PrivacyControlsScreenState extends State<PrivacyControlsScreen> {
  final _guard = PrivacyGuard.instance;

  // Consent state — initialised from PrivacyGuard.
  late bool _analyticsEnabled;
  late bool _crashReportingEnabled;
  late bool _personalizationEnabled;
  late bool _voiceRecordingEnabled;

  bool _loading = false;

  /// The signed-in Firebase Auth uid, or [_signedOutUid] when signed out.
  String get _currentUid =>
      FirebaseAuth.instance.currentUser?.uid ?? _signedOutUid;

  bool get _signedOut => FirebaseAuth.instance.currentUser == null;

  @override
  void initState() {
    super.initState();
    _analyticsEnabled = _guard.isConsentGiven(PrivacyFeature.analytics);
    _crashReportingEnabled =
        _guard.isConsentGiven(PrivacyFeature.crashReporting);
    _personalizationEnabled =
        _guard.isConsentGiven(PrivacyFeature.aiPersonalization);
    _voiceRecordingEnabled =
        _guard.isConsentGiven(PrivacyFeature.aiPersonalization);
  }

  // ─── Toggle helpers ──────────────────────────────────────────────────────

  Future<void> _setConsent(
      PrivacyFeature feature, bool value, VoidCallback updateState) async {
    await _guard.setConsent(feature, given: value);
    if (feature == PrivacyFeature.crashReporting) {
      await CrashlyticsReporter.setCollectionEnabled(value);
      await CrashReportingService().applyConsentChange();
    }
    if (!mounted) return;
    setState(updateState);
  }

  // ─── Data management actions ─────────────────────────────────────────────

  Future<void> _exportData(BuildContext context) async {
    setState(() => _loading = true);
    try {
      if (_signedOut && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Signed out — exporting data stored on this device only.',
            ),
          ),
        );
      }
      final data =
          await DataRetentionService.instance.exportUserData(_currentUid);
      final json = jsonEncode(data);
      await SharePlus.instance.share(
        ShareParams(
          text: json,
          subject: 'O2 Waifu — My Data Export',
        ),
      );
    } catch (e, st) {
      AppLogger.error(_tag, 'Export failed', e, st);
      if (context.mounted) {
        _showErrorSnackbar(context, 'Export failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clearLocalData(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      title: 'Clear Local Data',
      message:
          'This will delete all cached messages, logs, and offline data '
          'from this device. Cloud data is not affected.\n\n'
          'This action cannot be undone.',
      confirmLabel: 'Clear',
      isDestructive: true,
    );
    if (!confirmed) return;

    if (!mounted) return;
    setState(() => _loading = true);
    try {
      await DataRetentionService.instance.runRetentionPolicy();
      await CrashReportingService().clearAllData();
      AppLog.instance.clearAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Local data cleared.')),
        );
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Clear local data failed', e, st);
      if (context.mounted) {
        _showErrorSnackbar(context, 'Could not clear data. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    // Step 1: user must type DELETE to confirm.
    final typed = await _showDeleteConfirmDialog(context);
    if (typed != 'DELETE') return;

    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final bool signedOut = _signedOut;
      await DataRetentionService.instance.deleteUserData(_currentUid);
      AppLogger.info(_tag, 'Account deletion completed.');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              signedOut
                  ? 'Signed out — all data stored on this device was deleted.'
                  : 'Account and all data deleted.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Account deletion failed', e, st);
      if (context.mounted) {
        _showErrorSnackbar(context, 'Deletion failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── Dialogs ─────────────────────────────────────────────────────────────

  Future<bool> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Shows a dialog that requires the user to type 'DELETE' to confirm
  /// account deletion. Returns the typed string (caller checks equality).
  Future<String> _showDeleteConfirmDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete your account and all associated '
              'data from both this device and the cloud.\n\n'
              'This action is irreversible.',
            ),
            const SizedBox(height: 16),
            const Text(
              'Type DELETE to confirm:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'DELETE',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result ?? '';
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Controls'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // ── Data Collection ──────────────────────────────────────────
              _SectionHeader(
                icon: Icons.analytics_outlined,
                label: 'Data Collection',
                color: cs.primary,
              ),
              _PrivacyTile(
                title: 'Analytics',
                subtitle:
                    'Help improve the app by sharing anonymous usage data.',
                value: _analyticsEnabled,
                onChanged: (v) => _setConsent(
                  PrivacyFeature.analytics,
                  v,
                  () => _analyticsEnabled = v,
                ),
              ),
              _PrivacyTile(
                title: 'Crash Reporting',
                subtitle:
                    'Automatically send crash reports so bugs can be fixed faster.',
                value: _crashReportingEnabled,
                onChanged: (v) => _setConsent(
                  PrivacyFeature.crashReporting,
                  v,
                  () => _crashReportingEnabled = v,
                ),
              ),

              const SizedBox(height: 24),

              // ── AI Processing ────────────────────────────────────────────
              _SectionHeader(
                icon: Icons.psychology_outlined,
                label: 'AI Processing',
                color: cs.secondary,
              ),
              _PrivacyTile(
                title: 'AI Personalisation',
                subtitle:
                    'Allow your companion to learn from conversations and '
                    'tailor responses to you.',
                value: _personalizationEnabled,
                onChanged: (v) => _setConsent(
                  PrivacyFeature.aiPersonalization,
                  v,
                  () => _personalizationEnabled = v,
                ),
              ),
              _PrivacyTile(
                title: 'Voice Recording',
                subtitle:
                    'Allow the app to record your voice for wake-word '
                    'detection and speech commands.',
                value: _voiceRecordingEnabled,
                onChanged: (v) {
                  // Voice recording consent is tied to AI personalisation.
                  _setConsent(
                    PrivacyFeature.aiPersonalization,
                    v,
                    () => _voiceRecordingEnabled = v,
                  );
                },
              ),

              const SizedBox(height: 24),

              // ── Data Management ──────────────────────────────────────────
              _SectionHeader(
                icon: Icons.storage_outlined,
                label: 'Data Management',
                color: cs.tertiary,
              ),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Export My Data'),
                subtitle: const Text(
                    'Download a copy of all data stored about you.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _loading ? null : () => _exportData(context),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text('Clear Local Data'),
                subtitle: const Text(
                    'Remove cached messages and logs from this device.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _loading ? null : () => _clearLocalData(context),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: cs.error,
                ),
                title: Text(
                  'Delete Account',
                  style: TextStyle(color: cs.error),
                ),
                subtitle: const Text(
                    'Permanently remove your account and all data.'),
                trailing: Icon(Icons.chevron_right, color: cs.error),
                onTap: _loading ? null : () => _deleteAccount(context),
              ),

              const SizedBox(height: 32),

              // ── Privacy notice ───────────────────────────────────────────
              Card(
                color: cs.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: cs.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your privacy matters. All data is stored locally '
                          'on your device by default. Cloud sync only occurs '
                          'with your explicit consent.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),

          // Loading overlay.
          if (_loading)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black26,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helper widgets
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  letterSpacing: 1.2,
                ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyTile extends StatelessWidget {
  const _PrivacyTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
