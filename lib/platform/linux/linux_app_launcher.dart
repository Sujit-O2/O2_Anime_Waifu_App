import 'dart:async';
import 'dart:io';

import '../platform_adapter.dart';

/// Linux app launcher using xdg-open and .desktop file scanning.
class LinuxAppLauncher {
  static const List<String> _desktopDirs = [
    '/usr/share/applications',
    '/usr/local/share/applications',
    '/var/lib/flatpak/exports/share/applications',
    '/var/lib/snapd/desktop/applications',
  ];

  /// Launch an app by name.
  ///
  /// Tries multiple strategies:
  /// 1. Direct xdg-open with the app name
  /// 2. Search .desktop files for a match
  /// 3. Try common app names
  Future<bool> launch(String appName) async {
    final normalized = appName.toLowerCase().trim();

    // Strategy 1: Try xdg-open directly (works for URLs, files, some apps)
    try {
      final result = await Process.run('xdg-open', [normalized]);
      if (result.exitCode == 0) return true;
    } catch (_) {}

    // Strategy 2: Search .desktop files
    final desktopFile = await _findDesktopFile(normalized);
    if (desktopFile != null) {
      try {
        final result = await Process.run('gtk-launch', [desktopFile]);
        if (result.exitCode == 0) return true;
      } catch (_) {}
    }

    // Strategy 3: Try common app name mappings
    final mappings = _commonAppMappings[normalized];
    if (mappings != null) {
      for (final cmd in mappings) {
        try {
          final result = await Process.run('which', [cmd]);
          if (result.exitCode == 0) {
            await Process.start(cmd, [], mode: ProcessStartMode.detached);
            return true;
          }
        } catch (_) {}
      }
    }

    // Strategy 4: Try launching as a command directly
      try {
        final proc = await Process.start(normalized, [], mode: ProcessStartMode.detached);
        if (proc.pid > 0) return true;
      } catch (_) {}

    return false;
  }

  /// Get a list of installed applications by scanning .desktop files.
  Future<List<AppInfo>> getInstalledApps() async {
    final apps = <AppInfo>[];
    final seen = <String>{};

    for (final dirPath in _desktopDirs) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;

      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        if (!entity.path.endsWith('.desktop')) continue;

        try {
          final content = await entity.readAsString();
          final info = _parseDesktopFile(content, entity.path);
          if (info != null && !seen.contains(info.packageName)) {
            seen.add(info.packageName);
            apps.add(info);
          }
        } catch (_) {}
      }
    }

    // Also scan user local directory
    final home = Platform.environment['HOME'];
    if (home != null) {
      final userDir = Directory('$home/.local/share/applications');
      if (await userDir.exists()) {
        await for (final entity in userDir.list()) {
          if (entity is! File) continue;
          if (!entity.path.endsWith('.desktop')) continue;

          try {
            final content = await entity.readAsString();
            final info = _parseDesktopFile(content, entity.path);
            if (info != null && !seen.contains(info.packageName)) {
              seen.add(info.packageName);
              apps.add(info);
            }
          } catch (_) {}
        }
      }
    }

    apps.sort((a, b) => a.name.compareTo(b.name));
    return apps;
  }

  /// Open a URL in the default browser.
  Future<void> openUrl(String url) async {
    await Process.run('xdg-open', [url]);
  }

  Future<String?> _findDesktopFile(String appName) async {
    for (final dirPath in _desktopDirs) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;

      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        if (!entity.path.endsWith('.desktop')) continue;

        final basename = entity.path.split('/').last.toLowerCase();
        if (basename.contains(appName) || basename == '$appName.desktop') {
          return entity.path.split('/').last;
        }
      }
    }
    return null;
  }

  AppInfo? _parseDesktopFile(String content, String filePath) {
    String? name;
    bool noDisplay = false;

    for (final line in content.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('Name=') && name == null) {
        name = trimmed.substring(5).trim();
      } else if (trimmed == 'NoDisplay=true') {
        noDisplay = true;
      }
    }

    if (noDisplay || name == null || name.isEmpty) return null;

    return AppInfo(
      name: name,
      packageName: filePath.split('/').last.replaceAll('.desktop', ''),
    );
  }

  static const Map<String, List<String>> _commonAppMappings = {
    'firefox': ['firefox', 'firefox-esr'],
    'chrome': ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser'],
    'spotify': ['spotify'],
    'code': ['code', 'code-oss', 'codium'],
    'terminal': ['gnome-terminal', 'konsole', 'xfce4-terminal', 'alacritty', 'kitty'],
    'files': ['nautilus', 'dolphin', 'thunar', 'nemo'],
    'settings': ['gnome-control-center', 'systemsettings'],
    'calculator': ['gnome-calculator', 'kcalc'],
    'text editor': ['gedit', 'kate', 'mousepad', 'xed'],
    'screenshot': ['gnome-screenshot', 'spectacle', 'flameshot'],
    'file manager': ['nautilus', 'dolphin', 'thunar', 'nemo'],
    'browser': ['firefox', 'google-chrome', 'chromium'],
    'music': ['rhythmbox', 'lollypop', 'clementine', 'spotify'],
    'video': ['vlc', 'totem', 'mpv', 'celluloid'],
    'image': ['eog', 'gwenview', 'feh', 'sxiv'],
  };
}
