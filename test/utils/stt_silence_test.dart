import 'package:anime_waifu/utils/stt.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpeechService silence & duplicate guard', () {
    test('enforces a maximum 3 second silence duration', () {
      expect(SpeechService.silencePauseDuration, const Duration(seconds: 3));
    });

    test('3-second silence submits recognized partial speech even if plugin omits finalResult', () {
      fakeAsync((async) {
        final service = SpeechService()
          ..onStopPluginOverride = () async {};
        final finals = <String>[];
        final statuses = <String>[];
        service.onResult = (text, isFinal) {
          if (isFinal) finals.add(text);
        };
        service.onStatus = statuses.add;

        service.beginTestListeningSession();
        service.handlePluginResultForTest('Hello', finalResult: false);
        async.elapse(const Duration(seconds: 2));
        expect(finals, isEmpty);

        // User continues speaking -> silence timer resets.
        service.handlePluginResultForTest('Hello Zero Two', finalResult: false);
        async.elapse(const Duration(milliseconds: 2950));
        expect(finals, isEmpty);

        // Exceeding 3s silence after the last partial finalizes automatically.
        async.elapse(const Duration(milliseconds: 150));
        async.flushMicrotasks();

        expect(finals, <String>['Hello Zero Two']);
        expect(statuses, contains('done'));
      });
    });

    test('duplicate final results inside duplicate window are dropped', () {
      fakeAsync((async) {
        final service = SpeechService()
          ..onStopPluginOverride = () async {};
        final finals = <String>[];
        service.onResult = (text, isFinal) {
          if (isFinal) finals.add(text);
        };

        service.beginTestListeningSession();
        service.handlePluginResultForTest('good morning', finalResult: true);

        // Plugin starts new session and replays the same phrase within 2s.
        service.beginTestListeningSession();
        async.elapse(const Duration(milliseconds: 500));
        service.handlePluginResultForTest('good morning', finalResult: true);

        expect(finals, <String>['good morning']);
      });
    });

    test('cancel discards buffered partial text without submitting', () async {
      final service = SpeechService()..onStopPluginOverride = () async {};
      final finals = <String>[];
      service.onResult = (text, isFinal) {
        if (isFinal) finals.add(text);
      };

      service.beginTestListeningSession();
      service.handlePluginResultForTest('partial noise', finalResult: false);
      await service.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(finals, isEmpty);
      expect(service.listening, isFalse);
    });
  });
}
