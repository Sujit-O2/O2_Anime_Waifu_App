import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/chat_bubble_renderer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  ChatMessage bubble({
    String role = 'assistant',
    String content = 'hello',
    bool pinned = false,
  }) {
    return ChatMessage(role: role, content: content, isPinned: pinned);
  }

  Widget host(
    ChatMessage msg, {
    String chatSearchQuery = '',
    bool isMultiSelectMode = false,
    ValueChanged<ChatMessage>? onRetryFailedMessage,
    Set<String> selectedMessageIds = const <String>{},
  }) {
    return ChangeNotifierProvider<ThemeProvider>(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        theme: ThemeData(
          extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
        ),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ChatBubbleRenderer(
                msg: msg,
                isGhost: false,
                chatFontSize: 14,
                chatSearchQuery: chatSearchQuery,
                selectedMessageIds: selectedMessageIds,
                isMultiSelectMode: isMultiSelectMode,
                onEnterMultiSelectMode: () {},
                onToggleMessageSelection: (_) {},
                onTogglePin: (_) {},
                onShowReactionPicker: (_, _) {},
                onShowNotification: (_) {},
                onDownloadImage: (_) {},
                onRetryFailedMessage: onRetryFailedMessage,
                chatImageAsset: 'assets/img/zero_two/bg.webp',
                effectiveChatCustomPath: null,
                imageProviderFor: ({required assetPath, required customPath}) =>
                    AssetImage(customPath ?? assetPath),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('plain AI text renders selectable (L12)', (tester) async {
    await tester.pumpWidget(host(bubble(content: 'just a normal reply')));
    await tester.pump();
    expect(find.byType(SelectableText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('default AI bubble uses an opaque neutral surface', (
    tester,
  ) async {
    await tester.pumpWidget(host(bubble(content: 'A companion reply')));
    await tester.pump();
    final surface = tester.widget<Container>(
      find.byKey(const ValueKey('chat-ai-bubble-surface')),
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF202630));
    expect(decoration.color!.alpha, 0xFF);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search highlighting still renders through SelectableText.rich', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(bubble(content: 'the quick brown fox'), chatSearchQuery: 'brown'),
    );
    await tester.pump();
    expect(find.byType(SelectableText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selection is disabled in multi-select mode', (tester) async {
    await tester.pumpWidget(
      host(
        bubble(content: 'selectable but not now'),
        isMultiSelectMode: true,
        selectedMessageIds: <String>{},
      ),
    );
    await tester.pump();
    expect(find.byType(SelectableText), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI markdown renders through the markdown path (L14)', (
    tester,
  ) async {
    await tester.pumpWidget(host(bubble(content: '## Title\n\n- one\n- two')));
    await tester.pump();
    expect(find.byType(Markdown), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('user markdown is NOT rendered as markdown (L14)', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(bubble(role: 'user', content: '**bold** from the user')),
    );
    await tester.pump();
    expect(find.byType(Markdown), findsNothing);
    expect(find.byType(SelectableText), findsOneWidget);
  });

  testWidgets('a failed user send shows the retry affordance (L15)', (
    tester,
  ) async {
    ChatMessage? retried;
    await tester.pumpWidget(
      host(
        bubble(
          role: 'user',
          content: 'CONNECTION_SYNC_ERROR: could not send this',
        ),
        onRetryFailedMessage: (m) => retried = m,
      ),
    );
    await tester.pump();
    expect(find.text('Tap to retry'), findsOneWidget);
    await tester.tap(find.text('Tap to retry'));
    expect(retried, isNotNull);
    expect(retried!.content, contains('could not send this'));
  });

  testWidgets('an AI error bubble has no retry affordance', (tester) async {
    await tester.pumpWidget(
      host(
        bubble(content: 'CONNECTION_SYNC_ERROR: ai side issue'),
        onRetryFailedMessage: (_) {},
      ),
    );
    await tester.pump();
    expect(find.text('Tap to retry'), findsNothing);
  });

  testWidgets('no retry affordance when no callback is supplied (L15)', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(bubble(role: 'user', content: 'CONNECTION_SYNC_ERROR: nope')),
    );
    await tester.pump();
    expect(find.text('Tap to retry'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the pin and reaction affordances are present (L19)', (
    tester,
  ) async {
    await tester.pumpWidget(host(bubble()));
    await tester.pump();
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.add_reaction_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
