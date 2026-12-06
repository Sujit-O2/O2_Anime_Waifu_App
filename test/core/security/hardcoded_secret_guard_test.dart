// Guard: real API keys / personal emails must never be committed in lib/.
//
// Regression test for the removed `ApiConfig.fallbackApiKey` hardcode
// (10 Groq keys) and hardcoded personal Gmail addresses. Keys belong in
// --dart-define (dart_defines.json, gitignored) or the in-app Dev Config
// secure-storage override — never as string literals in source, because
// const strings are compiled into the release binary and extractable.
//
// Thresholds are deliberately long so detector regexes, placeholders
// (`gsk_xxx...`), and short test fixtures do not false-positive.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hardcoded secret guard (lib/)', () {
    final libDir = Directory('lib');

    List<File> dartFiles() => libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    // Real-looking provider keys: full-length tokens only.
    final forbidden = <String, RegExp>{
      'Groq API key': RegExp(r'gsk_[A-Za-z0-9_\-]{40,}'),
      'OpenAI-style key': RegExp(r'sk-[A-Za-z0-9_\-]{40,}'),
      'Google API key': RegExp(r'AIza[0-9A-Za-z_\-]{35}'),
      'Brevo SMTP key': RegExp(r'xkeysib-[A-Za-z0-9_\-]{30,}'),
      'Resend API key': RegExp(r're_[A-Za-z0-9_\-]{24,}'),
    };

    test('no real-looking API keys in lib/', () {
      final violations = <String>[];
      for (final file in dartFiles()) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          for (final entry in forbidden.entries) {
            if (entry.value.hasMatch(lines[i])) {
              violations.add('${file.path}:${i + 1} (${entry.key})');
            }
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'Hardcoded API key(s) found — move them to '
            '--dart-define (dart_defines.json) instead:\n'
            '${violations.join('\n')}',
      );
    });

    test('no personal @gmail.com addresses in lib/', () {
      final violations = <String>[];
      final gmail = RegExp(r'[A-Za-z0-9._%+\-]+@gmail\.com');
      for (final file in dartFiles()) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (gmail.hasMatch(lines[i])) {
            violations.add('${file.path}:${i + 1}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'Hardcoded Gmail address(es) found — use the SENDER_EMAIL '
            'dart-define / Dev Config override instead:\n'
            '${violations.join('\n')}',
      );
    });
  });
}
