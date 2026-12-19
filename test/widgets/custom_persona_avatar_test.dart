import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/custom_persona_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders bundled avatar when no custom image is available', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomPersonaAvatar(
            placeholderAsset: WaifuProfiles.zeroTwo.avatar,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back when the saved local avatar file is missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomPersonaAvatar(
            avatarPath: '/missing/persona-avatar.png',
            placeholderAsset: WaifuProfiles.zeroTwo.avatar,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
