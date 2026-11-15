// FEAT-3D-010: widget tests for the 2D fallback companion view.
//
// Covers the three behaviours the feature promises: avatar rendering, the
// lip-sync mouth tied to the TTS speaking flag, and the spring sway reacting
// to a horizontal drag.

import 'package:anime_waifu/core/providers/vrm_overlay_settings.dart';
import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:anime_waifu/widgets/vrm/vrm_2d_fallback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _avatar = 'assets/img/zero_two/avatar.webp';

Widget _host({
  required bool speaking,
  Vrm2DExpression expression = Vrm2DExpression.neutral,
}) => MaterialApp(
  home: Scaffold(
    body: Vrm2DFallback(
      avatarAsset: _avatar,
      speaking: speaking,
      expression: expression,
    ),
  ),
);

void main() {
  testWidgets('renders the waifu avatar', (tester) async {
    await tester.pumpWidget(_host(speaking: false));
    await tester.pump();
    expect(find.byKey(const Key('vrm2d-avatar')), findsOneWidget);
    expect(find.byType(Vrm2DFallback), findsOneWidget);
  });

  testWidgets('shows the live companion expression', (tester) async {
    await tester.pumpWidget(
      _host(speaking: false, expression: Vrm2DExpression.excited),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vrm2d-expression-excited')), findsOneWidget);

    await tester.pumpWidget(
      _host(speaking: false, expression: Vrm2DExpression.sleepy),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vrm2d-expression-sleepy')), findsOneWidget);

    await tester.pumpWidget(
      _host(speaking: false, expression: Vrm2DExpression.happy),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vrm2d-expression-happy')), findsOneWidget);
  });

  testWidgets('mouth is hidden while idle and visible while speaking', (
    tester,
  ) async {
    await tester.pumpWidget(_host(speaking: false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );

    await tester.pumpWidget(_host(speaking: true));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1,
    );

    // Speaking stops → mouth closes again.
    await tester.pumpWidget(_host(speaking: false));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );
  });

  testWidgets('viseme weights dynamically reshape mouth geometry', (
    tester,
  ) async {
    final lipSync = AvatarLipSyncService.instance;
    lipSync.start();
    lipSync.setSpeechText('a');
    lipSync.updateSpeechProgress(0);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Vrm2DFallback(
            avatarAsset: _avatar,
            speaking: true,
            lipSyncService: lipSync,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final mouthAa = tester.widget<AnimatedContainer>(find.byKey(const Key('vrm2d-mouth')));
    final constraintsAa = mouthAa.constraints;
    expect(constraintsAa, isNotNull);

    // Switch speech text to 'o' (round mouth)
    lipSync.setSpeechText('o');
    lipSync.updateSpeechProgress(0);
    await tester.pump(const Duration(milliseconds: 120));

    final mouthOh = tester.widget<AnimatedContainer>(find.byKey(const Key('vrm2d-mouth')));
    final constraintsOh = mouthOh.constraints;
    expect(constraintsOh, isNotNull);
    // 'oh' produces a narrower, more circular mouth than wide open 'aa'
    expect(constraintsOh!.maxWidth, lessThan(constraintsAa!.maxWidth));

    lipSync.stop();
  });

  testWidgets('horizontal drag drives the sway spring without errors', (
    tester,
  ) async {
    await tester.pumpWidget(_host(speaking: false));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.timedDrag(
      find.byType(Vrm2DFallback),
      const Offset(120, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  test('overlay settings round-trips wardrobe / toon / 2D preferences', () {
    final restored = VrmOverlaySettings.fromJson(const {
      'toonMode': true,
      'twoDMode': true,
      'accessory': 'halo',
      'outfitColor': '#00e676',
    });
    expect(restored.toonMode, isTrue);
    expect(restored.twoDMode, isTrue);
    expect(restored.accessory, 'halo');
    expect(restored.outfitColor, '#00e676');

    final defaults = VrmOverlaySettings.fromJson(const {});
    expect(defaults.toonMode, isFalse);
    expect(defaults.twoDMode, isFalse);
    expect(defaults.accessory, 'none');
    expect(defaults.outfitColor, '');
  });

  test('loads the saved 2D companion preference', () async {
    SharedPreferences.setMockInitialValues({
      'vrm_companion_two_d_mode_v1': true,
    });
    final settings = VrmOverlaySettings.instance;
    await settings.loadTwoDMode();
    expect(settings.twoDMode, isTrue);
  });
}
