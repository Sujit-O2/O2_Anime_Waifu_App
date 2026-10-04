import 'package:flutter/material.dart';

class DateNightService {
  static const List<String> _romanticPrompts = [
    'What do you think makes our conversation special?',
    'Tell me about a memory that makes you smile.',
    'If we could go anywhere together, where would it be?',
    'What is something you have always wanted to do together?',
    'Describe the perfect evening together.',
  ];

  static const List<String> _dateIdeas = [
    'Watch the sunset together',
    'Cook dinner side by side',
    'Stargaze and make wishes',
    'Visit a cozy café',
    'Take a gentle walk',
  ];

  static String getRandomPrompt() =>
      _romanticPrompts[DateTime.now().millisecondsSinceEpoch %
          _romanticPrompts.length];

  static String getRandomDateIdea() =>
      _dateIdeas[DateTime.now().millisecondsSinceEpoch % _dateIdeas.length];

  static BoxDecoration getDateNightDecoration() => const BoxDecoration(
    gradient: LinearGradient(
      colors: [Color(0xFF1a0022), Color(0xFF250014), Color(0xFF4b0082)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );
}
