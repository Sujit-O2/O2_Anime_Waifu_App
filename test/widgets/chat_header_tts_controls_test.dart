import 'dart:convert';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/widgets/chat_header_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  final transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  Widget wrapHeader(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF4081),
          surface: Color(0xFF1E102A),
        ),
        extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
      ),
      home: Scaffold(body: SizedBox(width: 720, child: child)),
    );
  }

  test('VoiceProvider exposes continuousTtsEnabled and isTtsPaused', () {
    final provider = VoiceProvider();
    var notifications = 0;
    provider.addListener(() => notifications++);

    expect(provider.continuousTtsEnabled, isTrue);
    expect(provider.isTtsPaused, isFalse);

    provider.isTtsPaused = true;
    provider.continuousTtsEnabled = false;

    expect(provider.isTtsPaused, isTrue);
    expect(provider.continuousTtsEnabled, isFalse);
    expect(notifications, 2);
  });

  testWidgets(
    'ChatHeaderArea renders continuous TTS without duplicate playback controls',
    (tester) async {
      var toggleCalls = 0;
      final textController = TextEditingController();
      addTearDown(textController.dispose);

      ChatHeaderArea buildHeader({
        required bool isSpeaking,
        required bool continuousTtsEnabled,
        required bool isTtsPaused,
      }) {
        return ChatHeaderArea(
          isSpeaking: isSpeaking,
          isListening: false,
          wakeWordEnabledByUser: false,
          wakeWordRunning: false,
          apiKeyStatus: 'Connected',
          liteModeEnabled: false,
          imageProviderFor: ({required assetPath, required customPath}) =>
              MemoryImage(transparentPng),
          chatImageAsset: 'assets/images/logo.png',
          effectiveChatCustomPath: null,
          onLogoTap: () {},
          assistantModeEnabled: false,
          isChatSearchActive: false,
          onChatSearchActiveChanged: (_) {},
          onChatSearchClear: () => textController.clear(),
          wakeWordReady: false,
          initWakeWord: () async {},
          ensureWakeWordActive: () async {},
          mounted: true,
          wakeEffectVisible: false,
          continuousTtsEnabled: continuousTtsEnabled,
          isTtsPaused: isTtsPaused,
          onToggleContinuousTts: () => toggleCalls++,
        );
      }

      // Idle with continuous TTS enabled: speaker icon present, pause/stop hidden.
      await tester.pumpWidget(
        wrapHeader(
          buildHeader(
            isSpeaking: false,
            continuousTtsEnabled: true,
            isTtsPaused: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 550));

      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_circle_outlined), findsNothing);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pump();
      expect(toggleCalls, 1);

      // Playback controls live in the player bar, not the header.
      await tester.pumpWidget(
        wrapHeader(
          buildHeader(
            isSpeaking: true,
            continuousTtsEnabled: true,
            isTtsPaused: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 550));

      expect(find.text('DECODING SPEECH...'), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_circle_outlined), findsNothing);

      // Paused state is reflected in status; playback buttons stay in the player.
      await tester.pumpWidget(
        wrapHeader(
          buildHeader(
            isSpeaking: false,
            continuousTtsEnabled: true,
            isTtsPaused: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 550));

      expect(find.text('SPEECH PAUSED'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_circle_outlined), findsNothing);
    },
  );
}
