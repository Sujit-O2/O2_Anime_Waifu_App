import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/chat/markdown_message_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('looksLikeMarkdown', () {
    test('plain prose is not markdown', () {
      expect(looksLikeMarkdown('hey there, how are you doing today?'), isFalse);
      expect(looksLikeMarkdown('I am fine :) thanks'), isFalse);
      expect(looksLikeMarkdown(''), isFalse);
    });

    test('a single asterisk is chat punctuation, not emphasis', () {
      // Guards the most common false positive: "*stars*" lookalikes and lone
      // markers must keep the cheap SelectableText path.
      expect(looksLikeMarkdown('rate this 5 * 5 please'), isFalse);
      expect(looksLikeMarkdown('a * b'), isFalse);
      expect(looksLikeMarkdown('wow*'), isFalse);
    });

    test('paired bold markers are markdown', () {
      expect(looksLikeMarkdown('I am **very** happy'), isTrue);
      expect(looksLikeMarkdown('**whole** message'), isTrue);
    });

    test('headings must be at the start of a line and followed by text', () {
      expect(looksLikeMarkdown('## Notes'), isTrue);
      expect(looksLikeMarkdown('intro\n# Heading here'), isTrue);
      expect(looksLikeMarkdown('c# is a language'), isFalse);
      expect(looksLikeMarkdown('tag # not a heading'), isFalse);
    });

    test('list markers are markdown', () {
      expect(looksLikeMarkdown('- milk\n- eggs'), isTrue);
      expect(looksLikeMarkdown('1. first\n2. second'), isTrue);
      expect(looksLikeMarkdown('steps:\n\n1) one'), isTrue);
      expect(looksLikeMarkdown('5 - 3 = 2'), isFalse);
    });

    test('links are markdown', () {
      expect(looksLikeMarkdown('see [docs](https://example.com)'), isTrue);
      expect(looksLikeMarkdown('go to https://example.com/x'), isTrue);
      expect(looksLikeMarkdown('not-a-url: ftp:'), isFalse);
    });

    test('inline code and fences are markdown', () {
      expect(looksLikeMarkdown('call `reset()` first'), isTrue);
      expect(looksLikeMarkdown('```dart\nvoid main() {}\n```'), isTrue);
      expect(looksLikeMarkdown('```\nplain block\n```'), isTrue);
    });

    test('empty backticks are not code', () {
      expect(looksLikeMarkdown('use `` to quote'), isFalse);
    });
  });

  group('MarkdownMessageBody widget (L14)', () {
    Widget host(String data, {bool selectable = true}) {
      return MaterialApp(
        theme: ThemeData(
          extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MarkdownMessageBody(
              data: data,
              fontSize: 14,
              textColor: Colors.white,
              selectable: selectable,
            ),
          ),
        ),
      );
    }

    testWidgets('renders emphasis, lists and code without error', (tester) async {
      await tester.pumpWidget(host(
        'Here is **bold** and a list:\n\n- one\n- two\n\n```\ncode()\n```',
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(RichText), findsWidgets);
    });

    testWidgets('selectable: false renders plain, non-selectable text',
        (tester) async {
      await tester.pumpWidget(host('plain **text**', selectable: false));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(SelectableText), findsNothing);
    });

    testWidgets('selectable: true renders selectable blocks',
        (tester) async {
      await tester.pumpWidget(host('selectable **text**'));
      await tester.pump();
      expect(find.byType(SelectableText), findsWidgets);
      expect(find.byType(SelectionArea), findsNothing);
    });
  });
}
