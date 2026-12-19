import 'dart:async';

import 'package:flutter/material.dart';
import 'package:anime_waifu/services/integrations/black_box_service.dart';

class BlackBoxPage extends StatefulWidget {
  const BlackBoxPage({super.key});

  @override
  State<BlackBoxPage> createState() => _BlackBoxPageState();
}

class _BlackBoxPageState extends State<BlackBoxPage> {
  bool _running = false;
  BlackBoxSnapshot? _live;
  List<BlackBoxSnapshot> _recent = [];
  bool _busy = false;
  StreamSubscription<BlackBoxSnapshot>? _liveSubscription;

  // Insights (learned baseline / anomalies / predictions)
  List<BlackBoxInsight> _insights = [];

  // Investigation
  int _minutesAgo = 0;
  bool _analyzing = false;
  BlackBoxAnalysis? _analysis;

  @override
  void initState() {
    super.initState();
    BlackBoxService.instance.ensureLive();
    _liveSubscription = BlackBoxService.instance.live.listen((s) {
      if (mounted) setState(() => _live = s);
    });
    _load();
  }

  @override
  void dispose() {
    unawaited(_liveSubscription?.cancel());
    _liveSubscription = null;
    super.dispose();
  }

  Future<void> _load() async {
    final running = await BlackBoxService.instance.isRunning();
    final last = await BlackBoxService.instance.last();
    final now = DateTime.now().millisecondsSinceEpoch;
    final recent = await BlackBoxService.instance.query(
      fromMs: now - 2 * 3600000,
      toMs: now,
      maxPoints: 240,
    );
    final insights = await BlackBoxService.instance.insights();
    if (mounted) {
      setState(() {
        _running = running;
        _live = last ?? _live;
        _recent = recent;
        _insights = insights;
      });
    }
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      if (on) {
        await BlackBoxService.instance.start();
      } else {
        await BlackBoxService.instance.stop();
      }
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshRecent() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final recent = await BlackBoxService.instance.query(
      fromMs: now - 2 * 3600000,
      toMs: now,
      maxPoints: 240,
    );
    if (mounted) setState(() => _recent = recent);
  }

  Future<void> _clear() async {
    await BlackBoxService.instance.clear();
    if (mounted) setState(() => _recent = []);
  }

  Future<void> _investigate(int targetMs) async {
    setState(() {
      _analyzing = true;
      _analysis = null;
    });
    final a = await BlackBoxService.instance.analyze(targetMs);
    if (mounted)
      setState(() {
        _analyzing = false;
        _analysis = a;
      });
  }

  Future<void> _investigateLastAnomaly() async {
    int? target;
    for (final s in _recent) {
      if (s.memPct > 85 || s.cpu > 80 || s.low) target = s.t;
    }
    await _investigate(
      target ??
          await BlackBoxService.instance.suggestIncidentTarget(windowHrs: 6),
    );
  }

  String _hhmm(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFE91E63);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phone Black Box'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await _refreshRecent();
              await _load();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _buildControl(accent),
          const SizedBox(height: 14),
          if (_live != null) _buildLive(accent),
          const SizedBox(height: 14),
          _buildRecent(accent),
          const SizedBox(height: 14),
          _buildInsights(accent),
          const SizedBox(height: 14),
          _buildInvestigate(accent),
          if (_analyzing)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_analysis != null)
            _buildAnalysis(_analysis!),
        ],
      ),
    );
  }

  Widget _buildControl(Color accent) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.fiber_manual_record),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Telemetry Recording',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                Switch(value: _running, onChanged: _busy ? null : _toggle),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _running
                  ? 'Recording locally every 15s. Data never leaves the device.'
                  : 'Not recording. Toggle on to start the Black Box.',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Samples cached: ${_recent.isEmpty ? '—' : _recent.length}'
                    '${_live != null ? ' · last ${_hhmm(_live!.t)}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _clear,
                  child: const Text('Clear log'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLive(Color accent) {
    final s = _live!;
    final items = [
      _Metric('Battery', '${s.bat}%', Icons.battery_full),
      _Metric('Temp', '${s.btemp.toStringAsFixed(1)}°C', Icons.thermostat),
      _Metric('CPU', '${s.cpu.toStringAsFixed(0)}%', Icons.memory),
      _Metric('RAM', '${s.memPct.toStringAsFixed(0)}%', Icons.storage),
      _Metric(
        'Storage free',
        '${(s.stFree / 1024).toStringAsFixed(1)} GB',
        Icons.sd_storage,
      ),
      _Metric('Net', s.net, Icons.wifi),
      _Metric('Screen', s.scr == 1 ? 'on' : 'off', Icons.light_mode),
      _Metric('Charging', s.charging ? 'yes' : 'no', Icons.power),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Live snapshot',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 380
                    ? 2
                    : constraints.maxWidth < 560
                    ? 3
                    : 4;
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: columns == 2 ? 1.8 : 1.5,
                  children: items
                      .map(
                        (m) => Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(m.icon, size: 18, color: accent),
                            const SizedBox(height: 4),
                            Text(
                              m.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              m.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              'Foreground: ${s.fg.isEmpty ? '—' : s.fg}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecent(Color accent) {
    if (_recent.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No recent samples yet. Start recording and wait a bit.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
    final ram = _recent.map((s) => s.memPct).toList();
    final cpu = _recent.map((s) => s.cpu).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Recent timeline (last 2h)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RAM %',
                        style: TextStyle(fontSize: 10, color: Colors.orange),
                      ),
                      MiniSparkline(ram, color: Colors.orange),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CPU %',
                        style: TextStyle(fontSize: 10, color: Colors.purple),
                      ),
                      MiniSparkline(cpu, color: Colors.purple),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._recent.reversed.take(40).map((s) {
              final warn = s.low || s.memPct > 85 || s.cpu > 80;
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: warn
                      ? Colors.red.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          _hhmm(s.t),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'RAM ${s.memPct.toStringAsFixed(0)}% · CPU ${s.cpu.toStringAsFixed(0)}%'
                            ' · ${s.bat}%',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (s.low)
                          const Text(
                            ' LOW',
                            style: TextStyle(fontSize: 10, color: Colors.red),
                          ),
                      ],
                    ),
                    if (s.ev.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        s.ev,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.cyan,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildInsights(Color accent) {
    Color colorOf(String k) => switch (k) {
      'anomaly' => Colors.orange,
      'prediction' => Colors.blue,
      _ => Colors.green,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.insights),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Behavior Insights',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final ins = await BlackBoxService.instance.insights();
                    if (mounted) setState(() => _insights = ins);
                  },
                  child: const Text('Refresh'),
                ),
                TextButton(
                  onPressed: _investigateLastAnomaly,
                  child: const Text('Investigate anomaly'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_insights.isEmpty)
              const Text(
                'Learning your phone…',
                style: TextStyle(color: Colors.grey),
              )
            else
              ..._insights.map((ins) {
                final c = colorOf(ins.kind);
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        ins.kind == 'anomaly'
                            ? Icons.warning_amber
                            : ins.kind == 'prediction'
                            ? Icons.trending_up
                            : Icons.check_circle,
                        color: c,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ins.text,
                          style: const TextStyle(fontSize: 13, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildInvestigate(Color accent) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Investigate backward',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ask "why was my phone slow / hot / draining battery?" and the '
              'Black Box reconstructs the timeline.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final t = await BlackBoxService.instance
                          .suggestIncidentTarget(windowHrs: 6);
                      await _investigate(t);
                    },
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Last slowness'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        _investigate(DateTime.now().millisecondsSinceEpoch),
                    child: const Text('Now'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Look back'),
                Expanded(
                  child: Slider(
                    value: _minutesAgo.toDouble(),
                    min: 0,
                    max: 240,
                    divisions: 48,
                    label: _minutesAgo == 0 ? 'now' : '$_minutesAgo min ago',
                    onChanged: (v) => setState(() => _minutesAgo = v.round()),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(_minutesAgo == 0 ? 'now' : '$_minutesAgo min'),
                ),
              ],
            ),
            if (_minutesAgo > 0)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _investigate(
                    DateTime.now().millisecondsSinceEpoch - _minutesAgo * 60000,
                  ),
                  child: const Text('Investigate this time'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysis(BlackBoxAnalysis a) {
    if (a.empty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            a.probableCause,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
    final chipColor = switch (a.symptom) {
      'memory' => Colors.orange,
      'cpu' => Colors.purple,
      'network' => Colors.blue,
      'battery' => Colors.green,
      _ => Colors.grey,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(a.symptom.toUpperCase()),
                  backgroundColor: chipColor.withValues(alpha: 0.2),
                  labelStyle: TextStyle(color: chipColor),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Root cause',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              a.probableCause,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 12),
            const Text(
              'Backward timeline',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            ...a.timeline.map(
              (p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text(
                        _hhmm(p.t),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (p.detail.isNotEmpty)
                            Text(
                              p.detail,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric {
  final String label;
  final String value;
  final IconData icon;
  const _Metric(this.label, this.value, this.icon);
}

class MiniSparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  const MiniSparkline(
    this.values, {
    super.key,
    required this.color,
    this.height = 36,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _SparkPainter(values, color),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color c;
  _SparkPainter(this.v, this.c)
    : assert(v.every((e) => e.isFinite), 'sparkline values must be finite');

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final max = v.reduce((a, b) => a > b ? a : b);
    final min = v.reduce((a, b) => a < b ? a : b);
    final span = (max - min) == 0 ? 1.0 : (max - min);
    final dx = size.width / (v.length - 1);
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = i * dx;
      final y = size.height - ((v[i] - min) / span) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.v != v;
}
