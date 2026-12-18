import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Generated phrasing matrix: every rule is checked against tens of thousands
/// of sentence shapes (politeness prefixes, verb synonyms, suffixes,
/// punctuation, casing). The invariant is "never the wrong rule": a phrasing
/// may fall through to the LLM (null), but it must never detect an action
/// different from the rule's canonical form, and conversational text must
/// never trigger an action at all.
const List<String> _prefixes = [
  '',
  'please ',
  'hey ',
  'ok ',
  'okay ',
  'can you ',
  'could you ',
  'would you ',
  'will you ',
  'hey please ',
  'ok please ',
  'can you please ',
  'could you please ',
  'hey can you please ',
  'ok can you please ',
  'i want you to ',
  'i need you to ',
  'yo ',
  'oi ',
  'darling ',
  'babe ',
  'listen ',
  'quick ',
  'pls ',
];

const List<String> _punctuations = ['', '!', '.', '?'];
const List<String> _suffixes = ['', ' please', ' now'];

/// Verb synonyms that keep the same intent.
const Map<String, List<String>> _verbSynonyms = {
  'open': ['open', 'launch', 'start', 'run', 'open up'],
  'play': ['play', 'put on'],
  'set': ['set', 'start'],
  'call': ['call', 'dial'],
  'turn on': ['turn on', 'switch on', 'enable'],
  'turn off': ['turn off', 'switch off', 'disable'],
  'check': ['check', 'show'],
};

const List<String> _commandBases = [
  'open youtube',
  'open whatsapp',
  'call mom',
  'dial 9876543210',
  'google how to cook rice',
  'search for anime news',
  'navigate to railway station',
  'directions to coffee shop',
  'set alarm for 7 am',
  'set timer for 5 minutes',
  'turn on flashlight',
  'turn off flashlight',
  'set volume to 50',
  'play shape of you',
  'pause music',
  'next song',
  'previous song',
  'weather in mumbai',
  'remind me to drink water',
  'open calendar',
  'check wifi',
  'turn on do not disturb',
  'turn off do not disturb',
  'send email to bob@example.com saying hi',
  'whatsapp rahul hello',
  'whatsapp rahul saying hi',
  'send hi to rahul on whatsapp',
  'send this in whatsapp',
  'play lofi on youtube',
  'translate hello to spanish',
  'summarize chat',
  'good morning',
  'good night',
  'battery level',
  'news headlines',
  'read the news',
  'open my calendar',
  'wifi status',
  // Every utterance used by the live AI probe (tool/rule_ai_probe.dart), so
  // the offline matrix covers all probed cases too.
  'send me a mail saying I will be late today',
  'mail bob@example.com about the party',
  'email this to boss@example.com body: project is done',
  'sned me a mail saying hi',
  'launch the whatsapp app',
  'open ytbe',
  'opne youtube',
  'search the internet for best anime 2026',
  'open the website example.com',
  'go to https://github.com',
  'navigate to Bhubaneswar railway station',
  'directions to nearest coffee shop',
  'set an alarm for 7:30 am',
  'wake me up at 6',
  'timer 10 minutes',
  'share this text: hello world',
  'share hello world',
  'translate good morning to Japanese',
  'translate thank you into Spanish',
  'start a pomodoro for 25 minutes',
  'start focus session',
  'show my calendar',
  'turn on the flashlight',
  'torch on',
  'turn off the flashlight',
  'torch off',
  'how much battery do I have',
  'battery percentage',
  'volume 30 percent',
  'am I connected to wifi',
  'check my internet connection',
  'play Shape of You on Spotify',
  'play some lofi',
  'pause the music',
  'stop the song',
  'skip this track',
  'previous track',
  'go back a song',
  "what's the weather in Mumbai",
  'is it going to rain today',
  'remind me to drink water in 30 minutes',
  'set a reminder for my meeting at 5',
  'remember that my favorite color is blue',
  'save this: my birthday is May 5',
  'what do you remember about me',
  'recall my favorite color',
  'give me my daily summary',
  'brief me on today',
  'play lofi beats on youtube',
  'youtube mr beast latest video',
  'send a whatsapp message to 919999999999 saying hello',
  'enable dnd',
  'disable dnd',
  'add a calendar event meeting tomorrow at 5 pm',
  'create event dentist appointment friday 10am',
  'top news headlines',
  "what's in the news",
  'I am feeling happy today, log my mood',
  'track my mood: stressed',
  'give me a motivational quote',
  'quote of the day',
  "what's in my clipboard",
  'read clipboard',
  'summarize our chat',
  'recap this conversation',
  'export this chat',
  'save our chat to a file',
  'read my notifications',
  'any new notifications',
  'read my recent sms',
  'check my messages',
  'look up contact Rahul',
  "find Rahul's number",
  'good morning routine',
  'start my morning routine',
  'night routine',
  'end of day summary',
];

const List<String> _conversationBases = [
  'who are you',
  'hello',
  'i love you',
  'tell me a joke',
  'how are you',
  'what is your name',
  'play with me',
  'call me darling',
  'hoo who ware yu',
  'wat u doin',
  // Conversation utterances from the live AI probe.
  'who is this',
  'what are you',
  'who r u',
];

/// Natural chat lines that must never trigger a device action, even when
/// they contain command words. These are the false-positive traps.
const List<String> _conversationCorpus = [
  'open your heart to me',
  'open up about your day',
  'i opened up to you yesterday',
  'you opened my eyes',
  'call me yours',
  'you can call me darling',
  'call it a day',
  'call me later tonight',
  'play with me tonight',
  "let's play a game",
  'play nice with me',
  'i want to play with you',
  'search your feelings',
  'i searched for you everywhere',
  'you are my google',
  'navigate my feelings',
  'you take me places',
  'set my heart on fire',
  'you set me off sometimes',
  'time is running out',
  "you're the weather of my heart",
  'my battery is low because of you',
  'you light up my life',
  'turn it up darling',
  'you play my heart like a song',
  'i have news for you',
  'remind me of your smile',
  'you are my calendar of joy',
  'the wifi of my soul is weak',
  'i am in do not disturb mode',
  'good morning darling',
  'good night darling',
  'summarize your feelings for me',
  'you translate to happiness',
  'i love you so much',
  'tell me a story',
  'sing for me',
  'dance for me',
  'you are so cute',
  'kiss me',
  'hug me tight',
  'i miss you',
  'do you dream',
  'what do you eat',
  'you look beautiful today',
  'i am feeling lonely',
  'stay with me forever',
  'you are mine',
  'be my girlfriend',
  'say something sweet',
  'hold my hand',
];

String? _actionName(String? action) {
  if (action == null) return null;
  return RegExp(r'Action:\s*([A-Z][A-Z0-9_]*)').firstMatch(action)?.group(1);
}

/// Canonical base plus verb-synonym rewrites ("open youtube" → "launch youtube").
List<String> _baseVariants(String base) {
  for (final entry in _verbSynonyms.entries) {
    final verb = entry.key;
    if (base == verb || base.startsWith('$verb ')) {
      final rest = base.substring(verb.length);
      return entry.value.map((v) => '$v$rest').toList();
    }
  }
  return [base];
}

Iterable<String> _decorated(String base, {bool commandPrefixes = true}) sync* {
  for (final prefix in commandPrefixes ? _prefixes : const ['']) {
    for (final suffix in commandPrefixes ? _suffixes : const ['']) {
      for (final punct in _punctuations) {
        final text = '$prefix$base$suffix$punct';
        yield text;
        yield text[0].toUpperCase() + text.substring(1);
      }
    }
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrefsCache.ensureInitialized();
  });

  test('command phrasing matrix never detects the wrong rule', () {
    var total = 0;
    var fastPathed = 0;
    final failures = <String>[];
    final perRule = <String, List<int>>{};

    for (final canonical in _commandBases) {
      final expected = _actionName(VoiceCommandNormalizer.normalize(canonical));
      var baseTotal = 0;
      var baseFast = 0;
      for (final base in _baseVariants(canonical)) {
        for (final text in _decorated(base)) {
          final action = _actionName(VoiceCommandNormalizer.normalize(text));
          baseTotal++;
          total++;
          if (action != null) {
            baseFast++;
            fastPathed++;
          }
          if (expected == null && action != null) {
            failures.add(
              '"$text" → $action (canonical "$canonical" detects nothing)',
            );
          } else if (expected != null && action != null && action != expected) {
            failures.add('"$text" → $action (expected $expected)');
          }
        }
      }
      final counts = perRule[expected ?? 'LLM-only'] ?? [0, 0];
      perRule[expected ?? 'LLM-only'] = [
        counts[0] + baseFast,
        counts[1] + baseTotal,
      ];
    }

    final rows = StringBuffer()
      ..writeln('| Rule | Fast-pathed | Cases |')
      ..writeln('|------|-------------|-------|');
    for (final entry in perRule.entries) {
      rows.writeln('| ${entry.key} | ${entry.value[0]} | ${entry.value[1]} |');
    }

    // ignore: avoid_print
    print('[matrix] total: $total cases, $fastPathed fast-pathed, '
        '${failures.length} inconsistent');
    // ignore: avoid_print
    print(rows);
    expect(total, greaterThanOrEqualTo(30000));
    expect(failures, isEmpty, reason: failures.take(25).join('\n'));
  });

  test('conversational phrasing matrix never triggers a rule', () {
    var total = 0;
    for (final base in _conversationBases) {
      for (final text in _decorated(base, commandPrefixes: false)) {
        total++;
        final action = VoiceCommandNormalizer.normalize(text);
        expect(action, isNull, reason: '"$text" → $action');
      }
    }
    // ignore: avoid_print
    print('[matrix] conversation: $total cases, all silent');
  });

  test('chat corpus with command words never triggers a rule', () {
    final triggered = <String>[];
    for (final text in _conversationCorpus) {
      final action = VoiceCommandNormalizer.normalize(text);
      if (action != null) triggered.add('"$text" → $action');
    }
    // ignore: avoid_print
    print('[matrix] chat corpus: ${_conversationCorpus.length} lines, '
        '${triggered.length} triggered');
    expect(triggered, isEmpty, reason: triggered.join('\n'));
  });
}
