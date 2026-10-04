// P13 / SAFETY-009 — the two transparency surfaces the app had none of:
// an AI-provenance badge and a boundary-of-competence disclaimer.

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/ai_disclaimer_banner.dart';
import 'package:anime_waifu/widgets/ai_provenance_badge.dart';
import 'package:anime_waifu/widgets/chat/markdown_message_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: ThemeData(
    extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('AiProvenanceBadge.labelFor', () {
    test('labels AI-generated content', () {
      expect(
        AiProvenanceBadge.labelFor(MessageSource.aiGenerated),
        'AI-generated',
      );
    });

    test('stays silent for user / system / companion by default', () {
      expect(AiProvenanceBadge.labelFor(MessageSource.user), isNull);
      expect(AiProvenanceBadge.labelFor(MessageSource.system), isNull);
      expect(AiProvenanceBadge.labelFor(MessageSource.companion), isNull);
    });

    test('can label companion replies when asked', () {
      expect(
        AiProvenanceBadge.labelFor(MessageSource.companion, alwaysLabel: true),
        isNotNull,
      );
    });
  });

  group('AiProvenanceBadge widget', () {
    testWidgets('renders nothing for the user\'s own words', (tester) async {
      await tester.pumpWidget(
        host(const AiProvenanceBadge(source: MessageSource.user)),
      );
      expect(find.text('AI-generated'), findsNothing);
    });

    testWidgets('labels AI-generated content', (tester) async {
      await tester.pumpWidget(
        host(const AiProvenanceBadge(source: MessageSource.aiGenerated)),
      );
      expect(find.text('AI-generated'), findsOneWidget);
    });

    testWidgets('shows the model name when it is genuinely known', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.aiGenerated,
            modelLabel: 'groq',
          ),
        ),
      );
      expect(find.text('AI-generated · groq'), findsOneWidget);
    });

    testWidgets('exposes a spoken label to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(const AiProvenanceBadge(source: MessageSource.aiGenerated)),
      );
      expect(find.bySemanticsLabel('AI-generated content'), findsOneWidget);
      handle.dispose();
    });
  });

  group('MarkdownMessageBody provenance', () {
    testWidgets('badges model output by default', (tester) async {
      await tester.pumpWidget(
        host(
          const MarkdownMessageBody(
            data: 'Here is a **list**:',
            fontSize: 14,
            textColor: Colors.white,
          ),
        ),
      );
      expect(find.text('AI-generated'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('suppresses the badge for in-character companion replies', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const MarkdownMessageBody(
            data: 'Here is a **list**:',
            fontSize: 14,
            textColor: Colors.white,
            source: MessageSource.companion,
          ),
        ),
      );
      expect(find.text('AI-generated'), findsNothing);
      expect(find.byType(SelectableText), findsWidgets);
    });
  });

  group('AiDisclaimerBanner', () {
    test('mental-health copy names the boundary and the escalation path', () {
      final short = AiDisclaimerBanner.shortCopy(AiDisclaimerKind.mentalHealth);
      final detail = AiDisclaimerBanner.detailCopy(
        AiDisclaimerKind.mentalHealth,
      );
      expect(short, contains('not a licensed therapist'));
      expect(detail.toLowerCase(), contains('professional'));
    });

    test('general-advice copy covers medical, legal and financial', () {
      final detail = AiDisclaimerBanner.detailCopy(
        AiDisclaimerKind.generalAdvice,
      );
      expect(detail, contains('medical'));
      expect(detail, contains('legal'));
      expect(detail, contains('financial'));
    });

    test('does not overstate what the companion is', () {
      for (final kind in AiDisclaimerKind.values) {
        final copy =
            '${AiDisclaimerBanner.shortCopy(kind)} '
            '${AiDisclaimerBanner.detailCopy(kind)}';
        expect(copy.toLowerCase(), isNot(contains('you are a therapist')));
        expect(copy, isNot(contains('always right')));
        expect(copy, isNot(contains('replaces')));
      }
    });

    testWidgets('renders and is announced to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(const AiDisclaimerBanner(kind: AiDisclaimerKind.mentalHealth)),
      );
      expect(find.byType(AiDisclaimerBanner), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel(
          AiDisclaimerBanner.semanticsLabel(AiDisclaimerKind.mentalHealth),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
