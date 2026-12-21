import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:anime_waifu/services/launcher/app_registry_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';

enum IntentCategory {
  generalConversation('GENERAL_CONVERSATION'),
  questionAnswering('QUESTION_ANSWERING'),
  appLaunch('APP_LAUNCH'),
  appSearch('APP_SEARCH'),
  deviceControl('DEVICE_CONTROL'),
  navigation('NAVIGATION'),
  voiceInteraction('VOICE_INTERACTION'),
  characterInteraction('CHARACTER_INTERACTION'),
  reminder('REMINDER'),
  settings('SETTINGS'),
  unknown('UNKNOWN');

  final String code;

  const IntentCategory(this.code);
}

class ClassifiedIntent {
  final IntentCategory category;
  final double confidence;
  final String normalizedText;
  final String? action;
  final String? clarification;
  final String? appQuery;

  const ClassifiedIntent({
    required this.category,
    required this.confidence,
    required this.normalizedText,
    this.action,
    this.clarification,
    this.appQuery,
  });

  bool get shouldBypassShortcuts => confidence >= 0.65;

  bool get hasAction => action != null && action!.isNotEmpty;

  bool get isConversation =>
      category == IntentCategory.generalConversation ||
      category == IntentCategory.questionAnswering ||
      category == IntentCategory.characterInteraction;
}

class ConversationIntentClassifier {
  ConversationIntentClassifier._();

  static final ConversationIntentClassifier instance =
      ConversationIntentClassifier._();

  static final RegExp _openCommand = RegExp(
    r'^(?:(?:hey|ok|okay)\s+)?(?:please\s+)?'
    r'(?:(?:(?:can|could|would|will)\s+you)|(?:i\s+(?:want|need)\s+you\s+to))?\s*'
    r'(?:please\s+)?(?:open\s+up|open|launch|start|run)\s+'
    r'(?:the\s+)?(?:app\s+)?(.+)$',
    caseSensitive: false,
  );

  static final RegExp _sendMailCommand = RegExp(
    r'^(?:(?:hey|ok|okay)\s+)?(?:(?:can|could|would|will)\s+you\s+)?'
    r'(?:please\s+)?(?:send\s+(?:me\s+)?(?:an?\s+)?(?:e[\s-]?mail|mail|makle|mial|maile|emial)\b|'
    r'(?:e[\s-]?mail|mail|makle|mial|maile|emial)\s+(?:to|me)\b)',
    caseSensitive: false,
  );

  static final RegExp _emailAddress = RegExp(
    r'\b[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}\b',
  );

  static final RegExp _appSearchCommand = RegExp(
    r'^(?:find|search|look\s+for|do\s+you\s+have|is\s+there|which|what)\s+'
    r'(?:an?\s+)?(?:installed\s+)?(?:app|application)s?'
    r'(?:\s+(?:called|named|for)\s+)?(.*)$',
    caseSensitive: false,
  );

  static final RegExp _voiceCommand = RegExp(
    r'^(?:start|stop|pause|resume)\s+(?:listening|voice|speech|mic)\b|'
    r'^(?:read\s+that\s+out|say\s+that\s+again|repeat\s+that|speak\s+this)\b',
    caseSensitive: false,
  );

  static final RegExp _reminderCommand = RegExp(
    r'^(?:remind\s+me|set\s+(?:me\s+)?(?:a\s+)?reminder|'
    r'don.t\s+let\s+me\s+forget)\b',
    caseSensitive: false,
  );

  static final RegExp _navigationCommand = RegExp(
    r'^(?:(?:can|could|would|will)\s+you\s+)?(?:please\s+)?'
    r'(?:navigate|directions|show\s+directions|take\s+me|go)\s+to\b|'
    r'^open\s+maps\s+for\b',
    caseSensitive: false,
  );

  static final RegExp _settingsCommand = RegExp(
    r'^(?:(?:can|could|would|will)\s+you\s+)?(?:please\s+)?'
    r'(?:turn|switch|enable|disable|mute|unmute|maximize|minimize|set|change)\s+'
    r'(?:on\s+|off\s+|up\s+|down\s+)?'
    r'(?:wifi|bluetooth|dnd|do\s+not\s+disturb|volume|brightness|flashlight|torch|airplane)\b',
    caseSensitive: false,
  );

  static final RegExp _deviceCommand = RegExp(
    r'^(?:(?:can|could|would|will)\s+you\s+)?(?:please\s+)?'
    r'(?:set|start|play|pause|stop|skip|next|previous|call|dial|text|send|check|open)\s+'
    r'(?:an?\s+)?(?:alarm|timer|music|song|track|flashlight|torch|battery|wifi|volume|camera)\b',
    caseSensitive: false,
  );

  static final List<String> _commandVerbs = <String>[
    'open',
    'launch',
    'start',
    'run',
    'close',
    'turn',
    'switch',
    'set',
    'play',
    'pause',
    'stop',
    'call',
    'dial',
    'navigate',
    'directions',
    'take',
    'remind',
    'translate',
    'send',
    'search',
    'google',
    'check',
    'mute',
    'enable',
    'disable',
    'find',
    'look',
  ];

  Future<ClassifiedIntent> classify(
    String text, {
    String? lastAssistantMessage,
  }) async {
    final normalized = _normalize(text);
    if (normalized.isEmpty) {
      return ClassifiedIntent(
        category: IntentCategory.unknown,
        confidence: 0,
        normalizedText: normalized,
      );
    }

    final conversational = _classifyConversation(normalized);
    if (conversational != null) return conversational;

    if ((AppRegistryService.instance.hasPendingClarification ||
            _isClarificationPrompt(lastAssistantMessage)) &&
        normalized.length <= 40 &&
        !_hasExplicitCommand(normalized)) {
      final result = await AppRegistryService.instance.resolveClarification(
        normalized,
      );
      return _fromAppResolution(
        result,
        normalized,
        normalized,
        confidence: 0.9,
      );
    }

    final commandText = _correctVerb(normalized);
    final openMatch = _openCommand.firstMatch(commandText);
    if (openMatch != null) {
      AppRegistryService.instance.clearPendingClarification();
      final query = _cleanAppQuery(openMatch.group(1) ?? '');
      if (query.isNotEmpty && query.length <= 80) {
        final result = await AppRegistryService.instance.resolve(query);
        if (result.status == AppResolutionStatus.notFound) {
          // Registry missed (e.g. "whats apps", empty installed-apps list).
          // Fall back to the deterministic normalizer's known-app mapping
          // so "open WhatsApp" still executes instead of clarifying forever.
          final action =
              VoiceCommandNormalizer.normalize(text) ??
              VoiceCommandNormalizer.normalize(normalized);
          if (action != null && action.startsWith('Action: OPEN_APP')) {
            return ClassifiedIntent(
              category: IntentCategory.appLaunch,
              confidence: 0.9,
              normalizedText: normalized,
              appQuery: query,
              action: action,
            );
          }
        }
        return _fromAppResolution(result, normalized, query, confidence: 0.95);
      }
    }

    if (_sendMailCommand.hasMatch(normalized)) {
      final action =
          VoiceCommandNormalizer.normalize(text) ??
          VoiceCommandNormalizer.normalize(normalized);
      if (action != null && action.startsWith('Action: SEND_MAIL')) {
        return ClassifiedIntent(
          category: IntentCategory.deviceControl,
          confidence: 0.98,
          normalizedText: normalized,
          action: action,
        );
      }

      final bodyMarker = RegExp(
        r'\b(?:saying|with\s+body|body|about)\b',
      ).firstMatch(normalized);
      final recipientText = bodyMarker == null
          ? normalized
          : normalized.substring(0, bodyMarker.start);
      final requestsMultipleRecipients = RegExp(
        r'\b(?:all|everyone|everybody|all\s+contacts|all\s+selected\s+recipients)\b',
      ).hasMatch(recipientText);
      final hasAddress = _emailAddress.hasMatch(normalized);
      final isToMe = RegExp(
        r'\b(?:send\s+me\s+(?:an?\s+)?(?:email|mail)|(?:email|mail)\s+me|send\s+(?:an?\s+)?(?:email|mail)\s+to\s+me|to\s+me\b)\b',
        caseSensitive: false,
      ).hasMatch(recipientText);
      final ownerEmail = UserProfileService.instance.assistantOwnerEmail.trim();
      final clarification = requestsMultipleRecipients
          ? 'Email currently supports one recipient at a time. Please give me one email address and the message body.'
          : isToMe && ownerEmail.isNotEmpty
          ? 'What should I write in the email to you?'
          : isToMe
          ? 'I don\'t have your email saved. Please tell me your email address and the message body.'
          : hasAddress
          ? 'What should I write in the email?'
          : 'Please give me one recipient email address and the message body.';
      return ClassifiedIntent(
        category: IntentCategory.deviceControl,
        confidence: 0.98,
        normalizedText: normalized,
        clarification: clarification,
      );
    }

    final searchMatch = _appSearchCommand.firstMatch(commandText);
    if (searchMatch != null) {
      final query = _cleanAppQuery(searchMatch.group(1) ?? '');
      final resolution = query.isEmpty
          ? null
          : await AppRegistryService.instance.resolve(query);
      final message = resolution == null
          ? 'Which app should I look for?'
          : switch (resolution.status) {
              AppResolutionStatus.found =>
                'Yes, ${resolution.entry!.label} is installed.',
              AppResolutionStatus.ambiguous => resolution.message,
              AppResolutionStatus.notFound =>
                'I couldn\'t find "$query" in your installed apps.',
            };
      return ClassifiedIntent(
        category: IntentCategory.appSearch,
        confidence: 0.9,
        normalizedText: normalized,
        clarification: message,
        appQuery: query.isEmpty ? null : query,
      );
    }

    IntentCategory? category;
    if (_navigationCommand.hasMatch(normalized)) {
      category = IntentCategory.navigation;
    } else if (_reminderCommand.hasMatch(normalized)) {
      category = IntentCategory.reminder;
    } else if (_voiceCommand.hasMatch(normalized)) {
      category = IntentCategory.voiceInteraction;
    } else if (_settingsCommand.hasMatch(normalized)) {
      category = IntentCategory.settings;
    } else if (_deviceCommand.hasMatch(normalized)) {
      category = IntentCategory.deviceControl;
    }

    if (category != null) {
      final action =
          VoiceCommandNormalizer.normalize(normalized) ??
          VoiceCommandNormalizer.normalize(text);
      if (action != null) {
        return ClassifiedIntent(
          category: category,
          confidence: 0.95,
          normalizedText: normalized,
          action: action,
        );
      }
      return ClassifiedIntent(
        category: category,
        confidence: 0.7,
        normalizedText: normalized,
      );
    }

    return ClassifiedIntent(
      category: IntentCategory.unknown,
      confidence: 0.2,
      normalizedText: normalized,
    );
  }

  ClassifiedIntent? _classifyConversation(String t) {
    final affectionate = _isAffectionateOrRoleplay(t);
    final question = _isQuestion(t);
    if (affectionate) {
      return ClassifiedIntent(
        category: IntentCategory.characterInteraction,
        confidence: 0.95,
        normalizedText: t,
      );
    }
    if (question && !_hasExplicitCommand(t)) {
      return ClassifiedIntent(
        category: IntentCategory.questionAnswering,
        confidence: 0.95,
        normalizedText: t,
      );
    }
    if (_isCasualStatement(t) && !_hasExplicitCommand(t)) {
      return ClassifiedIntent(
        category: IntentCategory.generalConversation,
        confidence: 0.9,
        normalizedText: t,
      );
    }
    return null;
  }

  ClassifiedIntent _fromAppResolution(
    AppResolution resolution,
    String normalized,
    String query, {
    required double confidence,
  }) {
    switch (resolution.status) {
      case AppResolutionStatus.found:
        return ClassifiedIntent(
          category: IntentCategory.appLaunch,
          confidence: confidence,
          normalizedText: normalized,
          appQuery: query,
          action: 'Action: OPEN_APP\nApp: ${resolution.entry!.label}',
        );
      case AppResolutionStatus.ambiguous:
        return ClassifiedIntent(
          category: IntentCategory.appLaunch,
          confidence: confidence,
          normalizedText: normalized,
          appQuery: query,
          clarification: resolution.message,
        );
      case AppResolutionStatus.notFound:
        if (resolution.candidates.isNotEmpty || resolution.message != null) {
          return ClassifiedIntent(
            category: IntentCategory.appLaunch,
            confidence: confidence,
            normalizedText: normalized,
            appQuery: query,
            clarification:
                resolution.message ??
                'I couldn\'t find "$query". Can you say the app name another way?',
          );
        }
        // Unknown app ("open the water bottle"): emit no action here. The
        // LLM decides from context and the action-protocol rules whether
        // this is a real device command or ordinary conversation.
        return ClassifiedIntent(
          category: IntentCategory.appLaunch,
          confidence: confidence,
          normalizedText: normalized,
          appQuery: query,
        );
    }
  }

  bool _isAffectionateOrRoleplay(String t) {
    final phrases = <String>[
      'call me',
      'call you',
      'play with me',
      'play a game',
      'lets play',
      'let us play',
      'wanna play',
      'want to play',
      'roleplay',
      'sing a song',
      'tell me a story',
      'say something interesting',
      'say something cute',
      'are you angry',
      'are you mad',
      'do you love',
      'love you',
      'miss you',
      'hug me',
      'kiss me',
      'marry me',
      'your daddy',
      'your mommy',
      'your father',
      'your mother',
      'who created you',
      'who made you',
      'who built you',
      'are you real',
      'are you okay',
      WaifuProfiles.currentPetName.toLowerCase(),
    ];
    if (phrases.any((phrase) => phrase.isNotEmpty && t.contains(phrase))) {
      return true;
    }
    return RegExp(
      r'\b(i\s+love\s+you|i\s+miss\s+you|you\s+are\s+(?:cute|hot|pretty|beautiful|adorable))\b',
    ).hasMatch(t);
  }

  bool _isQuestion(String t) {
    if (t.contains('?')) return true;
    const starters = <String>[
      'who ',
      'what ',
      'where ',
      'when ',
      'why ',
      'how ',
      'is ',
      'are ',
      'do ',
      'does ',
      'did ',
      'can ',
      'could ',
      'would ',
      'will ',
      'should ',
      'may ',
      'might ',
      'shall ',
      'explain ',
      'describe ',
      'define ',
      'tell me about ',
    ];
    if (starters.any(t.startsWith)) return true;
    return t.contains(' what about ') ||
        t.contains(' how about ') ||
        t.endsWith(' right') ||
        t.endsWith(' correct');
  }

  bool _isCasualStatement(String t) {
    final phrases = <String>[
      'hello',
      'hey',
      'hi',
      'good morning',
      'good night',
      'good afternoon',
      'thanks',
      'thank you',
      'whats up',
      "what's up",
      'how are you',
      'nice',
      'cool',
      'okay',
      'ok',
      'lol',
      'haha',
      'bye',
      'see you',
    ];
    return phrases.any((phrase) => t == phrase || t.startsWith('$phrase '));
  }

  bool _hasExplicitCommand(String t) {
    final normalizedVerb = _correctVerb(t);
    final imperative = RegExp(
      r'^(?:(?:hey|ok|okay|please)\s+)*'
      r'(?:(?:can|could|would|will)\s+you\s+|i\s+(?:want|need)\s+you\s+to\s+)?'
      r'(?:please\s+)?([a-z]+)',
      caseSensitive: false,
    ).firstMatch(normalizedVerb);
    final verb = imperative?.group(1)?.toLowerCase();
    if (verb != null && _commandVerbs.contains(verb)) return true;
    if (_isAffectionateCall(t)) return false;
    return RegExp(
      r'\b(?:i\s+want|i\s+need|please\s+do|could\s+you)\b',
      caseSensitive: false,
    ).hasMatch(t);
  }

  bool _isAffectionateCall(String t) {
    return RegExp(
      r'^call\s+(?:me|you|yourself|darling|baby|hero|user)\b',
      caseSensitive: false,
    ).hasMatch(t);
  }

  bool _isClarificationPrompt(String? message) {
    if (message == null || message.isEmpty) return false;
    final lower = message.toLowerCase();
    return lower.contains('which one should i open') ||
        lower.contains('did you mean') ||
        lower.contains('which app') ||
        lower.contains('say the app name');
  }

  String _correctVerb(String t) {
    final match = RegExp(r'^([a-z]+)').firstMatch(t);
    final verb = match?.group(1);
    if (verb == null) return t;
    const auxiliaries = <String>{
      'can',
      'could',
      'would',
      'will',
      'i',
      'please',
      'hey',
      'ok',
      'okay',
    };
    if (auxiliaries.contains(verb)) return t;
    final corrected = _closestVerb(verb);
    if (corrected == verb) return t;
    return t.replaceFirst(verb, corrected);
  }

  String _closestVerb(String verb) {
    if (_commandVerbs.contains(verb)) return verb;
    String best = verb;
    var bestDistance = 3;
    for (final candidate in _commandVerbs) {
      if ((verb.length - candidate.length).abs() > 2) continue;
      final distance = _editDistance(verb, candidate);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = candidate;
      }
    }
    return best;
  }

  String _normalize(String text) {
    return text
        .replaceAll(RegExp(r'[\u2018\u2019]'), "'")
        .replaceAll(RegExp(r'[\u201c\u201d]'), '"')
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _cleanAppQuery(String value) {
    return value
        .replaceAll(RegExp(r'[?.!]+$'), '')
        .replaceAll(
          RegExp(
            r'\b(?:app|application|please|for me|on my phone|on the phone)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  int _editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = <int>[i];
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current.add(
          <int>[
            current[j - 1] + 1,
            previous[j] + 1,
            previous[j - 1] + cost,
          ].reduce((x, y) => x < y ? x : y),
        );
      }
      previous = current;
    }
    return previous[b.length];
  }
}
