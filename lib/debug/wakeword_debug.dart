import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Developer debug page for the wake-word engine.
///
/// Open via the toolbar debug button (route name: `wakeDebug`). Uses the
/// [WakeWordService] singleton directly, exposing running state plus
/// Start / Stop / Restart / Test-trigger controls so the full wake -> STT ->
/// assistant tunnel can be verified on-device without speaking.
class WakewordDebugPage extends StatefulWidget {
  const WakewordDebugPage({super.key});

  @override
  State<WakewordDebugPage> createState() => _WakewordDebugPageState();
}

class _WakewordDebugPageState extends State<WakewordDebugPage> {
  final svc = WakeWordService();

  Future<void> _start() async {
    try {
      await svc.start();
      _snack(
        svc.isRunning
            ? 'Wake engine started'
            : 'Wake engine not initialised — enable wake word in settings first',
      );
    } catch (e, st) {
      AppLogger.error('WakewordDebugPage._start', '', e, st);
      _snack('Start failed: $e');
    }
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _stop() async {
    await svc.stop();
    _snack('Wake engine stopped');
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _restart() async {
    await svc.stop();
    await _start();
  }

  void _testTrigger() {
    svc.testTriggerByIndex(0);
    _snack('Manual trigger fired (index 0)');
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(/* TODO(i18n) */ msg)));
  }

  @override
  Widget build(BuildContext context) {
    final keywords = svc.loadedKeywords;
    final running = svc.isRunning;
    final debug = WakeWordService.enableDebugLogging;
    return Scaffold(
      appBar: AppBar(
        title: const Text(/* TODO(i18n) */ 'Wakeword Debug'),
        centerTitle: true,
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Toggle verbose logs',
              icon: Icon(
                debug ? Icons.bug_report_rounded : Icons.bug_report_outlined,
              ),
              onPressed: () {
                WakeWordService.enableDebugLogging = !debug;
                setState(() {});
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Engine State',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                _statusChip(
                  'Running',
                  running,
                  running ? Colors.green : Colors.red,
                ),
                _statusChip(
                  'Debug logs',
                  debug,
                  debug ? Colors.amber : Colors.grey,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: running ? null : _start,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(/* TODO(i18n) */ 'Start'),
                ),
                ElevatedButton.icon(
                  onPressed: running ? _stop : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text(/* TODO(i18n) */ 'Stop'),
                ),
                OutlinedButton.icon(
                  onPressed: _restart,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(/* TODO(i18n) */ 'Restart'),
                ),
                OutlinedButton.icon(
                  onPressed: _testTrigger,
                  icon: const Icon(Icons.mic_rounded),
                  label: const Text(/* TODO(i18n) */ 'Test trigger'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Loaded Keywords',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (keywords.isEmpty)
              const Text(
                /* TODO(i18n) */ 'No keywords available (service not initialised).',
              )
            else
              ...keywords.asMap().entries.map(
                (e) => ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.mic_none_rounded),
                  ),
                  title: Text(e.value.split('/').last),
                  trailing: ElevatedButton(
                    onPressed: () {
                      svc.testTriggerByIndex(e.key);
                      _snack('Triggered: ${e.key}');
                    },
                    child: const Text(/* TODO(i18n) */ 'Test'),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Text(
              'Notes',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Toggle "Debug logs" and speak the active companion\'s name to watch [WakeWord] '
              'Prob= logs in `flutter logs | grep WakeWord`.\n\n'
              'Use "Test trigger" to fire the wake callback directly — this '
              'proves the wake -> STT -> assistant tunnel without the ONNX '
              'model, isolating detection from response.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            if (kDebugMode)
              const Text(
                'Debug mode: ON',
                style: TextStyle(color: Colors.amberAccent),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String label, bool on, Color color) => Chip(
    avatar: CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.2),
      child: Icon(
        Icons.circle_rounded,
        size: 12,
        color: on ? color : Colors.grey,
      ),
    ),
    label: Text(
      label,
      style: TextStyle(color: on ? color : Colors.white70, fontSize: 12),
    ),
    backgroundColor: Colors.white.withValues(alpha: on ? 0.1 : 0.05),
    side: BorderSide(
      color: (on ? color : Colors.white30).withValues(alpha: 0.3),
    ),
  );
}
