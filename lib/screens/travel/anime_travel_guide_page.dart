import 'package:flutter/material.dart';

class AnimeTravelGuidePage extends StatelessWidget {
  const AnimeTravelGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final destinations = <String>[
      'Tokyo: shopping arcades, shrine walks, and neon nights',
      'Osaka: iconic food spots and vibrant evening streets',
      'Kyoto: temple routes and cozy lanes',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Anime Travel Guide')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: destinations.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(destinations[index]),
              trailing: const Icon(Icons.arrow_forward_ios_rounded),
            ),
          );
        },
      ),
    );
  }
}
