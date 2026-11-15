import 'package:flutter/material.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

class AutoAnswerSelfTestPage extends StatefulWidget {
  const AutoAnswerSelfTestPage({super.key});

  @override
  State<AutoAnswerSelfTestPage> createState() => _AutoAnswerSelfTestPageState();
}

class _AutoAnswerSelfTestPageState extends State<AutoAnswerSelfTestPage> {
  static final _presets = <_Preset>[
    _Preset('Google Pixel / Android dialer', [
      _node(
        text: 'Answer',
        resId: 'com.google.android.dialer:id/answer_button',
      ),
      _node(
        text: 'Decline',
        resId: 'com.google.android.dialer:id/decline_button',
      ),
    ]),
    _Preset('Samsung One UI', [
      _node(text: 'Answer', resId: 'com.samsung.android.dialer:id/accept_call'),
      _node(
        text: 'Decline',
        resId: 'com.samsung.android.dialer:id/reject_call',
      ),
    ]),
    _Preset('Xiaomi / MIUI', [_node(text: 'Answer'), _node(text: 'Reject')]),
    _Preset('Icon-only (no text, resource-id only)', [
      _node(resId: 'com.android.dialer:id/answer_button'),
      _node(resId: 'com.android.dialer:id/decline_button'),
    ]),
    _Preset('OnePlus / OxygenOS', [
      _node(text: 'Accept', resId: 'com.oneplus.dialer:id/answer'),
      _node(text: 'Decline', resId: 'com.oneplus.dialer:id/decline'),
    ]),
    _Preset('Non-call screen (should NOT answer)', [
      _node(text: 'OK'),
      _node(text: 'Cancel'),
    ]),
  ];

  final List<Map<String, dynamic>> _custom = [];
  final _textCtrl = TextEditingController();
  final _resIdCtrl = TextEditingController();
  Map<String, dynamic>? _customResult;
  final List<Map<String, dynamic>?> _results = List.filled(
    _presets.length,
    null,
  );

  static Map<String, dynamic> _node({
    String text = '',
    String contentDescription = '',
    String resId = '',
  }) => {
    'text': text,
    'contentDescription': contentDescription,
    'viewIdResourceName': resId,
    'clickable': true,
  };

  Future<void> _runPreset(int i) async {
    final r = await AndroidBridge.instance.simulateAutoAnswerMatch(
      _presets[i].nodes,
    );
    if (mounted) setState(() => _results[i] = r);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _resIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _runCustom() async {
    if (_custom.isEmpty) return;
    final r = await AndroidBridge.instance.simulateAutoAnswerMatch(_custom);
    if (mounted) setState(() => _customResult = r);
  }

  void _addCustomNode() {
    final t = _textCtrl.text.trim();
    final r = _resIdCtrl.text.trim();
    if (t.isEmpty && r.isEmpty) return;
    setState(() {
      _custom.add(_node(text: t, resId: r));
      _textCtrl.clear();
      _resIdCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auto-Answer Self-Test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Validates the real answer-button matching logic against simulated '
            'OEM call screens. No second phone needed. If your device\'s dialer '
            'isn\'t detected, tell me its button label / resource id.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ..._presets.asMap().entries.map(
            (e) => _PresetCard(
              preset: e.value,
              result: _results[e.key],
              onTest: () => _runPreset(e.key),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Custom layout',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Button text (e.g. Answer)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _resIdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Resource id (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton(
                onPressed: _addCustomNode,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._custom.map(
            (n) => ListTile(
              dense: true,
              title: Text('"${n['text']}" / ${n['viewIdResourceName']}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete, size: 18),
                onPressed: () => setState(() => _custom.remove(n)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _custom.isEmpty ? null : _runCustom,
            child: const Text('Run custom test'),
          ),
          if (_customResult != null) ...[
            const SizedBox(height: 8),
            _ResultChip(result: _customResult!),
          ],
        ],
      ),
    );
  }
}

class _Preset {
  final String name;
  final List<Map<String, dynamic>> nodes;
  _Preset(this.name, this.nodes);
}

class _PresetCard extends StatelessWidget {
  final _Preset preset;
  final Map<String, dynamic>? result;
  final VoidCallback onTest;
  const _PresetCard({
    required this.preset,
    required this.result,
    required this.onTest,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    preset.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(onPressed: onTest, child: const Text('Test')),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: preset.nodes
                  .map(
                    (n) => Chip(
                      label: Text('"${n['text']}"'.replaceAll('""', '∅')),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
            if (result != null) ...[
              const SizedBox(height: 8),
              _ResultChip(result: result!),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultChip extends StatelessWidget {
  final Map<String, dynamic> result;
  const _ResultChip({required this.result});

  @override
  Widget build(BuildContext context) {
    final would = result['wouldAnswer'] == true;
    final screen = result['isIncomingCallScreen'] == true;
    final idx = result['answerIndex'] ?? -1;
    final color = would ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        would
            ? '✅ Would answer — matched button #$idx'
            : screen
            ? '⚠️ Detected call screen but no answer button matched'
            : '⛔ Not detected as an incoming-call screen',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
