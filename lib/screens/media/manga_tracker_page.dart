import 'package:flutter/material.dart';

class MangaTrackerPage extends StatelessWidget {
  const MangaTrackerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final chapters = <Map<String, dynamic>>[
      {'title': 'Chapter 11', 'progress': 'Finished'},
      {'title': 'Chapter 12', 'progress': 'In progress'},
      {'title': 'Chapter 13', 'progress': 'Queued'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Manga Tracker')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: chapters.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final chapter = chapters[index];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(chapter['title'] as String),
              subtitle: Text(chapter['progress'] as String),
            ),
          );
        },
      ),
    );
  }
}
