import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/utilities_core/crash_reporting_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class CrashReportingPage extends StatefulWidget {
  const CrashReportingPage({super.key});

  @override
  State<CrashReportingPage> createState() => _CrashReportingPageState();
}

class _CrashReportingPageState extends State<CrashReportingPage> {
  final CrashReportingService _service = CrashReportingService();
  List<CrashReport> _reports = [];
  List<ErrorLog> _logs = [];
  bool _loading = true;
  bool _isEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _service.initialize();
    if (!mounted) return;
    final reports = await _service.getCrashReports();
    final logs = await _service.getErrorLogsByCategory('error');
    if (!mounted) return;
    setState(() {
      _reports = reports;
      _logs = logs;
      _isEnabled = _service.isEnabled;
      _loading = false;
    });
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'critical':
        return LauncherColors.red;
      case 'error':
        return AppPalette.cFFF97316;
      case 'warning':
        return AppPalette.cFFEAB308;
      default:
        return LauncherColors.chipGray;
    }
  }

  Color _logLevelColor(String level) {
    switch (level) {
      case 'error':
        return LauncherColors.red;
      case 'warning':
        return LauncherColors.gold;
      default:
        return LauncherColors.chipGray;
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Crash Reports',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        actions: [
          Switch(
            value: _isEnabled,
            activeColor: LauncherColors.red,
            onChanged: (v) {
              if (v)
                _service.enableCrashReporting();
              else
                _service.disableCrashReporting();
              setState(() => _isEnabled = v);
            },
          ),
        ],
      ),
      body: _loading
          ? const ListSkeleton()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildStatsRow(),
                  const SizedBox(height: 20),
                  if (_reports.isEmpty && _logs.isEmpty)
                    _buildEmptyState()
                  else ...[
                    if (_reports.isNotEmpty) ...[
                      Text(
                        'Recent Crashes',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._reports.take(10).map((r) => _buildCrashCard(r)),
                      const SizedBox(height: 20),
                    ],
                    if (_logs.isNotEmpty) ...[
                      Text(
                        'Error Log',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._logs.take(20).map((l) => _buildLogTile(l)),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildStatsRow() {
    final unique = _reports.map((r) => r.exception).toSet().length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            LauncherColors.red.withValues(alpha: 0.1),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LauncherColors.red.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _stat(Icons.bug_report_rounded, '${_reports.length}', 'Total'),
          _stat(Icons.category_rounded, '$unique', 'Unique'),
          _stat(Icons.warning_rounded, '${_logs.length}', 'Errors'),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: LauncherColors.red.withValues(alpha: 0.7), size: 20),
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

  Widget _buildEmptyState() {
    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 56,
              color: Colors.green.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'No crashes recorded',
              style: GoogleFonts.outfit(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.54),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Your app is running smoothly',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.30),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCrashCard(CrashReport r) {
    final sev = r.severity;
    final color = _severityColor(sev);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  sev.toUpperCase(),
                  style: GoogleFonts.outfit(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.exception,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _formatDate(r.timestamp),
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  color: Colors.white.withValues(alpha: 0.38),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            r.stackTrace,
            style: GoogleFonts.outfit(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.24),
              height: 1.3,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildLogTile(ErrorLog l) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, size: 6, color: _logLevelColor(l.level)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l.message,
              style: GoogleFonts.outfit(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.54),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            _formatDate(l.timestamp),
            style: GoogleFonts.outfit(
              fontSize: 8,
              color: Colors.white.withValues(alpha: 0.24),
            ),
          ),
        ],
      ),
    );
  }
}
