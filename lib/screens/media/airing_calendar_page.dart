import 'package:flutter/material.dart';

class AiringCalendarPage extends StatelessWidget {
  const AiringCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = <Map<String, String>>[
      {'day': 'Mon', 'title': 'Moonlit Rendezvous'},
      {'day': 'Tue', 'title': 'Neon Alley'},
      {'day': 'Wed', 'title': 'Horizon Quest'},
      {'day': 'Thu', 'title': 'Crescent Signal'},
      {'day': 'Fri', 'title': 'Starfall Academy'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Airing Calendar')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(entry['day']!)),
              title: Text(entry['title']!),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}
