import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  final Finder cta = find.byKey(const ValueKey<String>('onboarding_cta'));

  Future<void> pumpFlow(
    WidgetTester tester, {
    VoidCallback? onComplete,
    VoidCallback? onSkip,
    OnboardingStepEventCallback? onStepEvent,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingFlow(
          onComplete: onComplete ?? () {},
          onSkip: onSkip,
          onStepEvent: onStepEvent,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders the first tour page and completes when skipped', (
    WidgetTester tester,
  ) async {
    bool completed = false;
    bool skipped = false;

    await pumpFlow(
      tester,
      onComplete: () => completed = true,
      onSkip: () => skipped = true,
    );

    expect(find.text('Welcome to O2-WAIFU'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(skipped, isTrue, reason: 'skip must be distinguishable in state');
  });

  testWidgets('T1: resumes the tour at the persisted page and persists moves', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsKeys.onboardingTourPage: 3,
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();

    await pumpFlow(tester);

    expect(find.text('Evolving Relationship'), findsOneWidget);
    expect(
      find.text('Welcome back — picking up where you left off.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('40+ Built-in Tools'), findsOneWidget);
    expect(PrefsCache.instance.getInt(PrefsKeys.onboardingTourPage), 4);
  });

  testWidgets('T5: collects goals and tone, then finishes and clears resume', (
    WidgetTester tester,
  ) async {
    bool completed = false;
    await pumpFlow(tester, onComplete: () => completed = true);

    // Walk the whole tour to reach the goals step.
    for (int i = 0; i < 6; i++) {
      await tester.tap(cta);
      await tester.pumpAndSettle();
    }

    expect(find.text('What should we work on?'), findsOneWidget);
    await tester.tap(find.text('Wellness'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep'));
    await tester.pumpAndSettle();
    expect(
      PrefsCache.instance.getString(PrefsKeys.lifestyleGoals),
      '["wellness","sleep"]',
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('How should she talk to you?'), findsOneWidget);
    await tester.tap(find.text('Calm'));
    await tester.pumpAndSettle();
    expect(PrefsCache.instance.getString(PrefsKeys.tonePreference), 'calm');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // T6: the rationale explains each permission and requests nothing until the
    // user asks for it.
    expect(find.text('Two things she needs'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(
      PrefsCache.instance.getBool(PrefsKeys.permissionsRationaleDone),
      isTrue,
    );
    expect(PrefsCache.instance.getInt(PrefsKeys.onboardingTourPage), isNull);
  });

  testWidgets('T5: an empty goal selection is accepted, not blocked', (
    WidgetTester tester,
  ) async {
    bool completed = false;
    await pumpFlow(tester, onComplete: () => completed = true);

    for (int i = 0; i < 6; i++) {
      await tester.tap(cta);
      await tester.pumpAndSettle();
    }

    expect(
      find.text('Nothing selected — you can pick goals later in Settings.'),
      findsOneWidget,
    );
    expect(
      PrefsCache.instance.getString(PrefsKeys.lifestyleGoals),
      isNull,
      reason: 'an empty selection must not persist a bogus goal list',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('How should she talk to you?'), findsOneWidget);
    expect(completed, isFalse, reason: 'the flow is not finished yet');

    // T5: an empty goal selection must not block the rest of the tour.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Two things she needs'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
  });

  testWidgets('T5: reports step entry, exit and abandonment', (
    WidgetTester tester,
  ) async {
    final List<OnboardingStepEvent> events = <OnboardingStepEvent>[];
    await pumpFlow(tester, onStepEvent: events.add);

    expect(events.first.stepId, 'tour_0');
    expect(events.first.phase, OnboardingStepPhase.enter);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(events.any((OnboardingStepEvent e) => e.stepId == 'tour_1'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    expect(events.last.phase, OnboardingStepPhase.abandon);
  });

  testWidgets('T3: Back from the goals step returns to the last tour page', (
    WidgetTester tester,
  ) async {
    await pumpFlow(tester);

    for (int i = 0; i < 6; i++) {
      await tester.tap(cta);
      await tester.pumpAndSettle();
    }
    expect(find.text('What should we work on?'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Privacy First'), findsOneWidget);
  });

  testWidgets('T6: the permission rationale is shown only once', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsKeys.permissionsRationaleDone: true,
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();

    bool completed = false;
    await pumpFlow(tester, onComplete: () => completed = true);

    for (int i = 0; i < 6; i++) {
      await tester.tap(cta);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Two things she needs'), findsNothing);
    expect(completed, isTrue);
  });

  testWidgets('T8: copy resolves for the active locale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OnboardingFlow(onComplete: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('O2-WAIFU へようこそ'), findsOneWidget);
    expect(find.text('スキップ'), findsOneWidget);
  });
}
