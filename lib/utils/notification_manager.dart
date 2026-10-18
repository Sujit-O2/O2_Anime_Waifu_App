/// Notification manager utility (Epic C50).
class NotificationManager {
  const NotificationManager();

  /// Groups pending or active notifications.
  static void groupNotifications() {}
}

/// Extension providing instance method access on [NotificationManager].
extension NotificationManagerExt on NotificationManager {
  /// Groups pending or active notifications.
  void groupNotifications() => NotificationManager.groupNotifications();
}

/// Top-level helper function for grouping notifications.
void groupNotifications() => NotificationManager.groupNotifications();
