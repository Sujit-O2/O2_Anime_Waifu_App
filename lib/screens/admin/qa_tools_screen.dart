// lib/screens/admin/qa_tools_screen.dart
// AL44 — QA tools: clear image cache, reset prefs, dump local DB stats.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/shared_prefs_cache.dart';
import 'package:anime_waifu/services/ar/model_cache_service.dart';

const String _tag = 'QaToolsScreen';

class QaToolsScreen extends StatefulWidget {
  const QaToolsScreen({super.key});

  @override
  State<QaToolsScreen> createState() => _QaToolsScreenState();
}

class _QaToolsScreenState extends State<QaToolsScreen> {
  String _status = 'Ready';

  void _setStatus(String msg) {
    if (mounted) setState(() => _status = msg);
    AppLogger.info(_tag, msg);
  }

  Future<void> _clearImageCache() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    _setStatus('✅ Flutter image cache cleared');
  }

  Future<void> _clear3dCache() async {
    await ModelCacheService.instance.clearAll();
    _setStatus('✅ 3D model cache cleared');
  }

  Future<void> _show3dCacheSize() async {
    final bytes = await ModelCacheService.instance.cacheSize();
    _setStatus('3D Model cache: ${(bytes / 1024).toStringAsFixed(1)} KB');
  }

  Future<void> _dumpPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().toList()..sort();
    final buf = StringBuffer('SharedPreferences (${keys.length} keys):\n');
    for (final k in keys.take(60)) {
      buf.writeln('  $k = ${prefs.get(k)}');
    }
    if (keys.length > 60) buf.writeln('  …and ${keys.length - 60} more');
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    _setStatus('✅ ${keys.length} prefs dumped to clipboard');
  }

  Future<void> _resetPrefs() async {
    final ok = await _confirm(
      'Reset ALL SharedPreferences?',
      'This clears every setting. The app will behave as freshly installed.',
    );
    if (!ok) return;
    await PrefsCache.instance.clear();
    _setStatus('✅ SharedPreferences cleared');
  }

  Future<bool> _confirm(String title, String body) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🧪 QA Tools'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.teal.shade50,
            padding: const EdgeInsets.all(12),
            child: Text(_status, style: const TextStyle(fontFamily: 'monospace')),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header('Cache'),
                _tile(Icons.image_not_supported_outlined, 'Clear Image Cache',
                    'Frees Flutter PaintingBinding image cache', _clearImageCache),
                _tile(Icons.view_in_ar_outlined, 'Clear 3D Model Cache',
                    'Deletes cached .glb files from disk', _clear3dCache),
                _tile(Icons.bar_chart, 'Show 3D Cache Size', null, _show3dCacheSize),
                const SizedBox(height: 16),
                _header('Preferences'),
                _tile(Icons.copy, 'Dump Prefs to Clipboard',
                    'First 60 keys copied as text', _dumpPrefs),
                _tile(Icons.delete_forever, 'Reset All SharedPreferences',
                    '⚠️ Destructive — clears everything', _resetPrefs,
                    color: Colors.red),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Colors.teal)),
      );

  Widget _tile(IconData icon, String title, String? sub, VoidCallback onTap,
      {Color? color}) =>
      Card(
        child: ListTile(
          leading: Icon(icon, color: color ?? Colors.teal),
          title: Text(title),
          subtitle: sub != null ? Text(sub) : null,
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
