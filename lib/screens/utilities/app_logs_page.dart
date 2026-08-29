import 'dart:async';
import 'package:flutter/material.dart';
import 'package:anime_waifu/services/app_log.dart';

class AppLogsPage extends StatefulWidget {
  const AppLogsPage({super.key});

  @override
  State<AppLogsPage> createState() => _AppLogsPageState();
}

class _AppLogsPageState extends State<AppLogsPage> {
  final List<LogEntry> _entries = [];
  final ScrollController _scroll = ScrollController();
  final Set<LogLevel> _visible = {LogLevel.debug, LogLevel.info, LogLevel.warn, LogLevel.error};
  bool _autoScroll = true;
  late final StreamSubscription<LogEntry> _sub;
  late final StreamSubscription<void> _rotSub;

  @override
  void initState() {
    super.initState();
    _rebuild();
    _sub = AppLog.instance.stream.listen((e) {
      if (_visible.contains(e.level)) {
        _entries.add(e);
        _scrollToEnd();
        if (mounted) setState(() {});
      }
    });
    _rotSub = AppLog.instance.rotationStream.listen((_) {
      // A rotation cleared the live buffer; re-sync from the source.
      _rebuild();
    });
  }

  void _rebuild() {
    _entries
      ..clear()
      ..addAll(AppLog.instance.live.where((e) => _visible.contains(e.level)));
    _scrollToEnd();
    if (mounted) setState(() {});
  }

  void _scrollToEnd() {
    if (!_autoScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Color _color(LogLevel l) => switch (l) {
        LogLevel.debug => Colors.grey,
        LogLevel.info => Colors.lightBlueAccent,
        LogLevel.warn => Colors.orangeAccent,
        LogLevel.error => Colors.redAccent,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Logs'),
        actions: [
          IconButton(
            icon: Icon(_autoScroll ? Icons.vertical_align_bottom : Icons.vertical_align_center),
            tooltip: 'Auto-scroll',
            onPressed: () => setState(() => _autoScroll = !_autoScroll),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear live',
            onPressed: () {
              AppLog.instance.clearLive();
              _rebuild();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: LogLevel.values.map((l) {
                final on = _visible.contains(l);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(l.name),
                    selected: on,
                    onSelected: (v) {
                      setState(() => v ? _visible.add(l) : _visible.remove(l));
                      _rebuild();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _entries.isEmpty
                ? const Center(child: Text('No logs yet', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(8),
                    itemCount: _entries.length,
                    itemBuilder: (_, i) {
                      final e = _entries[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 12, height: 1.3),
                            children: [
                              TextSpan(
                                text: '${e.time.hour.toString().padLeft(2, '0')}:'
                                    '${e.time.minute.toString().padLeft(2, '0')}:'
                                    '${e.time.second.toString().padLeft(2, '0')} ',
                                style: const TextStyle(color: Colors.grey),
                              ),
                              TextSpan(
                                text: '[${e.levelLabel}] ',
                                style: TextStyle(color: _color(e.level), fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: '${e.tag} ',
                                style: const TextStyle(color: Colors.cyanAccent),
                              ),
                              TextSpan(text: e.message, style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (AppLog.instance.previous.isNotEmpty)
            ExpansionTile(
              title: const Text('Previous hour (archived)',
                  style: TextStyle(fontSize: 13, color: Colors.grey)),
              children: AppLog.instance.previous.map((e) {
                return ListTile(
                  dense: true,
                  title: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12),
                      children: [
                        TextSpan(text: '[${e.levelLabel}] ', style: TextStyle(color: _color(e.level))),
                        TextSpan(text: '${e.tag} ', style: const TextStyle(color: Colors.cyanAccent)),
                        TextSpan(text: e.message, style: const TextStyle(color: Colors.white60)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sub.cancel();
    _rotSub.cancel();
    _scroll.dispose();
    super.dispose();
  }
}
