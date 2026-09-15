import 'dart:async';
import 'dart:io';

import '../platform_adapter.dart';

/// Linux music library scanner.
///
/// Scans common directories for audio files.
class LinuxMusicScanner {
  static const Set<String> _audioExtensions = {
    '.mp3', '.flac', '.wav', '.ogg', '.m4a', '.aac', '.wma', '.opus',
  };

  /// Scan the system for music files.
  Future<List<SongInfo>> scan() async {
    final songs = <SongInfo>[];
    final home = Platform.environment['HOME'];

    // Common music directories
    final dirs = <String>[
      if (home != null) '$home/Music',
      if (home != null) '$home/Downloads',
      '/usr/share/sounds',
    ];

    for (final dirPath in dirs) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;

      try {
        await _scanDirectory(dir, songs);
      } catch (_) {}
    }

    return songs;
  }

  Future<void> _scanDirectory(Directory dir, List<SongInfo> songs) async {
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;

        final ext = entity.path.toLowerCase();
        if (!_audioExtensions.any((e) => ext.endsWith(e))) continue;

        final fileName = entity.path.split('/').last;
        final nameWithoutExt = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');

        songs.add(SongInfo(
          title: nameWithoutExt,
          filePath: entity.path,
        ));
      }
    } catch (_) {}
  }
}
