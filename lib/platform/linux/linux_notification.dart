import 'dart:async';
import 'dart:io';

/// Linux desktop notification service using notify-send.
class LinuxNotificationService {
  /// Show a desktop notification.
  ///
  /// Uses notify-send which works with most Linux desktop environments
  /// (GNOME, KDE, XFCE, etc.) via D-Bus.
  Future<void> show({
    required String title,
    required String body,
    String? icon,
  }) async {
    final args = <String>[
      '--app-name=Zero Two',
      title,
      body,
    ];

    if (icon != null && icon.isNotEmpty) {
      args.insertAll(0, ['--icon=$icon']);
    }

    try {
      await Process.run('notify-send', args);
    } catch (e) {
      stderr.writeln('[LinuxNotification] Failed to send notification: $e');
    }
  }
}
