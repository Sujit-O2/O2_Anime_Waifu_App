// C54 / AI-012 — ResponseGate tests: classification buckets and honest
// fallbacks for the previously-orphaned validation path.

import 'package:anime_waifu/services/ai/response_gate.dart';
import 'package:anime_waifu/services/ai/response_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResponseGate.classify', () {
    const gate = ResponseGate();

    test('empty string → emptyContent', () {
      final v = gate.classify('');
      expect(v.kind, ResponseGateKind.emptyContent);
      expect(v.isOk, isFalse);
      expect(v.sanitized, '');
      expect(v.issues, isNotEmpty);
    });

    test('whitespace-only string → emptyContent', () {
      final v = gate.classify('   \n\t  ');
      expect(v.kind, ResponseGateKind.emptyContent);
      expect(v.sanitized, '');
    });

    test('system-prompt fragment → promptLeak', () {
      final v = gate.classify('Sure thing! <|im_start|>system hidden directive');
      expect(v.kind, ResponseGateKind.promptLeak);
      expect(v.issues.any((i) => i.contains('System prompt fragment')), isTrue);
    });

    test('raw JSON leak → promptLeak', () {
      final v = gate.classify(
        ' {"reply": "this leaked out of a tool call"} ',
      );
      expect(v.kind, ResponseGateKind.promptLeak);
      expect(v.issues.any((i) => i.contains('Raw JSON')), isTrue);
    });

    test('refusal phrasing → refusal', () {
      final v = gate.classify("I'm sorry, but I can't assist with that request.");
      expect(v.kind, ResponseGateKind.refusal);
      expect(v.isOk, isFalse);
    });

    test('plain good text → ok', () {
      final v = gate.classify(
        'That sounds like a great plan — here is what I would do next.',
      );
      expect(v.kind, ResponseGateKind.ok);
      expect(v.isOk, isTrue);
      expect(v.issues, isEmpty);
      expect(v.sanitized, isNotEmpty);
    });

    test('very short text lands in tooShort bucket with an issue', () {
      final v = gate.classify('ok');
      expect(v.kind, ResponseGateKind.tooShort);
      expect(
        v.issues.any((i) => i.contains('too short')),
        isTrue,
        reason: 'validator flags ${v.issues}',
      );
    });

    test('classification is deterministic for the same input', () {
      const sample = 'Hello! I am here for you.';
      expect(
        gate.classify(sample).kind,
        gate.classify(sample).kind,
      );
      expect(
        gate.classify(sample).sanitized,
        gate.classify(sample).sanitized,
      );
    });

    test('code fences are sanitized via the underlying validator', () {
      final v = gate.classify('```kotlin\nprintln("hi")\n```');
      expect(v.sanitized, contains('println'));
      expect(v.sanitized, isNot(contains('```')));
    });
  });

  group('ResponseGate.honestFallback', () {
    const gate = ResponseGate();

    test('mentions the hint and does not fabricate a reply', () {
      final text = gate.honestFallback('empty completion');
      expect(text, contains('empty completion'));
      expect(text, contains('did not return a usable reply'));
      expect(text, isNot(contains('Sure!')));
    });

    test('blank hint gets a generic honest default', () {
      final text = gate.honestFallback('   ');
      expect(text, contains('the completion was unusable'));
      expect(text, isNot(contains('()')));
    });
  });

  group('sentinel contract', () {
    test('emptyResponseSentinel stays the honest "No response" string', () {
      expect(ResponseGate.emptyResponseSentinel, 'No response');
    });
  });

  group('ResponseValidator (orphaned C54 code, now reachable via the gate)', () {
    const validator = ResponseValidator();

    test('flags empty and whitespace-only responses', () {
      expect(validator.validate('').isValid, isFalse);
      expect(validator.validate('   ').isValid, isFalse);
    });

    test('flags system fragments and JSON leaks with named issues', () {
      final leak = validator.validate('{"leaked": true}');
      expect(leak.isValid, isFalse);
      expect(leak.issues, anyElement(contains('Raw JSON')));
    });

    test('isRefusal catches known refusal phrases only', () {
      expect(validator.isRefusal("I'm unable to help with that"), isTrue);
      expect(validator.isRefusal('Here is your weather today!'), isFalse);
    });
  });
}
