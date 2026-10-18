import 'package:flutter/material.dart';

/// PROFILE-007 — explains which profile fields influence recommendations or
/// generated responses.
///
/// The explanations live in the static [explain] function so they can be
/// reused by any surface that edits a profile field (setup wizard, persona
/// editor, dashboards) without instantiating a widget. The function is pure:
/// same key in, same explanation out, always.
class FieldExplanation extends StatelessWidget {
  const FieldExplanation({super.key, this.fields = const <String>[]});

  /// Field keys whose explanations should be rendered. Empty (default)
  /// renders nothing — the widget used to be a no-op and surfaces that opt in
  /// to the explanations explicitly.
  final List<String> fields;

  /// Human explanation of why [fieldKey] matters to the AI side of the app.
  ///
  /// Matching is case/space-insensitive and accepts the snake_case,
  /// camelCase and Title Case aliases used across the codebase.
  static String explain(String fieldKey) {
    final key = fieldKey
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');
    switch (key) {
      case 'name':
        return 'The name is how your companion addresses you. It is woven '
            'into greetings and replies, so it shapes every message you get.';
      case 'gender':
        return 'Gender determines pronouns and voice choice for your '
            'companion — “she/her” vs “he/him” — and nothing else.';
      case 'interests':
      case 'hobbies':
        return 'Interests steer what anime, manga and music the app '
            'recommends, and give the copilot topics to bring up when it '
            'has nothing stronger to go on.';
      case 'lifestylegoals':
      case 'goals':
        return 'Lifestyle goals tell the copilot what you are working '
            'toward (fitness, study, creative projects), so suggestions '
            'nudge you along them instead of generic filler.';
      case 'responsetone':
      case 'tone':
        return 'Response tone sets the voice and register of replies '
            '(playful, calm, formal), applied by the companion when it '
            'writes to you.';
      default:
        return 'This field helps the app tailor what it recommends and how '
            'your companion talks with you.';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (fields.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final field in fields) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(explain(field), style: theme.textTheme.bodySmall),
          ),
        ],
      ],
    );
  }
}
