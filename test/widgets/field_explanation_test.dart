// PROFILE-007 — FieldExplanation.explain() is now a real pure function with
// human explanations for the profile fields that steer the AI.

import 'package:anime_waifu/widgets/profile/field_explanation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FieldExplanation.explain (pure function)', () {
    test('covers the core fields', () {
      for (final key in <String>[
        'name',
        'gender',
        'interests',
        'lifestyle goals',
        'response tone',
      ]) {
        final text = FieldExplanation.explain(key);
        expect(
          text,
          isNotEmpty,
          reason: 'field "$key" must have an explanation',
        );
        expect(
          text.toLowerCase(),
          isNot(contains('todo')),
          reason: 'no stub copy left behind',
        );
      }
    });

    test('name explanation says it is used for addressing', () {
      final text = FieldExplanation.explain('name');
      expect(text, contains('addresses'));
    });

    test('interests explanation mentions recommendations', () {
      final text = FieldExplanation.explain('interests');
      expect(text.toLowerCase(), contains('recommend'));
    });

    test('lifestyle goals explanation mentions suggestions being nudged',
        () {
      final text = FieldExplanation.explain('lifestyle goals');
      expect(text, contains('suggestions'));
      expect(text, contains('toward'));
    });

    test('response tone explanation describes the voice of replies', () {
      final text = FieldExplanation.explain('response tone');
      expect(text, contains('voice'));
    });

    test('deterministic: same key → stable explanation', () {
      expect(
        FieldExplanation.explain('gender'),
        FieldExplanation.explain('gender'),
      );
    });

    test('alias acceptance: casing / spaces / underscores', () {
      expect(
        FieldExplanation.explain('LifestyleGoals'),
        FieldExplanation.explain('lifestyle_goals'),
      );
      expect(
        FieldExplanation.explain('RESPONSE TONE'),
        FieldExplanation.explain('responsetone'),
      );
      expect(
        FieldExplanation.explain('tone'),
        FieldExplanation.explain('response tone'),
      );
      expect(
        FieldExplanation.explain('hobbies'),
        FieldExplanation.explain('interests'),
      );
    });

    test('unknown fields get an honest generic explanation, not empty', () {
      final text = FieldExplanation.explain('zebra_count');
      expect(text, isNotEmpty);
      expect(text, contains('tailor'));
    });
  });

  group('FieldExplanation widget', () {
    Widget host(List<String> fields) => MaterialApp(
      home: Scaffold(body: FieldExplanation(fields: fields)),
    );

    testWidgets('default constructor still renders nothing (back-compat)',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: FieldExplanation()));
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('renders one explanation per opted-in field', (tester) async {
      await tester.pumpWidget(host(['name', 'gender']));
      expect(find.byType(Text), findsNWidgets(2));
      expect(find.byType(FieldExplanation), findsOneWidget);
    });

    testWidgets('empty field list renders nothing', (tester) async {
      await tester.pumpWidget(host(const []));
      expect(find.byType(Text), findsNothing);
    });
  });
}
