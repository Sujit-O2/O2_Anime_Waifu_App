import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Represents a proactive suggestion or action item on the dashboard (HOME-006).
class DashboardActionItem {
  final String id;
  final String title;
  final String description;
  final String deepLink;
  final DateTime? expiresAt;
  final bool isCompleted;
  final bool isDismissed;
  final int priority;

  const DashboardActionItem({
    required this.id,
    required this.title,
    required this.description,
    required this.deepLink,
    this.expiresAt,
    this.isCompleted = false,
    this.isDismissed = false,
    this.priority = 50,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get isActionable => !isCompleted && !isDismissed && !isExpired;
}

/// Quiet hours configuration (HOME-012).
class QuietHoursConfig {
  final bool enabled;
  final int startHour; // e.g. 22 (10 PM)
  final int startMinute;
  final int endHour; // e.g. 7 (7 AM)
  final int endMinute;

  const QuietHoursConfig({
    this.enabled = true,
    this.startHour = 22,
    this.startMinute = 0,
    this.endHour = 7,
    this.endMinute = 0,
  });

  /// Evaluates whether the given time falls within the configured quiet window.
  bool isQuietTime(DateTime time) {
    if (!enabled) return false;

    final currentMinutes = time.hour * 60 + time.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    if (startMinutes > endMinutes) {
      // Overnight window (e.g., 22:00 to 07:00)
      return currentMinutes >= startMinutes || currentMinutes < endMinutes;
    } else {
      // Same-day window (e.g., 13:00 to 15:00)
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    }
  }
}

/// HOME-006, HOME-010, HOME-012:
/// Manages dashboard recommendations, filtering out completed/expired items,
/// remembering dismissals, and respecting quiet hours.
class DashboardRecommendationEngine {
  final Map<String, DateTime> _dismissedCooldowns = {};
  final Set<String> _completedActionIds = {};
  final Duration dismissalCooldown;

  DashboardRecommendationEngine({
    this.dismissalCooldown = const Duration(days: 3),
  });

  /// HOME-010: Marks an action item as dismissed, entering cooldown.
  void dismissItem(String itemId) {
    _dismissedCooldowns[itemId] = DateTime.now();
    AppLogger.info('RecommendationEngine', 'Dismissed recommendation $itemId with ${dismissalCooldown.inDays}d cooldown');
  }

  /// HOME-006: Marks an action as completed.
  void completeItem(String itemId) {
    _completedActionIds.add(itemId);
    AppLogger.info('RecommendationEngine', 'Marked recommendation $itemId as completed');
  }

  /// HOME-006, HOME-010, HOME-012:
  /// Filters candidate recommendations, removing completed, expired, dismissed, or quiet-time prompts.
  List<DashboardActionItem> filterRecommendations({
    required List<DashboardActionItem> candidates,
    required QuietHoursConfig quietHours,
    DateTime? currentTime,
  }) {
    final now = currentTime ?? DateTime.now();
    final inQuietHours = quietHours.isQuietTime(now);

    final actionable = <DashboardActionItem>[];

    for (final item in candidates) {
      // 1. Completed check (HOME-006)
      if (item.isCompleted || _completedActionIds.contains(item.id)) {
        continue;
      }

      // 2. Expired check (HOME-006)
      if (item.isExpired) {
        continue;
      }

      // 3. Dismissal cooldown check (HOME-010)
      if (item.isDismissed || _isDismissedRecently(item.id, now)) {
        continue;
      }

      // 4. Quiet hours suppression for non-essential prompts (HOME-012)
      if (inQuietHours && item.priority > 20) {
        continue;
      }

      actionable.add(item);
    }

    actionable.sort((a, b) => a.priority.compareTo(b.priority));
    return actionable;
  }

  bool _isDismissedRecently(String id, DateTime now) {
    final dismissedAt = _dismissedCooldowns[id];
    if (dismissedAt == null) return false;
    return now.difference(dismissedAt) < dismissalCooldown;
  }

  @visibleForTesting
  void reset() {
    _dismissedCooldowns.clear();
    _completedActionIds.clear();
  }
}
