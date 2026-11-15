// lib/screens/utilities/e2e_sync_page.dart
//
// FEAT-SEC-003 — End-to-end encrypted device transfer.
//
// Export: pick a passphrase, generate an encrypted QR (cycled chunk-by-chunk)
// plus a shareable `.sync` file. Import: scan the sender's QR chunks with the
// camera, or pick a `.sync` file, then enter the same passphrase to decrypt
// and merge into local storage.
//
// The passphrase never leaves the device and is never encoded in the QR.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:anime_waifu/core/profile/profile_export_handler.dart';
import 'package:anime_waifu/services/backup/e2e_sync_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// E2E encrypted sync screen.
///
/// [dataProvider] and [exportBuilder] are injectable so widget tests can run
/// the full export flow without platform channels.
class E2eSyncPage extends StatefulWidget {
  const E2eSyncPage({super.key, this.dataProvider, this.exportBuilder});

  /// Supplies the archive to encrypt. Defaults to a local data gatherer.
  final Future<Map<String, dynamic>> Function()? dataProvider;

  /// Encrypts + writes the `.sync` file. Defaults to
  /// [E2eSyncService.exportEncrypted].
  final Future<E2eExportResult> Function(
    Map<String, dynamic> archive,
    String passphrase,
    String transferCode,
  )? exportBuilder;

  @override
  State<E2eSyncPage> createState() => _E2eSyncPageState();
}

class _E2eSyncPageState extends State<E2eSyncPage> {
  final TextEditingController _passphraseCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  late String _transferCode;
  E2eExportResult? _result;
  int _chunkIndex = 0;
  Timer? _cycleTimer;

  bool _scanning = false;
  MobileScannerController? _camCtrl;
  List<String> _scanned = <String>[];
  int? _expectedTotal;

  bool _busy = false;
  String? _status;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _transferCode = E2eSyncService.generateTransferCode();
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _camCtrl?.dispose();
    _passphraseCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = error;
    });
  }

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

  // ── Export ───────────────────────────────────────────────────────────────

  Future<void> _generate() async {
    final passphrase = _passphraseCtrl.text;
    if (passphrase.length < 8) {
      _setStatus('Passphrase must be at least 8 characters.', error: true);
      return;
    }
    if (passphrase != _confirmCtrl.text) {
      _setStatus('Passphrases do not match.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final dataProvider = widget.dataProvider ?? _defaultDataProvider;
      final archive = await dataProvider();
      final exportBuilder = widget.exportBuilder ?? E2eSyncService.exportEncrypted;
      final result = await exportBuilder(archive, passphrase, _transferCode);
      if (!mounted) return;
      setState(() {
        _result = result;
        _chunkIndex = 0;
      });
      _startCycling();
      _setStatus(
        result.fitsSingleQr
            ? 'Show this QR to the other device. Transfer code $_transferCode.'
            : 'Show these ${result.chunks.length} QR codes in order. '
                'Transfer code $_transferCode.',
      );
    } catch (e) {
      _setStatus('Export failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startCycling() {
    _cycleTimer?.cancel();
    final chunks = _result?.chunks ?? const <String>[];
    if (chunks.length <= 1) return;
    _cycleTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (!mounted) return;
      setState(() => _chunkIndex = (_chunkIndex + 1) % chunks.length);
    });
  }

  Future<void> _shareFile() async {
    final result = _result;
    if (result == null) return;
    await Share.shareXFiles(
      [XFile(result.file.path)],
      subject: 'O2-Waifu E2E sync',
      text: 'Import this file in O2-Waifu → E2E Sync. Transfer code '
          '${result.transferCode}.',
    );
  }

  void _regenerateCode() {
    _cycleTimer?.cancel();
    setState(() {
      _transferCode = E2eSyncService.generateTransferCode();
      _result = null;
      _chunkIndex = 0;
    });
  }

  // ── Import: QR scan ──────────────────────────────────────────────────────

  void _startScan() {
    final controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    setState(() {
      _camCtrl = controller;
      _scanning = true;
      _scanned = <String>[];
      _expectedTotal = null;
      _status = null;
    });
  }

  void _stopScan() {
    _camCtrl?.dispose();
    _camCtrl = null;
    if (mounted) setState(() => _scanning = false);
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.isEmpty) return;
    final E2eScannedChunk chunk;
    try {
      chunk = E2eSyncService.parseScannedChunk(raw);
    } on E2eSyncException catch (e) {
      _setStatus('Invalid sync code: ${e.message}', error: true);
      return;
    }
    if (chunk.transferCode != _transferCode) {
      _setStatus(
        'That QR belongs to transfer ${chunk.transferCode}, not $_transferCode.',
        error: true,
      );
      return;
    }
    final expected = _expectedTotal;
    if (expected != null && chunk.total != expected) {
      _setStatus('Chunk count changed mid-transfer — start again.', error: true);
      return;
    }
    final alreadyScanned = _scanned.contains(raw);
    setState(() {
      _expectedTotal = chunk.total;
      if (!alreadyScanned) _scanned.add(raw);
    });
    if (alreadyScanned) {
      _setStatus('Already scanned — ${_scanned.length}/${chunk.total}.');
      return;
    }
    if (_scanned.length >= chunk.total) {
      await _finishScan();
    } else {
      _setStatus('Scanned ${_scanned.length}/${chunk.total} — keep scanning.');
    }
  }

  Future<void> _finishScan() async {
    final passphrase = await _promptPassphrase();
    if (passphrase == null) {
      _stopScan();
      return;
    }
    _stopScan();
    await _importPayload(
      E2eSyncService.reassembleQrChunks(_scanned, transferCode: _transferCode),
      passphrase,
    );
  }

  // ── Import: file ─────────────────────────────────────────────────────────

  Future<void> _importFromFile() async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.any);
      final pickedPath = picked?.path;
      if (pickedPath == null) return;
      final passphrase = await _promptPassphrase();
      if (passphrase == null) return;
      final archive = await E2eSyncService.importFromFile(
        File(pickedPath),
        passphrase,
      );
      await _applyArchive(archive);
    } on E2eSyncException catch (e) {
      _setStatus('Import failed: ${e.message}', error: true);
    } catch (e) {
      _setStatus('Import failed: $e', error: true);
    }
  }

  // ── Shared import path ───────────────────────────────────────────────────

  Future<void> _importPayload(String payload, String passphrase) async {
    setState(() => _busy = true);
    try {
      final archive = E2eSyncService.importArchive(
        payload: payload,
        passphrase: passphrase,
      );
      await _applyArchive(archive);
    } on E2eSyncException catch (e) {
      _setStatus('Import failed: ${e.message}', error: true);
    } catch (e) {
      _setStatus('Import failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyArchive(Map<String, dynamic> archive) async {
    final current = await (widget.dataProvider ?? _defaultDataProvider)();
    final result = E2eSyncService.mergeArchive(incoming: archive, current: current);
    await E2eSyncService.applyMergeToLocalStores(result);
    _snack(
      'Imported: ${result.chatMessagesMerged} messages, '
      '${result.profileKeysMerged} profile fields, '
      '${result.settingsKeysMerged} settings.',
    );
    _setStatus(
      'Import complete.${result.hasConflicts ? ' Some keys conflicted.' : ''}',
    );
  }

  Future<String?> _promptPassphrase() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Enter sync passphrase'),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Passphrase shown on the other device',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  // ── Local data gatherer (default export payload) ─────────────────────────

  Future<Map<String, dynamic>> _defaultDataProvider() async {
    final prefs = await SharedPreferences.getInstance();
    final all = <String, Object?>{
      for (final key in prefs.getKeys()) key: prefs.get(key),
    };

    final profile = <String, dynamic>{
      for (final entry in all.entries)
        if (entry.key.startsWith('user_profile_') ||
            entry.key == 'profile_cache_v1')
          entry.key: entry.value,
    };

    final chat = <Map<String, dynamic>>[];
    for (final entry in all.entries) {
      final val = entry.value;
      if (entry.key == 'local_chat_cache_v1' && val is String) {
        try {
          final decoded = jsonDecode(val);
          if (decoded is List) {
            chat.addAll(
              decoded
                  .whereType<Map<dynamic, dynamic>>()
                  .map((e) => Map<String, dynamic>.from(e)),
            );
          }
        } catch (_) {
          // Corrupt cache — skip it.
        }
      }
    }

    final affection = AffectionService.instance;
    final affectionMap = <String, dynamic>{
      'points': affection.points,
      'streakDays': affection.streakDays,
      'levelName': affection.levelName,
      'levelProgress': affection.levelProgress,
    };

    final settings = <String, dynamic>{
      for (final entry in all.entries)
        if (!entry.key.startsWith('user_profile_') &&
            entry.key != 'profile_cache_v1' &&
            !entry.key.startsWith('local_chat_cache'))
          entry.key: entry.value,
    };

    return ProfileExportHandler.buildExportArchive(
      profile: profile,
      chat: chat,
      affection: affectionMap,
      settings: settings,
    );
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('E2E Sync')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Transfer your companion to a new device without a server. '
              'The archive is encrypted with your passphrase — only the two '
              'devices can read it.',
            ),
            const SizedBox(height: 16),
            _buildTransferCodeCard(),
            const SizedBox(height: 16),
            _buildPassphraseCard(),
            if (_result != null) ...[
              const SizedBox(height: 16),
              _buildQrCard(),
            ],
            const SizedBox(height: 16),
            _buildImportCard(),
            if (_scanning) ...[
              const SizedBox(height: 16),
              _buildScannerCard(),
            ],
            if (_status != null) ...[
              const SizedBox(height: 16),
              _buildStatusCard(),
            ],
            if (_busy) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTransferCodeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tag_rounded, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Transfer code',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: _regenerateCode,
                  child: const Text('New code'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _transferCode,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Read this code to the other device — it pairs the two phones '
              'and is not a password.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassphraseCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '1 · Encrypt on this device',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passphraseCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Passphrase',
                hintText: 'At least 8 characters',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _generate,
              icon: const Icon(Icons.qr_code_rounded),
              label: const Text('Generate encrypted QR'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQrCard() {
    final result = _result;
    if (result == null) return const SizedBox.shrink();
    final chunks = result.chunks;
    final safeIndex = _chunkIndex.clamp(0, chunks.length - 1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              chunks.length == 1
                  ? 'Scan with the other device'
                  : 'Chunk ${safeIndex + 1} of ${chunks.length} — cycles automatically',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: chunks[safeIndex],
                version: QrVersions.auto,
                size: 240,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _shareFile,
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share .sync file instead'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '2 · Import on the other device',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Scan the sender\'s QR codes here, or pick the shared .sync '
              'file. The passphrase is never transmitted.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _startScan,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan QR'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _importFromFile,
                  icon: const Icon(Icons.file_open_rounded),
                  label: const Text('Import .sync file'),
                ),
              ],
            ),
            if (_scanned.isNotEmpty && _expectedTotal != null) ...[
              const SizedBox(height: 8),
              Text('Scanned ${_scanned.length}/$_expectedTotal chunks'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScannerCard() {
    final controller = _camCtrl;
    if (controller == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 300,
                width: double.infinity,
                child: MobileScanner(
                  controller: controller,
                  onDetect: _onDetect,
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _stopScan,
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Stop scanning'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      color: _statusIsError
          ? Theme.of(context).colorScheme.errorContainer
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              _statusIsError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(_status ?? '')),
          ],
        ),
      ),
    );
  }
}
