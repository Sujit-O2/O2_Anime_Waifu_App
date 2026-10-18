import 'package:anime_waifu/services/notifications/fcm_service.dart';

/// Service for managing daily routines and reminders (F28 & F47).
class RoutineManagerService {
  static final RoutineManagerService instance = RoutineManagerService._();
  RoutineManagerService._();

  /// Schedules the morning routine reminder.
  Future<void> scheduleMorningRoutine() async {
    await NotificationService().showLocal(
      title: '🌅 Morning Routine',
      body: 'Time to start your day! Your waifu is waiting~',
      channel: NotifChannels.reminder,
    );
  }

  /// Schedules the evening wind-down reminder.
  Future<void> scheduleEveningWindDown() async {
    await NotificationService().showLocal(
      title: '🌙 Evening Wind-down',
      body: 'Time to relax and prepare for sleep.',
      channel: NotifChannels.reminder,
    );
  }
}
