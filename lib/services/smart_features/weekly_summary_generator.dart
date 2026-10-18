class WeeklySummaryGenerator {
  String generateSummaryPrompt({
    required int messagesSent,
    required String mood,
  }) {
    return '''
[Weekly Recap]
The user sent $messagesSent messages this week.
Their overall mood was: $mood.
Please provide a brief, supportive summary acknowledging their week.
''';
  }
}
