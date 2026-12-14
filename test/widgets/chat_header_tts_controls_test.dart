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

  testWidgets('ChatHeaderArea renders continuous TTS, pause/resume and stop controls', (
    tester,
  ) async {
    var toggleCalls = 0;
    var pauseResumeCalls = 0;
    var stopCalls = 0;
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
        onPauseResumeTts: () => pauseResumeCalls++,
        onStopTts: () => stopCalls++,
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

    // Speaking state: pause and stop controls appear.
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
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.stop_circle_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(pauseResumeCalls, 1);

    await tester.tap(find.byIcon(Icons.stop_circle_outlined));
    await tester.pump();
    expect(stopCalls, 1);

    // Paused state: status shows SPEECH PAUSED and play/resume icon appears.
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
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.stop_circle_outlined), findsOneWidget);
  });
}
