/// AL43 — Hidden developer menu opened by 10 taps on the version number.
///
/// [DevMenuTrigger] wraps the version label (e.g. in Settings → About):
/// after 10 taps within 3 seconds it opens [DevMenuSheet] with build info
/// and the QA tools (AL44). Invisible in normal use; no secret routes.
library;

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/services/qa_tools_service.dart';

/// Opens the hidden dev menu after 10 taps on [child] (AL43).
class DevMenuTrigger extends StatefulWidget {
  /// The version label (or any widget) that receives the taps.
  final Widget child;

  /// Taps required to open the menu. Defaults to 10.
  final int tapsRequired;

  /// Window in which the taps must land. Defaults to 3 seconds.
  final Duration window;

  const DevMenuTrigger({
    super.key,
    required this.child,
    this.tapsRequired = 10,
    this.window = const Duration(seconds: 3),
  });

  @override
  State<DevMenuTrigger> createState() => _DevMenuTriggerState();
}

class _DevMenuTriggerState extends State<DevMenuTrigger> {
  final List<DateTime> _taps = <DateTime>[];

  void _handleTap() {
    final now = DateTime.now();
    _taps.add(now);
    _taps.removeWhere((t) => now.difference(t) > widget.window);
    if (_taps.length >= widget.tapsRequired) {
      _taps.clear();
      _openDevMenu();
    }
  }

  void _openDevMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const DevMenuSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _handleTap, child: widget.child);
  }
}

/// Developer + QA bottom sheet (AL43 menu surface, AL44 actions).
class DevMenuSheet extends StatefulWidget {
  const DevMenuSheet({super.key});

  @override
  State<DevMenuSheet> createState() => _DevMenuSheetState();
}

class _DevMenuSheetState extends State<DevMenuSheet> {
  String _status = 'Ready';

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _status = 'Working…');
    try {
      final result = await action();
      if (mounted) setState(() => _status = result);
    } catch (e, st) {
      if (mounted) setState(() => _status = 'Failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Developer menu',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(_status, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () =>
                  _run(() => QaToolsService.clearImageCaches(context)),
              icon: const Icon(Icons.cached),
              label: const Text('Clear image caches'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _run(QaToolsService.resetPrefs),
              icon: const Icon(Icons.settings_backup_restore),
              label: const Text('Reset prefs (keeps login)'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _run(() => QaToolsService.dumpLocalDbs()),
              icon: const Icon(Icons.storage),
              label: const Text('Dump local DBs'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Wipe ephemeral DB rows?'),
                    content: const Text(
                      'Clears feature usage counters. Cannot be undone.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Wipe'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await _run(() => QaToolsService.dumpLocalDbs(wipe: true));
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Wipe ephemeral DB rows'),
            ),
          ],
        ),
      ),
    );
  }
}
