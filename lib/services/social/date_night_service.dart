import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';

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
      colors: [AppPalette.cFF1A0022, AppPalette.cFF250014, AppPalette.cFF4B0082],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );
}
