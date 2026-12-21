import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CallMonitorReplyPromptBuilder', () {
    test('fallback speaks as the wife and asks the caller what happened', () {
      final template = CallMonitorService.replyTemplates.first;
      final message = CallMonitorReplyPromptBuilder.fallback(
        ownerName: 'Sujit',
        companionName: 'Zero Two',
        template: template,
      );

      expect(message, contains("Hi, this is Zero Two, Sujit's wife"));
      expect(message, contains('Sujit missed your call'));
      expect(message, contains('Did you need something from Sujit?'));
      expect(message, isNot(contains('Is Sujit okay')));
      expect(message, contains(template.emojiPreview));
      expect(message.toLowerCase(), isNot(contains('waifu')));
    });

    test('all 12 templates provide distinct visual and wording guidance', () {
      const templates = CallMonitorService.replyTemplates;
      expect(templates, hasLength(12));
      expect(templates.map((template) => template.id).toSet(), hasLength(12));

      for (final template in templates) {
        expect(template.title, isNotEmpty);
        expect(template.instruction, isNotEmpty);
        expect(template.colorValue, isNot(0));
      }
      expect(
        templates.map((template) => template.colorValue).toSet().length,
        12,
      );
    });

    test('AI prompt speaks as the wife and asks the caller what happened', () {
      final template = CallMonitorService.replyTemplates.first;
      final system = CallMonitorReplyPromptBuilder.systemPrompt(
        ownerName: 'Sujit',
        ownerGender: 'male',
        companionName: 'Zero Two',
        style: 'casual',
      );
      final user = CallMonitorReplyPromptBuilder.userPrompt(
        ownerName: 'Sujit',
        ownerGender: 'male',
        companionName: 'Zero Two',
        callerName: 'Maya',
        number: '12345',
        template: template,
      );

      expect(system, contains("You are Zero Two, Sujit's wife"));
      expect(system, contains("Introduce yourself as Zero Two (Sujit's wife)"));
      expect(system, contains('ask if they needed something from Sujit or what happened'));
      expect(system, contains('Do not ask whether Sujit is okay'));
      expect(system, contains('use he/him pronouns'));
      expect(user, contains("Write as Zero Two, Sujit's wife"));
      expect(user, contains('The caller is Maya'));
      expect(user, contains('kindly ask what happened or if they needed something from Sujit'));
      expect(user, contains('Do not ask if Sujit is okay'));
      expect(user, contains('use he/him pronouns'));
      expect(user, contains(template.title));
      expect(user, contains('fresh, natural, cute version each time'));
    });

    test(
      'generated reply validator accepts intended wording and rejects leaks',
      () {
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            "Hi, I'm Zero Two, Sujit's wife. Sujit missed your call. What happened? Is there anything you need? 💗",
            ownerName: 'Sujit',
          ),
          isTrue,
        );
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            "Hi, I'm Zero Two, Sujit's wife. Sujit missed your call. Is Sujit okay? 💗",
            ownerName: 'Sujit',
          ),
          isFalse,
        );
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            "Hi, I'm the phone owner's assistant. Is the phone owner okay?",
            ownerName: 'Sujit',
          ),
          isFalse,
        );
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            "Hi, I'm Sujit's waifu AI. Is everything okay?",
            ownerName: 'Sujit',
          ),
          isFalse,
        );
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            "Hi, I'm Sujit's assistant. Is everything okay?",
            ownerName: 'Sujit',
          ),
          isFalse,
        );
        expect(
          CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            'Sujit missed your call. I will call you soon.',
            ownerName: 'Sujit',
          ),
          isFalse,
        );
      },
    );
  });

  group('SmsTrackingStatus', () {
    test('parses SMS to MMS fallback stages', () {
      final tracking = SmsTrackingStatus.fromMap({
        'requestId': 44,
        'number': '12345',
        'status': 'mms_sent',
        'transportStage': 'mms',
        'smsAccepted': false,
        'mmsAccepted': true,
        'totalParts': 1,
        'sentParts': 0,
        'sendFailedParts': 1,
      });

      expect(tracking.transportStage, 'mms');
      expect(tracking.smsAccepted, isFalse);
      expect(tracking.mmsAccepted, isTrue);
      expect(tracking.displayStatus, contains('MMS accepted'));
    });

    test('describes each fallback progress and terminal state', () {
      const expected = <String, String>{
        'mms_sending': 'sending the styled MMS card',
        'both_sending': 'Retrying SMS and MMS',
        'both_accepted': 'send was accepted',
        'all_methods_failed': 'SMS and MMS attempts failed',
      };
      var requestId = 50;
      for (final entry in expected.entries) {
        final tracking = SmsTrackingStatus.fromMap({
          'requestId': requestId++,
          'status': entry.key,
          'transportStage': entry.key.startsWith('mms') ? 'mms' : 'both',
        });
        expect(tracking.displayStatus, contains(entry.value));
      }
    });

    test('old tracking records remain readable', () {
      final tracking = SmsTrackingStatus.fromMap({
        'requestId': 45,
        'status': 'sending',
      });

      expect(tracking.transportStage, 'sms');
      expect(tracking.smsAccepted, isFalse);
      expect(tracking.mmsAccepted, isFalse);
    });
  });
}
