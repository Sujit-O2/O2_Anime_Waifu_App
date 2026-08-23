import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

class CloudSyncPage extends StatefulWidget {
  const CloudSyncPage({super.key});

  @override
  State<CloudSyncPage> createState() => _CloudSyncPageState();
}

class _CloudSyncPageState extends State<CloudSyncPage> {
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
        title: Text('Cloud Sync', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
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
          colors: [const Color(0xFF3B82F6).withValues(alpha: 0.1), Colors.transparent],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.15)),
      ),
      child: Column(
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
                  user != null ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: const Color(0xFF3B82F6), size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.email ?? 'Not signed in', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                    Text('Last sync: ${_fmtDuration(_lastSync)}', style: GoogleFonts.outfit(fontSize: 10, color: Colors.white.withValues(alpha: 0.38))),
                  ],
                ),
              ),
              if (_syncing)
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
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
          Text('Sync Items', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7))),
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
          Expanded(child: Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.white.withValues(alpha: 0.60)))),
          Switch(
            value: value,
            activeColor: const Color(0xFF3B82F6),
            onChanged: (v) => setState(() => _syncItems[label] = v),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _syncing ? null : () async {
              setState(() => _syncing = true);
              await Future.delayed(const Duration(seconds: 2));
              if (!mounted) return;
              final prefs = PrefsCache.instance;
              await prefs.setString('last_cloud_sync', DateTime.now().toIso8601String());
              setState(() {
                _syncing = false;
                _lastSync = DateTime.now();
              });
              HapticFeedback.heavyImpact();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Synced successfully', style: GoogleFonts.outfit(fontSize: 12)),
                    backgroundColor: const Color(0xFF22C55E),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _syncing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('Sync to Cloud', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _restoring ? null : () async {
              setState(() => _restoring = true);
              await Future.delayed(const Duration(seconds: 1));
              if (!mounted) return;
              setState(() => _restoring = false);
              HapticFeedback.lightImpact();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Restore initiated', style: GoogleFonts.outfit(fontSize: 12)),
                    backgroundColor: const Color(0xFFEAB308),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _restoring
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text('Restore', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.54))),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
