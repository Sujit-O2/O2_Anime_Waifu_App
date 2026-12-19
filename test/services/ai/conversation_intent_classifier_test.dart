import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai/conversation_intent_classifier.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/app_registry_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final registry = AppRegistryService.instance;
  final classifier = ConversationIntentClassifier.instance;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrefsCache.ensureInitialized();
  });

  setUp(() {
    registry.clearPendingClarification();
    registry.setInstalledAppsForTesting(<InstalledApp>[
      const InstalledApp(packageName: 'com.whatsapp', name: 'WhatsApp'),
      const InstalledApp(packageName: 'com.vscodium', name: 'VSCodium'),
      const InstalledApp(packageName: 'com.android.chrome', name: 'Chrome'),
    ]);
  });

  test('conversational questions never produce device actions', () async {
    const examples = <String>[
      'Who is your daddy?',
      'Who created you?',
      'Are you angry with me?',
      'Do you love me?',
      'What are you doing?',
      'Can you tell me something interesting?',
    ];
    for (final text in examples) {
      final intent = await classifier.classify(text);
      expect(intent.hasAction, isFalse, reason: text);
      expect(intent.isConversation, isTrue, reason: text);
      expect(intent.shouldBypassShortcuts, isTrue, reason: text);
    }
  });

  test('explicit polite commands still launch apps', () async {
    final intent = await classifier.classify('Can you open WhatsApp?');
    expect(intent.category, IntentCategory.appLaunch);
    expect(intent.appQuery, 'whatsapp');
    expect(intent.action, 'Action: OPEN_APP\nApp: WhatsApp');
  });

  test('complete email command becomes a structured send action', () async {
    final intent = await classifier.classify(
      'Send email to test@example.com saying Hello ALL',
    );

    expect(intent.category, IntentCategory.deviceControl);
    expect(
      intent.action,
      startsWith('Action: SEND_MAIL\nMail: test@example.com'),
    );
    expect(intent.action, contains('Body: Hello ALL'));
    expect(intent.clarification, isNull);
  });

  test('send me a mail uses the signed-in profile email', () async {
    await PrefsCache.instance.setString(
      'user_profile_email',
      'owner@example.com',
    );
    await UserProfileService.instance.load();

    final intent = await classifier.classify(
      'Send me a mail saying I will be late today',
    );

    expect(intent.category, IntentCategory.deviceControl);
    expect(
      intent.action,
      startsWith('Action: SEND_MAIL\nMail: owner@example.com'),
    );
    expect(intent.action, contains('Body: I will be late today'));
  });

  test(
    'email to all recipients asks for one address instead of guessing',
    () async {
      final intent = await classifier.classify(
        'Send email to all contacts saying Hello',
      );

      expect(intent.hasAction, isFalse);
      expect(intent.clarification, contains('one recipient at a time'));
      expect(intent.clarification, contains('one email address'));
    },
  );

  test('email missing a body asks what to write', () async {
    final intent = await classifier.classify('Send email to test@example.com');

    expect(intent.hasAction, isFalse);
    expect(intent.clarification, 'What should I write in the email?');
  });

  test('typo and alias resolve to an installed app', () async {
    final typo = await classifier.classify('opne vscode');
    expect(typo.category, IntentCategory.appLaunch);
    expect(typo.action, contains('App: VSCodium'));

    final alias = await classifier.classify('open code');
    expect(alias.action, contains('App: VSCodium'));
  });

  test('ambiguous app matches ask for clarification', () async {
    registry.setInstalledAppsForTesting(<InstalledApp>[
      const InstalledApp(
        packageName: 'com.example.hypercode',
        name: 'Hyper Code',
      ),
      const InstalledApp(
        packageName: 'com.example.megacode',
        name: 'Mega Code',
      ),
    ]);
    final first = await classifier.classify('open code');
    expect(first.hasAction, isFalse);
    expect(first.clarification, contains('Which one should I open'));

    final answer = await classifier.classify(
      'Hyper Code',
      lastAssistantMessage: first.clarification,
    );
    expect(answer.hasAction, isTrue);
    expect(answer.action, contains('App: Hyper Code'));
  });

  test(
    'failed clarification asks again instead of launching nonsense',
    () async {
      registry.setInstalledAppsForTesting(<InstalledApp>[
        const InstalledApp(
          packageName: 'com.example.hypercode',
          name: 'Hyper Code',
        ),
        const InstalledApp(
          packageName: 'com.example.megacode',
          name: 'Mega Code',
        ),
      ]);
      final first = await classifier.classify('open code');
      final second = await classifier.classify(
        'banana',
        lastAssistantMessage: first.clarification,
      );
      expect(second.hasAction, isFalse);
      expect(second.clarification, contains('could not find'));
    },
  );

  test('normalizer accepts question-shaped explicit commands', () {
    expect(
      VoiceCommandNormalizer.normalize('can you open whatsapp?'),
      contains('App: WhatsApp'),
    );
    expect(VoiceCommandNormalizer.normalize('who is your daddy?'), isNull);
  });
}
