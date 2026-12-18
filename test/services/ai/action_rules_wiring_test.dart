import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/integrations/open_app_service.dart';

/// Rule wiring regression net.
///
/// The SEND_MAIL bug: [OpenAppService.handleSendMailAction] existed, but the
/// persona prompt never told the model to emit `Action: SEND_MAIL`, so the
/// rule could never fire. These tests keep every advertised action and every
/// dispatcher in sync, in BOTH directions, and name the broken rule on
/// failure.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final promptSource = File('lib/core/providers/persona_provider.dart');
  final handlerSource = File('lib/services/integrations/open_app_service.dart');

  /// `Action: NAME` entries advertised to the model in the rules block.
  Set<String> advertisedActions(String source) {
    final start = source.indexOf('(Important) Rules:');
    final end = source.indexOf('Keep all rules, instructions');
    expect(
      start,
      greaterThan(-1),
      reason: 'Rules block must exist in the persona prompt',
    );
    expect(end, greaterThan(start), reason: 'Rules block must be bounded');
    final rules = source.substring(start, end);
    return RegExp(r'Action\s*:\s*([A-Z][A-Z0-9_]*)')
        .allMatches(rules)
        .map((m) => m.group(1)!)
        .toSet();
  }

  /// Action names with a dedicated `_actionPattern('NAME')` dispatcher.
  Set<String> dispatchedActions(String source) {
    return RegExp(r"_actionPattern\('([A-Z_]+)'\)")
        .allMatches(source)
        .map((m) => m.group(1)!)
        .toSet();
  }

  group('action rule wiring', () {
    test(
      'every advertised action has a dispatcher',
      () {
        final advertised = advertisedActions(promptSource.readAsStringSync());
        final dispatched = dispatchedActions(handlerSource.readAsStringSync());
        // OPEN_APP is dispatched through the dedicated open-app regex.
        final hasOpenApp = RegExp(
          r'open\s*\[\\s_-\]\*app',
        ).hasMatch(handlerSource.readAsStringSync());

        final missing = advertised
            .where((a) => !dispatched.contains(a))
            .where((a) => !(a == 'OPEN_APP' && hasOpenApp))
            .toList()
          ..sort();
        expect(
          missing,
          isEmpty,
          reason:
              'These actions are advertised to the model but have no handler: '
              '${missing.join(', ')}',
        );
      },
    );

    test(
      'every dispatcher is advertised to the model',
      () {
        final advertised = advertisedActions(promptSource.readAsStringSync());
        final dispatched = dispatchedActions(handlerSource.readAsStringSync());

        final unadvertised = dispatched
            .where((a) => !advertised.contains(a))
            .toList()
          ..sort();
        expect(
          unadvertised,
          isEmpty,
          reason:
              'These handlers exist but the model is never told to emit them: '
              '${unadvertised.join(', ')}',
        );
      },
    );

    test('mail rule advertises the exact Action line the dispatcher needs',
        () {
      final source = promptSource.readAsStringSync();
      final start = source.indexOf('If asked to send mail');
      expect(start, greaterThan(-1), reason: 'Mail rule must exist');
      final rule = source.substring(start, start + 400);
      expect(rule, contains('Action: SEND_MAIL'));
      expect(rule, contains('Mail:'));
      expect(rule, contains('Body:'));
    });

    test('mail dispatcher is reachable from the voice/typed fast path', () {
      final chat = File('lib/screens/chat/chat_home_page.dart').readAsStringSync();
      final start = chat.indexOf('Future<void> _handleVoiceFastPath');
      final end = chat.indexOf('void _resetInputLock()');
      expect(start, greaterThan(-1));
      expect(end, greaterThan(start));
      final fastPath = chat.substring(start, end);
      expect(
        fastPath,
        contains('handleSendMailAction'),
        reason: 'Action: SEND_MAIL from the normalizer must dispatch here',
      );
    });
  });

  group('handleSendMailAction dispatch', () {
    test('ignores plain conversation', () async {
      final result =
          await OpenAppService.handleSendMailAction('You look cute today~');
      expect(result, isNull);
    });

    test('asks for a recipient when Mail is missing', () async {
      final result = await OpenAppService.handleSendMailAction(
        'Action: SEND_MAIL\nSubject: Hi\nBody: hello',
      );
      expect(result?.assistantMessage, contains('send that to'));
    });

    test('asks for a body when Body is missing', () async {
      final result = await OpenAppService.handleSendMailAction(
        'Action: SEND_MAIL\nMail: test@example.com\nSubject: Hi',
      );
      expect(result?.assistantMessage, contains('What should I write'));
    });

    test('tolerates a reply without the Action line but with Mail+Body',
        () async {
      // Invalid address keeps this offline: it stops at validation and never
      // reaches a provider or the outbox.
      final result = await OpenAppService.handleSendMailAction(
        'Mail: not-an-email\nSubject: Hi\nBody: hello',
      );
      expect(result, isNotNull);
      expect(result?.assistantMessage.toLowerCase(), contains('invalid'));
    });

    test('does not trigger on unrelated Mail-like lines alone', () async {
      final result = await OpenAppService.handleSendMailAction(
        'Mail: not-an-email\nSubject: Hi',
      );
      expect(result, isNull);
    });
  });
}
