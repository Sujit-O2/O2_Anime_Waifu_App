// AI-013 — hardening tests for InboxCopilotService._parseAIResponse:
// malformed payloads must degrade to naive summaries, never crash or blank.

import 'package:anime_waifu/services/smart_features/inbox_copilot_service.dart';
import 'package:flutter_test/flutter_test.dart';

EmailSummary _email(String subject, String body) => EmailSummary(
  from: 'sender@example.com',
  subject: subject,
  rawBody: 'Subject: $subject\nBody: $body',
  timestamp: DateTime.now(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = InboxCopilotService();

  group('happy path still works', () {
    test('valid entries are applied by index', () {
      final emails = <EmailSummary>[
        _email('Standup notes', 'Daily sync summary.'),
        _email('Invoice due', 'Please pay the invoice.'),
      ];
      service.debugParseAIResponse(
        '''```json
{"emails": [
  {"index": 0, "summary": "Daily sync summary.", "sentiment": "positive",
   "actionItems": ["Reply to thread"], "suggestedReply": "Thanks!"},
  {"index": 1, "summary": "Invoice is due.", "sentiment": "urgent"}
]}
```''',
        emails,
      );
      expect(emails[0].summary, 'Daily sync summary.');
      expect(emails[0].sentiment, 'positive');
      expect(emails[0].actionItems, ['Reply to thread']);
      expect(emails[0].suggestedReply, 'Thanks!');
      expect(emails[1].summary, 'Invoice is due.');
      expect(emails[1].sentiment, 'urgent');
    });

    test('fenced and unfenced payloads parse identically', () {
      final a = <EmailSummary>[_email('A', 'Body A.')];
      final b = <EmailSummary>[_email('A', 'Body A.')];
      service.debugParseAIResponse(
        '{"emails": [{"index": 0, "summary": "Same summary."}]}',
        a,
      );
      service.debugParseAIResponse(
        '```json\n{"emails": [{"index": 0, "summary": "Same summary."}]}\n```',
        b,
      );
      expect(a[0].summary, b[0].summary);
    });
  });

  group('malformed payloads (AI-013 guard)', () {
    test('top-level JSON array → naive summaries, no crash', () {
      final emails = <EmailSummary>[_email('Q3 report', 'Quarterly results are in.')];
      service.debugParseAIResponse('[1, 2, 3]', emails);
      expect(emails[0].summary, contains('Quarterly results'));
      expect(emails[0].sentiment, 'neutral');
    });

    test('garbage (non-JSON) → naive line summaries, no crash', () {
      final emails = <EmailSummary>[_email('Ping', 'The server pinged twice.')];
      service.debugParseAIResponse('not json at all', emails);
      expect(emails[0].summary, 'not json at all');
    });

    test('"emails" is a Map, not a List → naive summaries, no crash', () {
      final emails = <EmailSummary>[_email('Draft', 'Ship the release notes.')];
      service.debugParseAIResponse(
        '{"emails": {"0": {"summary": "Should have been a list."}}}',
        emails,
      );
      expect(emails[0].summary, contains('Ship the release'));
    });

    test('missing "emails" key is a documented no-op (no change)', () {
      final emails = <EmailSummary>[_email('Draft', 'Notes pending.')];
      service.debugParseAIResponse('{"other": 1}', emails);
      expect(emails[0].summary, '');
    });

    test('non-Map entries are skipped without discarding the batch', () {
      final emails = <EmailSummary>[
        _email('One', 'First body.'),
        _email('Two', 'Second body.'),
      ];
      service.debugParseAIResponse(
        '{"emails": ["a stray string", 42, {"index": 1, "summary": "Recovered."}]}',
        emails,
      );
      expect(emails[0].summary, '');
      expect(emails[1].summary, 'Recovered.');
    });

    test('empty summary → naive summary from the email body (not blank)',
        () {
      final emails = <EmailSummary>[
        _email('Long one', 'Alright, this is the meaningful first line that we keep.'),
      ];
      service.debugParseAIResponse(
        '{"emails": [{"index": 0, "summary": ""}]}',
        emails,
      );
      expect(emails[0].summary, contains('meaningful first line'));
      expect(emails[0].sentiment, 'neutral');
    });

    test('non-String summary (int) → naive summary fallback for that item',
        () {
      final emails = <EmailSummary>[
        _email('Numbers', 'Invoice 42 needs review today.'),
      ];
      service.debugParseAIResponse(
        '{"emails": [{"index": 0, "summary": 42}]}',
        emails,
      );
      expect(emails[0].summary, contains('Invoice 42'));
    });

    test('non-String sentiment / suggestedReply no longer crash the batch',
        () {
      final emails = <EmailSummary>[
        _email('Types', 'Mixed type payloads happen.'),
      ];
      service.debugParseAIResponse(
        '''{"emails": [{"index": 0, "summary": "Okay.", "sentiment": 7,
           "suggestedReply": {"bad": true}, "actionItems": "not a list"}]}''',
        emails,
      );
      expect(emails[0].summary, 'Okay.');
    });

    test('out-of-range index entries are ignored', () {
      final emails = <EmailSummary>[_email('Solo', 'Only one email.')];
      service.debugParseAIResponse(
        '{"emails": [{"index": 9, "summary": "Bogus."}]}',
        emails,
      );
      expect(emails[0].summary, '');
    });
  });

  group('item cap (AI-013)', () {
    test('more than 50 AI entries: only the first 50 are applied', () {
      final emails = List<EmailSummary>.generate(
        55,
        (i) => _email('S$i', 'Body $i'),
      );
      final payload = List.generate(
        60,
        (i) => '{"index": $i, "summary": "AI summary $i"}',
      ).join(', ');
      service.debugParseAIResponse('{"emails": [$payload]}', emails);
      expect(emails[49].summary, 'AI summary 49');
      expect(emails[50].summary, '');
      expect(emails[54].summary, '');
    });
  });

  group('naive summary quality', () {
    test('long bodies are trimmed to ~140 chars', () {
      final longBody = 'x' * 300;
      final emails = <EmailSummary>[_email('Long', longBody)];
      service.debugParseAIResponse(
        '{"emails": [{"index": 0, "summary": null}]}',
        emails,
      );
      expect(emails[0].summary.length, 140);
      expect(emails[0].summary.endsWith('...'), isTrue);
    });

    test('body-only fallback message when nothing can be read', () {
      final emails = <EmailSummary>[
        EmailSummary(
          from: 'f',
          subject: 's',
          rawBody: '',
          timestamp: DateTime.now(),
        ),
      ];
      service.debugParseAIResponse(
        '{"emails": [{"index": 0, "summary": null}]}',
        emails,
      );
      expect(
        emails[0].summary,
        'No content could be read from this email.',
      );
    });
  });
}
