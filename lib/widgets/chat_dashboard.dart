import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:anime_waifu/models/chat_message.dart';

class DashboardService {
  static List<FlSpot> generateMessageTrend(List<ChatMessage> messages) {
    final spots = <FlSpot>[];
    final now = DateTime.now();
    
    for (var i = 0; i < 24; i++) {
      final hourStart = now.subtract(Duration(hours: 23 - i));
      final hourEnd = hourStart.add(const Duration(hours: 1));
      
      final count = messages.where((m) => 
        m.timestamp.isAfter(hourStart) && m.timestamp.isBefore(hourEnd)).length;
      
      spots.add(FlSpot(i.toDouble(), count.toDouble()));
    }
    
    return spots;
  }

  static Map<String, int> generateSenderDistribution(List<ChatMessage> messages) {
    final distribution = <String, int>{};
    for (final msg in messages) {
      final role = msg.role;
      distribution[role] = (distribution[role] ?? 0) + 1;
    }
    return distribution;
  }
}

class ChatDashboard extends StatelessWidget {
  final List<ChatMessage> messages;

  const ChatDashboard({super.key, required this.messages});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat Dashboard')),
      body: Column(
        children: [
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: true),
                minX: 0,
                maxX: 23,
                minY: 0,
                maxY: messages.length.toDouble().clamp(1, 100),
                lineBarsData: [
                  LineChartBarData(
                    spots: DashboardService.generateMessageTrend(messages),
                    isCurved: true,
                    barWidth: 3,
                    color: Theme.of(context).primaryColor,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: _buildSections(),
                borderData: FlBorderData(show: false),
                centerSpaceRadius: 40,
                sectionsSpace: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildSections() {
    final distribution = DashboardService.generateSenderDistribution(messages);
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple];
    var index = 0;
    
    return distribution.entries.map((e) => PieChartSectionData(
      value: e.value.toDouble(),
      color: colors[index % colors.length],
      title: e.key,
      radius: 50,
    )).toList();
  }
}