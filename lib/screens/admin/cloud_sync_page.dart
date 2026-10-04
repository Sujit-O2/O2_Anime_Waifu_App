import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/database_storage/cloud_settings_sync_service.dart';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class CloudSyncPage extends StatefulWidget {
  const CloudSyncPage({super.key});

  @override
  State<CloudSyncPage> createState() => _CloudSyncPageState();
}

class _CloudSyncPageState extends State<CloudSyncPage> {
  final CloudSettingsSyncService _sync = CloudSettingsSyncService();
  bool _syncing = false;
  bool _restoring = false;
  DateTime? _lastSync;
  final Map<String, bool> _syncItems = {
    'Dream Journal': true,
    'Notes Pad': true,
    'Habit Tracker': true,
    'Goal Tracker': true,
    'Bucket List': true,
    'Budget Coach': true,
    'XP & Affection Points': true,
  };

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('cloud_sync'));
    _loadLastSync();
  }

  Future<void> _loadLastSync() async {
    final prefs = PrefsCache.instance;
    final ts = prefs.getString('last_cloud_sync');
    if (mounted) {
      setState(() => _lastSync = ts == null ? null : DateTime.tryParse(ts));
    }
  }

  String _fmtDuration(DateTime? dt) {
    if (dt == null) return 'Never';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Cloud Sync',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSyncStatusCard(),
          const SizedBox(height: 16),
          _buildSyncItemsCard(),
          const SizedBox(height: 16),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildSyncStatusCard() {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF3B82F6).withValues(alpha: 0.1),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  user != null
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  color: const Color(0xFF3B82F6),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.email ?? 'Not signed in',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Last sync: ${_fmtDuration(_lastSync)}',
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        color: Colors.white.withValues(alpha: 0.38),
                      ),
                    ),
                  ],
                ),
              ),
              if (_syncing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSyncItemsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sync Items',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          ..._syncItems.entries.map((e) => _syncToggle(e.key, e.value)),
        ],
      ),
    );
  }

  Widget _syncToggle(String label, bool value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.60),
              ),
            ),
          ),
          Switch(
            value: value,
            activeColor: const Color(0xFF3B82F6),
            onChanged: (v) => setState(() => _syncItems[label] = v),
          ),
        ],
      ),
    );
  }

  /// Shows a result snackbar (guards `mounted` internally).
  void _showResult(String message, {required bool success}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit(fontSize: 12)),
        backgroundColor: success
            ? const Color(0xFF22C55E)
            : Theme.of(context).colorScheme.error,
      ),
    );
  }

  /// Real cloud backup of all (non-sensitive) settings via
  /// [CloudSettingsSyncService]. Requires an authenticated user.
  Future<void> _syncToCloud() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showResult('Sign in to sync your data to the cloud', success: false);
      return;
    }

    setState(() => _syncing = true);
    try {
      await _sync.initialize();
      if (!_sync.isSyncEnabled) {
        // enableCloudSync performs the initial full backup itself.
        final ok = await _sync.enableCloudSync(uid);
        if (!ok) throw Exception('Could not enable cloud sync');
      } else {
        await _sync.backupSettingsToCloud(uid);
      }

      final syncedAt = _sync.lastSyncTime ?? DateTime.now();
      await PrefsCache.instance.setString(
        'last_cloud_sync',
        syncedAt.toIso8601String(),
      );
      if (!mounted) return;
      setState(() => _lastSync = syncedAt);
      HapticGate.run(HapticFeedback.heavyImpact);
      _showResult('Synced successfully', success: true);
    } catch (e, st) {
      AppLogger.debug('Cloud Sync Page', 'Sync failed: $e');
      _showResult('Sync failed — please try again', success: false);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  /// Real restore of settings from the cloud backup document.
  Future<void> _restoreFromCloud() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showResult('Sign in to restore your cloud backup', success: false);
      return;
    }

    setState(() => _restoring = true);
    try {
      await _sync.initialize();
      final restored = await _sync.restoreSettingsFromCloud(uid);
      HapticGate.run(HapticFeedback.lightImpact);
      if (restored == null) {
        _showResult('No cloud backup found for this account', success: false);
      } else {
        _showResult('Restored ${restored.length} settings', success: true);
      }
    } catch (e, st) {
      AppLogger.debug('Cloud Sync Page', 'Restore failed: $e');
      _showResult('Restore failed — please try again', success: false);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _syncing ? null : _syncToCloud,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _syncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Sync to Cloud',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _restoring ? null : _restoreFromCloud,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _restoring
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Restore',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.54),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
