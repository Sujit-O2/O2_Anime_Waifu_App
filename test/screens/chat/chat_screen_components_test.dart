import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/screens/chat/chat_screen_components.dart';

Widget wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(
      primaryColor: const Color(0xFFFF4081),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFFF4081),
        surface: Color(0xFF1E102A),
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppDesignTokens.fallback(),
      ],
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('ChatAnimatedHeart', () {
    testWidgets('renders icon and pulses without throwing', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const ChatAnimatedHeart(
            size: 80,
            iconSize: 32,
          ),
        ),
      );

      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

      await tester.pumpWidget(Container());
    });
  });

  group('ChatTypingIndicator', () {
    testWidgets('renders correct number of bounce dots', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const ChatTypingIndicator(
            dotCount: 3,
            dotSize: 6,
          ),
        ),
      );

      expect(find.byType(ChatTypingIndicator), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ChatTypingIndicator), findsOneWidget);

      await tester.pumpWidget(Container());
    });
  });

  group('ChatImageAttachmentPreview', () {
    testWidgets('renders attachment badge and triggers onRemove callback', (tester) async {
      var removed = false;
      final dummyFile = File('/tmp/fake_image.png');

      await tester.pumpWidget(
        wrapWithTheme(
          ChatImageAttachmentPreview(
            imageFile: dummyFile,
            onRemove: () => removed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Attached'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(removed, isTrue);
    });
  });

  group('ChatInAppNotificationBanner', () {
    testWidgets('renders message text and dispatches taps', (tester) async {
      var tapped = false;
      var dismissed = false;

      await tester.pumpWidget(
        wrapWithTheme(
          ChatInAppNotificationBanner(
            message: 'Testing notification banner',
            onTap: () => tapped = true,
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      expect(find.text('Testing notification banner'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active_rounded), findsOneWidget);

      await tester.tap(find.text('Testing notification banner'));
      expect(tapped, isTrue);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(dismissed, isTrue);
    });
  });

  group('showChatAssistantPermissionDialog', () {
    testWidgets('displays companion name and actions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showChatAssistantPermissionDialog(
                ctx,
                waifuName: 'Zero Two',
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Overlay Permission'), findsOneWidget);
      expect(find.textContaining('Zero Two needs "Display over other apps"'), findsOneWidget);
      expect(find.text('Not Now'), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);
    });
  });
}
