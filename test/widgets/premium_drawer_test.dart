import 'package:flutter/material.dart';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/widgets/premium_drawer.dart';

/// Long enough to exceed any plausible row width at a 2x text scale.
const String _longEmail =
    'a-very-long-user-address.with.plus-tags-and-more@subdomain.example.co.uk';

void main() {
  setUpAll(() async {
    // The drawer reads the memoised app info; resolve it once with a known
    // value so no test depends on the platform channel.
    PackageInfo.setMockInitialValues(
      appName: 'Anime Waifu',
      packageName: 'anime_waifu',
      version: '20.0.2',
      buildNumber: '1',
      buildSignature: '',
    );
    // Keep `WaifuProfiles.current` off its "prefs not ready" warning path.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrefsCache.ensureInitialized();
  });

  Future<void> pumpDrawer(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1.0,
    int currentIndex = 0,
    String? userName,
    String? userEmail,
    bool disableAnimations = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: Scaffold(
              key: scaffoldKey,
              drawer: PremiumDrawer(
                currentIndex: currentIndex,
                onNavigate: (_) {},
                userName: userName,
                userEmail: userEmail,
                affectionPoints: 1234,
                streakDays: 7,
                relationshipLevel: 'Soulmate',
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );

    scaffoldKey.currentState!.openDrawer();
    await tester.pump();
    if (disableAnimations) return;
    // Step through the staggered entrance like a real frame loop so implicit
    // hand-off animations (e.g. the gradient cross-fade) actually complete.
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  testWidgets('renders identity row with a very long email at width 320', (
    tester,
  ) async {
    await pumpDrawer(
      tester,
      size: const Size(320, 900),
      userName: 'Darling',
      userEmail: _longEmail,
    );

    expect(find.text(_longEmail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long email at 2x text scale does not overflow', (tester) async {
    await pumpDrawer(
      tester,
      size: const Size(320, 900),
      textScale: 2.0,
      userName: 'Darling',
      userEmail: _longEmail,
    );

    expect(find.text(_longEmail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('avatar scales with the viewport', (tester) async {
    await pumpDrawer(tester, size: const Size(320, 900));
    final Size narrow = tester.getSize(find.byIcon(Icons.person_rounded).first);

    await pumpDrawer(tester, size: const Size(1000, 900));
    final Size wide = tester.getSize(find.byIcon(Icons.person_rounded).first);

    expect(wide.width, greaterThan(narrow.width));
  });

  testWidgets('menu items expose button semantics with labels', (tester) async {
    final handle = tester.ensureSemantics();
    // LauncherShell tabs are [home, chat], so the drawer's Chat item maps to
    // index 1 (routing rework in 319974e8); pump with 1 to assert Chat's
    // selected semantics.
    await pumpDrawer(tester, currentIndex: 1);

    expect(find.bySemanticsLabel('Chat'), findsOneWidget);
    expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
    expect(find.bySemanticsLabel('Media'), findsOneWidget);
    expect(find.bySemanticsLabel('All Features, NEW'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);

    final SemanticsNode chat = tester.getSemantics(
      find.bySemanticsLabel('Chat'),
    );
    expect(chat.flagsCollection.isButton, isTrue);
    expect(chat.flagsCollection.isSelected, Tristate.isTrue);

    final SemanticsNode media = tester.getSemantics(
      find.bySemanticsLabel('Media'),
    );
    expect(media.flagsCollection.isButton, isTrue);
    expect(media.flagsCollection.isSelected, isNot(Tristate.isTrue));

    handle.dispose();
  });

  testWidgets('about entry exposes a localized button label', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpDrawer(tester);

    expect(find.bySemanticsLabel('About'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('MediaQuery.disableAnimations jumps to the resting state', (
    tester,
  ) async {
    await pumpDrawer(tester, disableAnimations: true);

    // The entrance controller is parked at its end value, so the shell slide is
    // already at its resting offset on the first frame.
    final SlideTransition slide = tester.widget(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(SlideTransition),
      ),
    );
    expect(slide.position.value, Offset.zero);
    expect(find.text('Chat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
