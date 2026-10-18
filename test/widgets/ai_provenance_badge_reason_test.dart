// AI-019 — the AiProvenanceBadge gains an optional `reason` parameter that
// renders a trailing "why this was suggested" affordance, without breaking
// any existing constructor call site.

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/ai_provenance_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  theme: ThemeData(
    extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('badge without reason keeps the old contract', () {
    testWidgets('renders the plain label, no info affordance', (tester) async {
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.aiGenerated,
            modelLabel: 'groq',
          ),
        ),
      );
      expect(find.text('AI-generated · groq'), findsOneWidget);
      expect(
        find.bySemanticsLabel(AiProvenanceBadge.reasonSemanticsLabel),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('blank/whitespace reason behaves like no reason',
        (tester) async {
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.aiGenerated,
            reason: '   ',
          ),
        ),
      );
      expect(find.text('AI-generated'), findsOneWidget);
      expect(
        find.bySemanticsLabel(AiProvenanceBadge.reasonSemanticsLabel),
        findsNothing,
      );
    });

    testWidgets('sources that get no label still render nothing',
        (tester) async {
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.user,
            reason: 'why text',
          ),
        ),
      );
      expect(find.text('AI-generated'), findsNothing);
      expect(
        find.bySemanticsLabel(AiProvenanceBadge.reasonSemanticsLabel),
        findsNothing,
      );
    });
  });

  group('badge with reason (AI-019)', () {
    testWidgets('shows an info affordance that is announced as '
        '"Why this was suggested"', (tester) async {
      final handle = tester.ensureSemantics();
      const why =
          'Chosen from your time-of-day patterns (06:00-09:00). '
          'This matches what we have learned so far: "anime".';
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.aiGenerated,
            reason: why,
          ),
        ),
      );
      expect(find.text('AI-generated'), findsOneWidget);
      expect(
        find.bySemanticsLabel(AiProvenanceBadge.reasonSemanticsLabel),
        findsOneWidget,
      );
      // The tooltip itself carries the full reason text for sighted users.
      expect(find.byTooltip(why), findsOneWidget);
      handle.dispose();
    });

    testWidgets('tapping the affordance surfaces the reason text',
        (tester) async {
      const why = 'Chosen because your chats keep coming back to "anime".';
      await tester.pumpWidget(
        host(
          const AiProvenanceBadge(
            source: MessageSource.aiGenerated,
            reason: why,
          ),
        ),
      );
      // Tooltip is tap-triggered for this affordance.
      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(why), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
