import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

class DashboardService {
  static List<FlSpot> generateMessageTrend(List<ChatMessage> messages) {
    // M1: Single-pass O(N) bucketing instead of O(N×24).
    final counts = List<int>.filled(24, 0);
    final now = DateTime.now();
    for (final m in messages) {
      final hoursAgo = now.difference(m.timestamp).inHours;
      // L11: Clamp to handle negative diffs from clock skew (future timestamps).
      if (hoursAgo >= 0 && hoursAgo < 24) {
        counts[23 - hoursAgo]++;
      }
    }
    return List.generate(24, (i) => FlSpot(i.toDouble(), counts[i].toDouble()));
  }

  static Map<String, int> generateSenderDistribution(
    List<ChatMessage> messages,
  ) {
    final distribution = <String, int>{};
    for (final msg in messages) {
      final role = msg.role;
      distribution[role] = (distribution[role] ?? 0) + 1;
    }
    return distribution;
  }

  /// Stable, readable colour per sender role.
  static Color colorForRole(String role, {Color? primary, Color? secondary}) {
    switch (role) {
      case 'user':
        return primary ?? WaifuProfiles.current.accentColor;
      case 'assistant':
        return secondary ?? const Color(0xFF00D1FF);
      case 'system':
        return secondary ?? WaifuProfiles.current.accentColor;
      default:
        return Colors.orange;
    }
  }
}

class ChatDashboard extends StatelessWidget {
  final List<ChatMessage> messages;

  const ChatDashboard({super.key, required this.messages});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // M2: Compute once and pass down instead of calling multiple times.
    final distribution = DashboardService.generateSenderDistribution(messages);
    // M3: Compute trend once; derive maxCount from its spots.
    final trend = DashboardService.generateMessageTrend(messages);
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leadingWidth: 56,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Chat Dashboard',
          // #214: derive from the theme instead of a bare TextStyle.
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Scrollbar(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // ── Message trend chart ───────────────────────────────
              _SectionCard(
                title: 'Messages · last 24h',
                child: SizedBox(
                  height: 220,
                  child: Semantics(
                    label: 'Line chart showing messages over the last 24 hours',
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: theme.dividerColor.withValues(alpha: 0.12),
                            strokeWidth: 1,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              interval: 1,
                              getTitlesWidget: (value, meta) => Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 24,
                              interval: 4,
                              getTitlesWidget: (value, meta) =>
                                  _BottomTitle(value: value),
                            ),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border.all(
                            color: theme.dividerColor.withValues(alpha: 0.18),
                            width: 1,
                          ),
                        ),
                        minX: 0,
                        maxX: 23,
                        minY: 0,
                        maxY: _maxCountFromSpots(
                          trend,
                        ).toDouble().clamp(1, double.infinity),
                        lineBarsData: [
                          LineChartBarData(
                            spots: trend,
                            isCurved: true,
                            curveSmoothness: 0.3,
                            barWidth: 3,
                            color: accent,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: accent.withValues(alpha: 0.15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // ── Sender distribution ────────────────────────────────
              _SectionCard(
                title: 'Messages by sender',
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 180,
                      width: 180,
                      child: Semantics(
                        label:
                            'Pie chart showing distribution of messages by sender',
                        child: PieChart(
                          PieChartData(
                            sections: _buildSections(context, distribution),
                            borderData: FlBorderData(show: false),
                            centerSpaceRadius: 44,
                            sectionsSpace: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: _buildLegend(distribution, theme.colorScheme),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // M3: Derive max count from pre-computed trend spots instead of re-iterating.
  static int _maxCountFromSpots(List<FlSpot> spots) {
    if (spots.isEmpty) return 1;
    return spots
        .fold<int>(0, (max, s) => s.y.toInt() > max ? s.y.toInt() : max)
        .clamp(1, 1 << 30);
  }

  // M2: Accept pre-computed distribution to avoid redundant computation.
  List<PieChartSectionData> _buildSections(
    BuildContext context,
    Map<String, int> distribution,
  ) {
    final total = distribution.values.fold(0, (a, b) => a + b);

    return distribution.entries.map((e) {
      final color = DashboardService.colorForRole(
        e.key,
        primary: Theme.of(context).colorScheme.primary,
        secondary: Theme.of(context).colorScheme.tertiary,
      );
      final percent = total > 0
          ? (e.value / total * 100).toStringAsFixed(0)
          : '0';
      return PieChartSectionData(
        value: e.value.toDouble(),
        color: color,
        title: '$percent%',
        radius: 56,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        titlePositionPercentageOffset: 0.6,
      );
    }).toList();
  }

  List<Widget> _buildLegend(Map<String, int> distribution, ColorScheme cs) {
    if (distribution.isEmpty) {
      return [
        Text(
          'No messages yet',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
        ),
      ];
    }
    final total = distribution.values.fold(0, (a, b) => a + b);
    final labelMap = {
      'user': 'You',
      'assistant': WaifuProfiles.current.name,
      'system': 'System',
    };
    return distribution.entries.map((e) {
      final color = DashboardService.colorForRole(
        e.key,
        primary: cs.primary,
        secondary: cs.tertiary,
      );
      final percent = total > 0 ? (e.value / total * 100).round() : 0;
      final label = labelMap[e.key] ?? e.key;
      return Semantics(
        label: '$label: $percent% of messages',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _BottomTitle extends StatelessWidget {
  final double value;

  const _BottomTitle({required this.value});

  @override
  Widget build(BuildContext context) {
    // Show every 4th hour label to avoid crowding.
    final int v = value.toInt();
    if (v % 4 != 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '${v}h',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          fontSize: 10,
        ),
      ),
    );
  }
}
