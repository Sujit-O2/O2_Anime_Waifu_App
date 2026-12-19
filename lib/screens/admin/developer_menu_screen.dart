// lib/screens/admin/developer_menu_screen.dart
// AL43 — Developer menu accessible via 10 taps on the version number.
//
// This screen provides developer-only diagnostic tools without being visible
// in the regular app navigation.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/app_log.dart';

const String _tag = 'DeveloperMenuScreen';

/// Trigger widget — wrap your version number display with this widget.
///
/// After [requiredTaps] (default 10) rapid taps it navigates to
/// [DeveloperMenuScreen].
///
/// Usage:
/// ```dart
/// DevMenuTrigger(child: Text('v$version'))
/// ```
class DevMenuTrigger extends StatefulWidget {
  const DevMenuTrigger({
    super.key,
    required this.child,
    this.requiredTaps = 10,
  });
  final Widget child;
  final int requiredTaps;

  @override
  State<DevMenuTrigger> createState() => _DevMenuTriggerState();
}

class _DevMenuTriggerState extends State<DevMenuTrigger> {
  int _taps = 0;
  DateTime? _lastTap;

  void _onTap() {
    final now = DateTime.now();
    final lastTap = _lastTap;
    if (lastTap != null &&
        now.difference(lastTap) > const Duration(seconds: 3)) {
      _taps = 0; // reset if gap > 3s
    }
    _lastTap = now;
    _taps++;

    final remaining = widget.requiredTaps - _taps;
    if (remaining > 0 && remaining <= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$remaining more taps to unlock dev menu'),
          duration: const Duration(milliseconds: 800),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    if (_taps >= widget.requiredTaps) {
      _taps = 0;
      HapticFeedback.heavyImpact();
      AppLogger.debug(_tag, 'Developer menu unlocked');
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DeveloperMenuScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _onTap, child: widget.child);
  }
}

/// Full developer diagnostics screen.
class DeveloperMenuScreen extends StatefulWidget {
  const DeveloperMenuScreen({super.key});

  @override
  State<DeveloperMenuScreen> createState() => _DeveloperMenuScreenState();
}

class _DeveloperMenuScreenState extends State<DeveloperMenuScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _info = info);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🛠 Developer Menu'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoCard(info: _info),
          const SizedBox(height: 16),
          _ActionTile(
            icon: Icons.bug_report,
            title: 'View App Logs',
            onTap: () => _showLogs(context),
          ),
          _ActionTile(
            icon: Icons.storage,
            title: 'Go to QA Tools',
            onTap: () {
              AppRouter.push(context, AppRouter.qaTools);
            },
          ),
          _ActionTile(
            icon: Icons.copy,
            title: 'Copy Build Info',
            onTap: () {
              final info = _info;
              if (info != null) {
                Clipboard.setData(
                  ClipboardData(
                    text:
                        '${info.appName} v${info.version}+${info.buildNumber}',
                  ),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              }
            },
          ),
          _ActionTile(
            icon: Icons.memory,
            title: 'Log Memory Pressure',
            color: Colors.orange,
            onTap: () {
              AppLogger.warn(_tag, 'Manual memory pressure log triggered');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Memory pressure logged')),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showLogs(BuildContext context) {
    final logs = AppLog.instance.recent(50);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recent Logs'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: ListView.builder(
            itemCount: logs.length,
            itemBuilder: (_, i) {
              final log = logs[i];
              return Text(
                log.toString(),
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: log.level == LogLevel.error ? Colors.red : null,
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({this.info});
  final PackageInfo? info;

  @override
  Widget build(BuildContext context) {
    final currentInfo = info;
    return Card(
      color: Colors.deepPurple.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentInfo != null
                  ? '${currentInfo.appName} v${currentInfo.version}+${currentInfo.buildNumber}'
                  : 'Loading…',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (currentInfo != null) ...[
              const SizedBox(height: 4),
              Text(
                'Package: ${currentInfo.packageName}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color ?? Colors.deepPurple),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
