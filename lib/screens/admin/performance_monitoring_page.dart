import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/analytics_monitoring/advanced_performance_monitoring.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class PerformanceMonitoringPage extends StatefulWidget {
  const PerformanceMonitoringPage({super.key});

  @override
  State<PerformanceMonitoringPage> createState() =>
      _PerformanceMonitoringPageState();
}

class _PerformanceMonitoringPageState extends State<PerformanceMonitoringPage> {
  final AdvancedPerformanceMonitoring _monitor =
      AdvancedPerformanceMonitoring();
  List<PerformanceMetric> _metrics = [];
  List<PerformanceAlert> _alerts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _monitor.initialize();
    if (!mounted) return;
    final alerts = await _monitor.getAlerts();
    if (!mounted) return;
    setState(() {
      _metrics = _monitor.metrics;
      _alerts = alerts;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Performance Monitor',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const ListSkeleton()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryRow(),
                  const SizedBox(height: 20),
                  if (_alerts.isNotEmpty) ...[
                    Text(
                      'Active Alerts',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._alerts.take(5).map((a) => _buildAlertCard(a)),
                    const SizedBox(height: 20),
                  ],
                  Text(
                    'Metrics',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_metrics.isEmpty)
                    _buildEmptyMetrics()
                  else
                    ..._metrics.take(20).map((m) => _buildMetricTile(m)),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryRow() {
    final avg = _metrics.isEmpty
        ? 0.0
        : _metrics.map((m) => m.value).reduce((a, b) => a + b) /
              _metrics.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            LauncherColors.secondary.withValues(alpha: 0.1),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: LauncherColors.secondary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _stat(Icons.speed_rounded, '${_metrics.length}', 'Data Points'),
          _stat(Icons.trending_up_rounded, avg.toStringAsFixed(1), 'Avg Value'),
          _stat(Icons.warning_rounded, '${_alerts.length}', 'Alerts'),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          color: LauncherColors.secondary.withValues(alpha: 0.7),
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.orbitron(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.38),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyMetrics() {
    return SizedBox(
      height: 120,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.show_chart_rounded,
              size: 32,
              color: Colors.white.withValues(alpha: 0.24),
            ),
            const SizedBox(height: 8),
            Text(
              'No metrics recorded yet',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertCard(PerformanceAlert a) {
    final isWarning = a.severity == 'warning';
    final color = isWarning ? AppPalette.cFFEAB308 : LauncherColors.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            isWarning ? Icons.warning_amber_rounded : Icons.error_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              a.message,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(PerformanceMetric m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              m.metricName,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          Text(
            '${m.value}${m.unit}',
            style: GoogleFonts.orbitron(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: LauncherColors.secondary.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
