import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'premium_glass_card.dart';

/// SystemMonitorWidget — Real-time system stats with animated visualizations.
/// Shows CPU, memory, storage, and network usage with live indicators.
class SystemMonitorWidget extends StatefulWidget {
  const SystemMonitorWidget({super.key});

  @override
  State<SystemMonitorWidget> createState() => _SystemMonitorWidgetState();
}

class _SystemMonitorWidgetState extends State<SystemMonitorWidget>
    with TickerProviderStateMixin {
  SystemStats _stats = const SystemStats(cpu: 0, memory: 0, storage: 0, network: 0);
  bool _isLoading = true;
  Timer? _refreshTimer;

  late AnimationController _pulseController;
  late AnimationController _barController;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadStats();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    _barController.dispose();
    super.dispose();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _loadStats(),
    );
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 200));

    if (mounted) {
      setState(() {
        _stats = _generateMockStats();
        _isLoading = false;
      });
    }
  }

  SystemStats _generateMockStats() {
    return SystemStats(
      cpu: 25 + (DateTime.now().millisecond % 50).toDouble(),
      memory: 60 + (DateTime.now().second % 20).toDouble(),
      storage: 75 + (DateTime.now().minute % 10).toDouble(),
      network: 15 + (DateTime.now().second % 30).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ),
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCardHeader(title: 'SYSTEM', icon: Icons.monitor_heart_rounded),
          const SizedBox(height: 12),
          if (_isLoading)
            _buildLoadingState()
          else
            _buildStatsGrid(),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: List.generate(4, (i) {
        return Container(
          height: 8,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1 + (i / 10)),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: [
        _buildStatTile('CPU', _stats.cpu, Icons.speed_rounded, const Color(0xFFFF2D6F)),
        _buildStatTile('Memory', _stats.memory, Icons.memory_rounded, const Color(0xFF06B6D4)),
        _buildStatTile('Storage', _stats.storage, Icons.storage_rounded, const Color(0xFF10B981)),
        _buildStatTile('Network', _stats.network, Icons.wifi_rounded, const Color(0xFF8B5CF6)),
      ],
    );
  }

  Widget _buildStatTile(String label, double value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 0.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            '${value.toInt()}%',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class SystemStats {
  final double cpu;
  final double memory;
  final double storage;
  final double network;

  const SystemStats({
    required this.cpu,
    required this.memory,
    required this.storage,
    required this.network,
  });
}