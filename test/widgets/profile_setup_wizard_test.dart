import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/screens/utilities/profile_setup_page.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:provider/provider.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  var _pumpCount = 0;

  Future<void> pumpWizard(WidgetTester tester) async {
    // A fresh key forces a fresh State, so a re-pump really is a "restart".
    _pumpCount++;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SettingsProvider(),
        child: MaterialApp(
          home: ProfileSetupPage(
            key: ValueKey<int>(_pumpCount),
            onComplete: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// [UserProfileService.update] debounces its Firestore sync by 5s; let that
  /// timer fire so the test does not end with a pending timer.
  Future<void> flushProfileSync(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 6));

  testWidgets('T2: the name is validated on the step it is collected', (
    WidgetTester tester,
  ) async {
    await pumpWizard(tester);

    expect(find.text('Step 1 of 5'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a name'), findsOneWidget);
    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(PrefsCache.instance.getInt(PrefsKeys.onboardingProfileStep), isNull);
  });

  testWidgets('T2: a valid name advances and is written through immediately', (
    WidgetTester tester,
  ) async {
    await pumpWizard(tester);

    await tester.enterText(find.byType(TextFormField), 'Sujit');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 5'), findsOneWidget);
    // T1 write-through: the value survives a restart even though the wizard is
    // only on step 2.
    expect(UserProfileService.instance.name, 'Sujit');
    expect(PrefsCache.instance.getInt(PrefsKeys.onboardingProfileStep), 1);

    await flushProfileSync(tester);
  });

  testWidgets('T2: optional fields are labelled and the email is validated', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsKeys.onboardingProfileStep: 3,
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();

    await pumpWizard(tester);

    // T1: resumes at the persisted sub-step.
    expect(find.text('Step 4 of 5'), findsOneWidget);
    expect(find.text('Where are you from?'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Optional'), findsWidgets);
    expect(find.text('Step 5 of 5'), findsOneWidget);

    // Empty is accepted — the field is genuinely optional.
    await tester.tap(find.text('Next: AI Companion'));
    await tester.pumpAndSettle();

    // ... but a malformed address is not.
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsKeys.onboardingProfileStep: 4,
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    await pumpWizard(tester);

    expect(find.text('Step 5 of 5'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.tap(find.text('Next: AI Companion'));
    await tester.pumpAndSettle();

    expect(
      find.text('That does not look like an email address'),
      findsOneWidget,
    );
    expect(find.text('Step 5 of 5'), findsOneWidget);

    await flushProfileSync(tester);
  });

  testWidgets('T3: Back returns to the previous step without losing progress', (
    WidgetTester tester,
  ) async {
    await pumpWizard(tester);

    await tester.enterText(find.byType(TextFormField), 'Sujit');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 5'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(find.text('What should I call you?'), findsOneWidget);
    // Stepping back must not lower the resume point.
    expect(PrefsCache.instance.getInt(PrefsKeys.onboardingProfileStep), 1);

    await flushProfileSync(tester);
  });

  testWidgets('T3: Skip is honest about what is lost and links to Settings', (
    WidgetTester tester,
  ) async {
    await pumpWizard(tester);

    expect(
      find.text('Skip — you can fill this in later from Settings'),
      findsOneWidget,
    );

    await tester.tap(
      find.text('Skip — you can fill this in later from Settings'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skip profile setup?'), findsOneWidget);
    expect(
      find.text(
        'She will call you by a nickname until you add your details. You can '
        'fill everything in from Settings → Profile at any time.',
      ),
      findsOneWidget,
    );
    expect(find.text('Open profile settings'), findsOneWidget);

    // Backing out of the sheet leaves the wizard where it was.
    await tester.tap(find.text('Keep going'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);

    await flushProfileSync(tester);
  });

  testWidgets('T4: the progress bar reflects the true sub-step position', (
    WidgetTester tester,
  ) async {
    await pumpWizard(tester);

    LinearProgressIndicator barOf(WidgetTester t) =>
        t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));

    expect(barOf(tester).value, closeTo(1 / 6, 0.001));

    await tester.enterText(find.byType(TextFormField), 'Sujit');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(barOf(tester).value, closeTo(2 / 6, 0.001));

    await flushProfileSync(tester);
  });
}
