import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/screens/utilities/companion_profiles_page.dart';
import 'package:anime_waifu/screens/utilities/profile_wizard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('profile manager shows first companion setup when empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CompanionProfileProvider(),
        child: const MaterialApp(home: CompanionProfilesPage()),
      ),
    );

    expect(find.text('Companion profiles'), findsOneWidget);
    expect(find.text('Create your first companion'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('profile wizard opens on its welcome step', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CompanionProfileProvider(),
        child: const MaterialApp(home: ProfileWizardScreen()),
      ),
    );

    expect(find.text('STEP 1 OF 5'), findsOneWidget);
    expect(find.text('Welcome'), findsOneWidget);
    expect(
      find.text('Create a companion that feels like yours.'),
      findsOneWidget,
    );
    expect(find.text('Continue'), findsOneWidget);
  });
}
