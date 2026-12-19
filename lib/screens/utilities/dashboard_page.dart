import 'dart:async';

import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/screens/utilities/auto_answer_self_test_page.dart';
import 'package:anime_waifu/screens/utilities/black_box_page.dart';
import 'package:anime_waifu/services/integrations/ai_receptionist_service.dart';
import 'package:anime_waifu/services/integrations/auto_answer_service.dart';
import 'package:anime_waifu/services/integrations/black_box_service.dart';
import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _cm = CallMonitorService.instance;
  final _aa = AutoAnswerService.instance;
  final _ai = AiReceptionistService.instance;

  bool _cmEnabled = false;
  Map<String, bool> _cmPerms = {};
  bool _aaEnabled = false;
  bool _aaAccessibility = false;
  int _aaDelay = 1500;
  bool _aaContactsOnly = false;
  bool _aiEnabled = false;
  String _aiStatus = 'idle';
  int _aiCalls = 0;
  int _aiHandled = 0;
  int _aiTransferred = 0;
  int _aiMessages = 0;
  int _cmReplies = 0;
  int _aaAnswered = 0;
  bool _bbRunning = false;
  bool _busy = false;
  StreamSubscription<String>? _aiStatusSubscription;

  @override
  void initState() {
    super.initState();
    _aiStatusSubscription = _ai.statusStream.listen((status) {
      if (mounted) setState(() => _aiStatus = status);
    });
    _init();
  }

  Future<void> _init() async {
    await _aa.initialize();
    await _cm.initialize();
    await _ai.initialize();
    await _refresh();
  }

  @override
  void dispose() {
    unawaited(_aiStatusSubscription?.cancel());
    _aiStatusSubscription = null;
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final cmEnabled = _cm.enabled;
    final cmPerms = await _cm.permissionStatus();
    final aaEnabled = _aa.enabled;
    final aaAcc = await _aa.isAccessibilityEnabled();
    final bbRunning = await BlackBoxService.instance.isRunning();
    final aaAnswered = await AndroidBridge.instance
        .getAutoAnswerAnsweredCount();
    if (mounted) {
      setState(() {
        _cmEnabled = cmEnabled;
        _cmPerms = cmPerms;
        _aaEnabled = aaEnabled;
        _aaAccessibility = aaAcc;
        _aaDelay = _aa.delayMs;
        _aaContactsOnly = _aa.contactsOnly;
        _aiEnabled = _ai.enabled;
        _aiStatus = _ai.status;
        _aiCalls = _ai.callsToday;
        _aiHandled = _ai.handled;
        _aiTransferred = _ai.transferred;
        _aiMessages = _ai.messagesCount;
        _cmReplies = _cm.repliesCount;
        _aaAnswered = aaAnswered;
        _bbRunning = bbRunning;
      });
    }
  }

  Future<void> _toggleCallMonitor(bool v) async {
    setState(() => _busy = true);
    try {
      await _cm.setEnabled(v);
      if (v) {
        await AndroidBridge.instance.restartCallMonitor();
        await _cm.requestPermissions();
        final p = await _cm.permissionStatus();
        final needLog = p['android.permission.READ_CALL_LOG'] != true;
        final nl = await AndroidBridge.instance.isNotificationListenerEnabled();
        if (needLog && !nl && mounted) {
          final action = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Call Monitor access'),
              content: const Text(
                'For full detection please enable "Phone & call logs" and "SMS" '
                'in App Settings, or enable Notification Access as a backup.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'later'),
                  child: const Text('Later'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'notif'),
                  child: const Text('Notification Access'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'app'),
                  child: const Text('App Settings'),
                ),
              ],
            ),
          );
          if (action == 'app') await AndroidBridge.instance.openAppSettings();
          if (action == 'notif')
            await AndroidBridge.instance.openNotificationListenerSettings();
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _toggleAutoAnswer(bool v) async {
    setState(() => _busy = true);
    try {
      await _aa.setEnabled(v);
      if (v) {
        final acc = await _aa.isAccessibilityEnabled();
        if (!acc && mounted) {
          final go = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Enable Auto-Answer'),
              content: const Text(
                'Auto-Answer uses an Accessibility Service to tap the dialer\'s '
                'Answer button (Android blocks the direct API for 3rd-party apps). '
                'Please enable the service in the next screen.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Later'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Open Accessibility'),
                ),
              ],
            ),
          );
          if (go == true) await _aa.requestPermissions();
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _toggleAi(bool v) async {
    setState(() => _busy = true);
    try {
      await _ai.setEnabled(v);
      if (v && !_aaEnabled) {
        // AI Receptionist needs Auto-Answer to pick up the call first.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Enable Auto-Answer too, or the call won\'t be picked up.',
              ),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : _refresh,
          ),
        ],
      ),
      body: _busy && !_cmEnabled && !_aaEnabled
          ? const ListSkeleton()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _StatusBanner(
                  cmEnabled: _cmEnabled,
                  aaEnabled: _aaEnabled,
                  aaAccessibility: _aaAccessibility,
                ),
                const SizedBox(height: 16),
                _CallMonitorCard(
                  enabled: _cmEnabled,
                  perms: _cmPerms,
                  busy: _busy,
                  replies: _cmReplies,
                  onToggle: _toggleCallMonitor,
                  onGrant: () async {
                    await _cm.requestPermissions();
                    if (mounted) await _refresh();
                  },
                  onViewReplies: _showReplies,
                ),
                const SizedBox(height: 16),
                _AutoAnswerCard(
                  enabled: _aaEnabled,
                  accessibility: _aaAccessibility,
                  delayMs: _aaDelay,
                  contactsOnly: _aaContactsOnly,
                  answered: _aaAnswered,
                  busy: _busy,
                  onToggle: _toggleAutoAnswer,
                  onContactsOnly: (v) async {
                    setState(() => _busy = true);
                    try {
                      await _aa.setContactsOnly(v);
                      if (mounted) setState(() => _aaContactsOnly = v);
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
                  onOpenSettings: () => _aa.requestPermissions(),
                  onSelfTest: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AutoAnswerSelfTestPage(),
                    ),
                  ),
                  onDelay: (ms) async {
                    await _aa.setDelayMs(ms);
                    if (mounted) setState(() => _aaDelay = ms);
                  },
                ),
                const SizedBox(height: 16),
                _AiReceptionistCard(
                  enabled: _aiEnabled,
                  status: _aiStatus,
                  calls: _aiCalls,
                  handled: _aiHandled,
                  transferred: _aiTransferred,
                  messages: _aiMessages,
                  busy: _busy,
                  onToggle: _toggleAi,
                  onViewMessages: _showMessages,
                ),
                const SizedBox(height: 16),
                _BlackBoxCard(
                  running: _bbRunning,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BlackBoxPage()),
                  ),
                ),
              ],
            ),
    );
  }

  void _showReplies() {
    final items = _cm.replies.reversed.take(30).map((r) {
      final t = DateTime.fromMillisecondsSinceEpoch(r['t'] as int);
      final name = r['name'] as String? ?? '';
      final msg = r['message'] as String? ?? '';
      return '${_hhmmLocal(t)} · $name\n$msg';
    }).toList();
    _showLogSheet(
      'Auto-reply log',
      items,
      onClear: () async {
        await _cm.clearReplies();
        if (mounted) await _refresh();
      },
    );
  }

  void _showMessages() {
    final items = _ai.messages.reversed.take(30).map((m) {
      final t = DateTime.fromMillisecondsSinceEpoch(m['t'] as int);
      final text = m['text'] as String? ?? '';
      return '${_hhmmLocal(t)}\n$text';
    }).toList();
    _showLogSheet('Messages taken by Receptionist', items);
  }

  void _showLogSheet(
    String title,
    List<String> items, {
    VoidCallback? onClear,
  }) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (onClear != null)
                  TextButton(
                      onPressed: () {
                      Navigator.pop(ctx);
                      onClear();
                    },
                    child: const Text('Clear'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        'Nothing yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (_, i) => Text(
                        items[i],
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _hhmmLocal(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _BlackBoxCard extends StatelessWidget {
  final bool running;
  final VoidCallback onOpen;
  const _BlackBoxCard({required this.running, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final dot = running ? Colors.green : Colors.grey;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              leading: const Icon(Icons.fiber_manual_record),
              title: const Text(
                'Phone Black Box',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, color: dot, size: 12),
                  const SizedBox(width: 6),
                  Text(
                    running ? 'Recording' : 'Off',
                    style: TextStyle(color: dot, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Continuously records local device telemetry and can explain '
              'why your phone slowed down, drained battery, or got hot.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onOpen,
                child: const Text('Open'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool cmEnabled;
  final bool aaEnabled;
  final bool aaAccessibility;
  const _StatusBanner({
    required this.cmEnabled,
    required this.aaEnabled,
    required this.aaAccessibility,
  });

  @override
  Widget build(BuildContext context) {
    final active = <String>[];
    if (cmEnabled) active.add('Call Monitor');
    if (aaEnabled && aaAccessibility) active.add('Auto-Answer');
    final text = active.isEmpty
        ? 'No call features active'
        : active.join('  •  ');
    final color = active.isEmpty ? Colors.grey : Colors.green;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 12),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallMonitorCard extends StatelessWidget {
  final bool enabled;
  final Map<String, bool> perms;
  final bool busy;
  final int replies;
  final ValueChanged<bool> onToggle;
  final VoidCallback onGrant;
  final VoidCallback onViewReplies;
  const _CallMonitorCard({
    required this.enabled,
    required this.perms,
    required this.busy,
    required this.replies,
    required this.onToggle,
    required this.onGrant,
    required this.onViewReplies,
  });

  static const _labels = {
    'android.permission.READ_PHONE_STATE': 'Phone',
    'android.permission.READ_CALL_LOG': 'Call Log',
    'android.permission.READ_PHONE_NUMBERS': 'Number',
    'android.permission.SEND_SMS': 'SMS',
    'android.permission.POST_NOTIFICATIONS': 'Notify',
  };

  @override
  Widget build(BuildContext context) {
    final chips = _labels.entries.map((e) {
      final ok = perms[e.key] == true;
      return Chip(
        label: Text(e.value),
        backgroundColor: ok
            ? Colors.green.withValues(alpha: 0.2)
            : Colors.red.withValues(alpha: 0.2),
        visualDensity: VisualDensity.compact,
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              leading: const Icon(Icons.call_missed_outgoing),
              title: const Text(
                'Call Monitor',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              trailing: Switch(
                value: enabled,
                onChanged: busy ? null : onToggle,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Auto-replies to missed calls via SMS.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: chips),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final stat = _Stat('Replies', replies);
                final view = TextButton(
                  onPressed: onViewReplies,
                  child: const Text('View'),
                );
                if (constraints.maxWidth < 220) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      stat,
                      Align(alignment: Alignment.centerRight, child: view),
                    ],
                  );
                }
                return Row(
                  children: [stat, const Spacer(), view],
                );
              },
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: busy ? null : onGrant,
                icon: const Icon(Icons.security),
                label: const Text('Grant / Check Permissions'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutoAnswerCard extends StatelessWidget {
  final bool enabled;
  final bool accessibility;
  final int delayMs;
  final bool contactsOnly;
  final int answered;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final ValueChanged<bool> onContactsOnly;
  final VoidCallback onOpenSettings;
  final VoidCallback onSelfTest;
  final ValueChanged<int> onDelay;
  const _AutoAnswerCard({
    required this.enabled,
    required this.accessibility,
    required this.delayMs,
    required this.contactsOnly,
    required this.answered,
    required this.busy,
    required this.onToggle,
    required this.onContactsOnly,
    required this.onOpenSettings,
    required this.onSelfTest,
    required this.onDelay,
  });

  @override
  Widget build(BuildContext context) {
    final accColor = accessibility ? Colors.green : Colors.orange;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              leading: const Icon(Icons.call_received),
              title: const Text(
                'Auto-Answer',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              trailing: Switch(
                value: enabled,
                onChanged: busy ? null : onToggle,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Automatically picks up incoming calls after a delay.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.verified_user, color: accColor, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    accessibility
                        ? 'Accessibility service: ON'
                        : 'Accessibility service: OFF',
                    style: TextStyle(color: accColor, fontSize: 13),
                  ),
                ),
              ],
            ),
            if (!accessibility)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : onOpenSettings,
                  child: const Text('Enable Accessibility'),
                ),
              ),
            const SizedBox(height: 6),
            _AdaptiveSwitchTile(
              title: 'Contacts only (skip unknown numbers)',
              value: contactsOnly,
              onChanged: busy ? null : onContactsOnly,
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                final slider = Slider(
                  value: delayMs.toDouble(),
                  min: 0,
                  max: 10000,
                  divisions: 20,
                  label: '$delayMs ms',
                  onChanged: (v) => onDelay(v.round()),
                );
                if (constraints.maxWidth < 240) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Text('Delay'),
                          const Spacer(),
                          Text(
                            '$delayMs ms',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      slider,
                    ],
                  );
                }
                return Row(
                  children: [
                    const Text('Delay'),
                    Expanded(child: slider),
                    Text('$delayMs ms', style: const TextStyle(fontSize: 12)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _Stat('Auto-answered', answered),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiReceptionistCard extends StatelessWidget {
  final bool enabled;
  final String status;
  final int calls;
  final int handled;
  final int transferred;
  final int messages;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onViewMessages;
  const _AiReceptionistCard({
    required this.enabled,
    required this.status,
    required this.calls,
    required this.handled,
    required this.transferred,
    required this.messages,
    required this.busy,
    required this.onToggle,
    required this.onViewMessages,
  });

  static const _statusLabel = {
    'idle': 'Idle',
    'active': 'On call (active)',
    'listening': 'Listening…',
    'thinking': 'Thinking…',
    'speaking': 'Speaking…',
  };

  @override
  Widget build(BuildContext context) {
    final dot = enabled ? Colors.green : Colors.grey;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              leading: const Icon(Icons.smart_toy_outlined),
              title: const Text(
                'AI Receptionist',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              trailing: Switch(
                value: enabled,
                onChanged: busy ? null : onToggle,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'After a call is auto-answered, your app greets the caller, '
              'understands them via on-device STT + AI, and replies with TTS.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.circle, color: dot, size: 12),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Status: ${_statusLabel[status] ?? status}',
                    style: TextStyle(color: dot, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 4,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Stat('Calls', calls),
                _Stat('AI handled', handled),
                _Stat('Transferred', transferred),
                _Stat('Msgs', messages),
                if (messages > 0)
                  TextButton(
                      onPressed: onViewMessages,
                    child: const Text('View'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 84),
    margin: const EdgeInsets.symmetric(horizontal: 4),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
      ],
    ),
  );
}

/// Card header that keeps the title readable on narrow widths by moving the
/// trailing control (switch / status) to its own line instead of squeezing
/// the title into a one-letter-per-line column.
class _CardHeader extends StatelessWidget {
  final Widget leading;
  final Widget title;
  final Widget? trailing;
  const _CardHeader({
    required this.leading,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final trailingWidget = trailing;
        final safeTitle = DefaultTextStyle.merge(
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          child: title,
        );
        if (trailingWidget != null && constraints.maxWidth < 320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  leading,
                  const SizedBox(width: 10),
                  Expanded(child: safeTitle),
                ],
              ),
              const SizedBox(height: 4),
              Align(alignment: Alignment.centerRight, child: trailingWidget),
            ],
          );
        }
        return Row(
          children: [
            leading,
            const SizedBox(width: 10),
            Expanded(child: safeTitle),
            ?trailingWidget,
          ],
        );
      },
    );
  }
}

/// Switch row that stacks the switch under its label when the row is too
/// narrow to show both side by side.
class _AdaptiveSwitchTile extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const _AdaptiveSwitchTile({
    required this.title,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final label = InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Text(title),
    );
    final toggle = Switch(value: value, onChanged: onChanged);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 260) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              label,
              Align(alignment: Alignment.centerRight, child: toggle),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: label),
            toggle,
          ],
        );
      },
    );
  }
}
