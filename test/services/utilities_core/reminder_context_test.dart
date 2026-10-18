import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReminderService contextual reminders', () {
    test('parses task, habit, and emotional check-in context labels', () {
      expect(ReminderService.parseContext('habit'), ReminderContext.habit);
      expect(
        ReminderService.parseContext('emotional_check_in'),
        ReminderContext.emotionalCheckIn,
      );
      expect(ReminderService.parseContext(null), ReminderContext.task);
    });

    test('reminder wording follows the selected context without assumptions', () {
      expect(
        ReminderService.buildContextualReminder(
          ReminderContext.task,
          'submit the form',
        ),
        'Task reminder: submit the form',
      );
      expect(
        ReminderService.buildContextualReminder(
          ReminderContext.habit,
          'stretch for five minutes',
        ),
        'Habit check-in: stretch for five minutes',
      );
      expect(
        ReminderService.buildContextualReminder(
          ReminderContext.emotionalCheckIn,
          'pause and check how I feel',
        ),
        'A gentle check-in you planned: pause and check how I feel. Take it at your own pace.',
      );
    });

    test('old reminder data defaults to task context', () {
      final reminder = ReminderItem.fromJson(<String, dynamic>{
        'id': 'legacy-1',
        'text': 'Task reminder: water plants',
        'triggerAt': DateTime(2026, 1, 1).toIso8601String(),
      });

      expect(reminder.context, ReminderContext.task);
      expect(
        ReminderItem.fromJson(reminder.toJson()).context,
        ReminderContext.task,
      );
    });
  });
}
