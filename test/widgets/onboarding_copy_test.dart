import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/screens/utilities/onboarding_copy.dart';

void main() {
  test('T8: every shipped locale covers the English key set', () {
    final Set<String> english = OnboardingCopy.catalogs['en']!.keys.toSet();

    for (final String language in OnboardingCopy.supportedLanguages) {
      final Map<String, String> catalog = OnboardingCopy.catalogs[language]!;
      expect(
        english.difference(catalog.keys.toSet()),
        isEmpty,
        reason: '$language is missing onboarding copy keys',
      );
      expect(catalog.values.any((String v) => v.trim().isEmpty), isFalse);
    }
  });

  test('T8: unknown locales and keys degrade to English', () {
    expect(OnboardingCopy.languageOf(const Locale('xx')), 'en');
    expect(OnboardingCopy.languageOf(null), 'en');
    expect(OnboardingCopy.t('pt', 'tour.skip'), 'Skip');
    expect(OnboardingCopy.t('en', 'no.such.key'), 'no.such.key');
  });

  test('T8: placeholders are substituted', () {
    expect(
      OnboardingCopy.t('en', 'tour.cta.meet', <String, String>{'name': 'Rem'}),
      'Meet Rem',
    );
    expect(
      OnboardingCopy.t('en', 'profile.step', <String, String>{
        'current': '2',
        'total': '5',
      }),
      'Step 2 of 5',
    );
  });

  test('T8: a resolved bundle keeps order for batch lookups', () {
    const OnboardingStrings copy = OnboardingStrings('en');
    expect(copy.tAll(<String>['tour.skip', 'tour.next']), <String>[
      'Skip',
      'Next',
    ]);
    expect(OnboardingCopy.keys.length, greaterThan(50));
  });
}
