import 'package:flutter/material.dart';

class ArRoomPage extends StatelessWidget {
  const ArRoomPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = <Map<String, dynamic>>[
      {'icon': Icons.view_in_ar_rounded, 'label': 'Scene Scan'},
      {'icon': Icons.camera_alt_rounded, 'label': 'Camera'},
      {'icon': Icons.auto_awesome_rounded, 'label': 'Glow'},
      {'icon': Icons.flash_on_rounded, 'label': 'Mood'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('AR Room')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.1,
        ),
        itemCount: cards.length,
        itemBuilder: (context, index) {
          final item = cards[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item['icon'] as IconData, size: 36),
                  const SizedBox(height: 12),
                  Text(item['label'] as String),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
