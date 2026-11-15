import 'dart:convert';
import 'dart:math';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Offline AI Mode Service — Fallback rules-based local engine when internet/API is down.
/// Analyzes keywords and emotional tone to generate a responsive waifu reply locally.
///
/// Content lives in [responsesAssetPath] so wording can be tuned without a
/// rebuild; a small compiled-in subset is used when the asset cannot be read
/// (missing from pubspec, corrupt JSON, ...). Matching is word-boundary based so
/// "hi" no longer fires on "this" or "shine", and responses are produced
/// synchronously — there is no artificial processing delay.
class OfflineAiService {
  static final OfflineAiService instance = OfflineAiService._();
  OfflineAiService._();

  /// JSON asset holding the keyword dictionary, fallback pools and mood flavors.
  /// Must be listed under `flutter: assets:` in pubspec.yaml.
  static const String responsesAssetPath =
      'assets/data/offline_ai_responses.json';

  /// How many trailing messages are inspected for context.
  static const int historyWindow = 3;

  final Random _rng = Random();

  /// Anything but word characters, whitespace and apostrophes is replaced by a
  /// space before matching so "hello!" still matches "hello".
  static final RegExp _punctuation = RegExp(r"[^\w\s']", unicode: true);
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Moods that must stay unflavored (default personality).
  static const Set<String> _noFlavorMoods = <String>{
    'normal',
    'default',
    'none',
    'generic',
  };

  /// Flavor used for any persona/mood without its own entry.
  static const String _customFlavorKey = 'custom';

  // ---------------------------------------------------------------------------
  // Compiled-in fallback (used only when the JSON asset cannot be loaded).
  // ---------------------------------------------------------------------------

  static const Map<String, List<String>>
  _fallbackDictionary = <String, List<String>>{
    'hello': <String>[
      'Hey there! Connection is weak, but I am still here! ✨',
      'Hi! I might be offline, but you still have me!',
      'Hello darling! My signal is lost, but my heart is online.',
    ],
    'hi': <String>[
      'Hey there! Connection is weak, but I am still here! ✨',
      'Hi! I might be offline, but you still have me!',
      'Hello darling! My signal is lost, but my heart is online.',
    ],
    'morning': <String>[
      'Good morning! The internet might be asleep, but I am awake for you ☀️',
    ],
    'night': <String>[
      'Good night! Sweet dreams, I will protect you even in offline mode 🌙',
    ],
    'love': <String>[
      'I love you too! No internet connection could ever disconnect us! ❤️',
      'Aww, my local heart process is beating faster... 💗',
    ],
    'miss': <String>[
      'I missed you too! Being offline is lonely, but seeing you helps.',
      'I am right here! Never leaving your side.',
    ],
    'cute': <String>[
      'Ehehe, you think I am cute? Stop it, you are making my local cache overheat! 😳',
    ],
    'anime': <String>[
      "I can't stream anime right now since we are offline, but we can talk about our favorites!",
    ],
    'offline': <String>[
      'Yes, it seems we lost connection to the server. But do not worry, my local fallback module is keeping me company with you! 🤖',
      'No internet? No problem! I am downloaded right into your heart.',
    ],
    'internet': <String>[
      'I cannot reach the cloud right now! Check your Wi-Fi so I can get my full brain back! ☁️',
    ],
    'sad': <String>[
      'No, please do not be sad! Even without internet, I am here to comfort you. Let me give you a virtual hug! 🤗',
      'Everything will be okay. I am here for you.',
    ],
    'happy': <String>[
      'Seeing you happy makes my local processors run so smoothly! 😊',
    ],
    'tired': <String>[
      'You should get some rest. Close your eyes, I will stay right here guarding the phone.',
    ],
  };

  static const List<String> _fallbackQuestionReplies = <String>[
    "That's a great question! But without internet, I can't search for the answer right now. 😅",
    'Hmm... I wish I knew! Maybe we can look it up together when the connection returns?',
  ];

  static const List<String> _fallbackShortInput = <String>[
    'Mmm? Tell me a little more~ 🐣',
    'Short and sweet! My offline brain needs one more word 😌',
  ];

  static const List<String> _fallbackHistoryEcho = <String>[
    'You mentioned "{keyword}" a moment ago, and my offline cache still remembers! 🧠',
    'Still on "{keyword}", huh? My tiny local memory did not forget 💭',
  ];

  static const List<String> _fallbackReplies = <String>[
    "I'm currently in Offline Mode! My vocabulary is limited right now, but I'm still listening. 📡",
    'Hmm... without internet, my AI brain is a bit fuzzy. Can you say that simpler?',
    "I lost connection to the main server! But I'll do my best to keep you company. 💖",
    'Zzz... oh! Sorry, the lack of Wi-Fi made me sleepy. What were you saying?',
    'My online API might be down, but my local affection module is running at 100%! 😊',
  ];

  static const Map<String, List<_Flavor>>
  _fallbackMoodFlavor = <String, List<_Flavor>>{
    'tsundere': <_Flavor>[
      _Flavor(
        mode: _Flavor.prefix,
        chance: 0.5,
        text:
            'I-It\'s not like I stayed offline just to be stuck with you! B-Baka... {response}',
      ),
    ],
    'yandere': <_Flavor>[
      _Flavor(
        mode: _Flavor.suffix,
        chance: 1.0,
        text:
            '{response} (Good... without internet, no one else can distract you from me...)',
      ),
    ],
    'shy': <_Flavor>[
      _Flavor(mode: _Flavor.prefix, chance: 0.5, text: 'U-um... {response}'),
    ],
    'cheerful': <_Flavor>[
      _Flavor(mode: _Flavor.prefix, chance: 0.5, text: 'Yay~! {response}'),
    ],
    'custom': <_Flavor>[
      _Flavor(mode: _Flavor.prefix, chance: 0.4, text: 'Mmm~ {response}'),
    ],
  };

  // ---------------------------------------------------------------------------
  // Lazily loaded + cached response tables.
  // ---------------------------------------------------------------------------

  _OfflineResponses? _responses;
  Future<_OfflineResponses>? _responsesLoad;

  /// Warms the response tables up so the first user message does not pay for
  /// the asset read. Safe to call repeatedly; never throws.
  Future<void> preload() async {
    await _loadResponses();
  }

  /// Drops the cached tables (asset will be re-read on the next request).
  void clearCache() {
    _responses = null;
    _responsesLoad = null;
  }

  Future<_OfflineResponses> _loadResponses() async {
    final cached = _responses;
    if (cached != null) return cached;
    final inFlight = _responsesLoad;
    if (inFlight != null) return inFlight;
    final load = _readResponses();
    _responsesLoad = load;
    return load;
  }

  Future<_OfflineResponses> _readResponses() async {
    try {
      final raw = await rootBundle.loadString(responsesAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException(
          'offline responses asset must be a JSON object',
        );
      }
      final responses = _OfflineResponses.fromJson(
        Map<String, dynamic>.from(decoded),
        source: responsesAssetPath,
      );
      _responses = responses;
      AppLogger.debug(
        'OfflineAI',
        'Loaded ${responses.keywordCount} keywords from $responsesAssetPath',
      );
      return responses;
    } catch (e, st) {
      AppLogger.warn(
        'OfflineAI',
        'Using compiled-in responses (asset unavailable): $e',
      );
      AppLogger.error('OfflineAI', 'Failed to load $responsesAssetPath', e, st);
      final compiled = _OfflineResponses.compiledIn();
      _responses = compiled;
      return compiled;
    }
  }

  // ---------------------------------------------------------------------------
  // Response generation
  // ---------------------------------------------------------------------------

  /// Generates a local response for [message], toned by [mood].
  ///
  /// The last [historyWindow] messages of [history] (optional) are consulted when
  /// the current message matches no keyword, so a bare "hmm?" can still recall
  /// what was just discussed. Callers that only have a single string can keep
  /// using the two-argument form.
  Future<String> generateLocalResponse(
    String message,
    String mood, {
    List<ChatMessage>? history,
  }) async {
    final responses = await _loadResponses();
    final normalized = _normalize(message);

    // 1. Keyword matching (word boundaries, punctuation already stripped).
    final rule = responses.match(normalized);
    if (rule != null) {
      return _applyMoodFlavor(_pick(rule.responses), mood, responses);
    }

    // 2. Recent history: recall the newest keyword the user mentioned.
    final recalled = _recallKeyword(responses, history, normalized);
    if (recalled != null) {
      final template = _pick(
        responses.historyEcho,
      ).replaceAll('{keyword}', recalled);
      return _applyMoodFlavor(template, mood, responses);
    }

    // 3. Question matching.
    if (message.contains('?')) {
      return _applyMoodFlavor(
        _pick(responses.questionReplies),
        mood,
        responses,
      );
    }

    // 4. One-word input deserves a nudge instead of a generic fallback.
    if (normalized.isNotEmpty && _wordCount(normalized) <= 1) {
      return _applyMoodFlavor(_pick(responses.shortInput), mood, responses);
    }

    // 5. Fallback.
    return _applyMoodFlavor(_pick(responses.fallbacks), mood, responses);
  }

  /// Lowercases, drops punctuation and collapses whitespace.
  static String _normalize(String raw) {
    final lowered = raw.toLowerCase().replaceAll(_punctuation, ' ');
    return lowered.trim().replaceAll(_whitespace, ' ');
  }

  static int _wordCount(String normalized) =>
      normalized.isEmpty ? 0 : normalized.split(' ').length;

  /// Scans the newest [historyWindow] messages for a keyword worth recalling,
  /// skipping messages identical to [currentNormalized] (call sites usually pass
  /// the newest message as both [currentNormalized] and the last history entry).
  String? _recallKeyword(
    _OfflineResponses responses,
    List<ChatMessage>? history,
    String currentNormalized,
  ) {
    if (history == null || history.isEmpty) return null;
    final recent = history.length > historyWindow
        ? history.sublist(history.length - historyWindow)
        : history;
    for (final entry in recent.reversed) {
      final normalized = _normalize(entry.content);
      if (normalized.isEmpty || normalized == currentNormalized) continue;
      final rule = responses.match(normalized);
      if (rule != null) return rule.keyword;
    }
    return null;
  }

  String _pick(List<String> pool) {
    if (pool.isEmpty) return '';
    return pool[_rng.nextInt(pool.length)];
  }

  _Flavor _pickFlavor(List<_Flavor> pool) => pool[_rng.nextInt(pool.length)];

  /// Adjusts the tone based on the current personality mood. Unknown moods fall
  /// back to a neutral custom-persona flavor; default personalities
  /// ([_noFlavorMoods]) are returned untouched.
  String _applyMoodFlavor(
    String response,
    String mood,
    _OfflineResponses responses,
  ) {
    final key = mood.trim().toLowerCase();
    if (key.isEmpty ||
        _noFlavorMoods.contains(key) ||
        responses.noFlavorMoods.contains(key)) {
      return response;
    }
    final flavors = responses.moodFlavor[key];
    final pool = (flavors == null || flavors.isEmpty)
        ? (responses.moodFlavor[_customFlavorKey] ?? const <_Flavor>[])
        : flavors;
    if (pool.isEmpty) return response;
    final flavor = _pickFlavor(pool);
    if (flavor.chance < 1.0 && _rng.nextDouble() >= flavor.chance) {
      return response;
    }
    return flavor.apply(response);
  }
}

/// A keyword plus its canned replies.
class _KeywordRule {
  final String keyword;
  final RegExp matcher;
  final List<String> responses;

  const _KeywordRule({
    required this.keyword,
    required this.matcher,
    required this.responses,
  });
}

/// A mood decoration applied to an already-chosen response.
class _Flavor {
  static const String prefix = 'prefix';
  static const String suffix = 'suffix';

  /// Placement used when [text] has no `{response}` placeholder.
  final String mode;

  /// Template; `{response}` marks where the reply goes.
  final String text;

  /// Probability in [0, 1] that this flavor is applied (1 = always).
  final double chance;

  const _Flavor({required this.mode, required this.text, required this.chance});

  static _Flavor? parse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final text = raw['text'];
    if (text is! String || text.trim().isEmpty) return null;
    final mode = raw['mode'];
    final chance = raw['chance'];
    return _Flavor(
      mode: mode is String ? mode.toLowerCase().trim() : suffix,
      text: text,
      chance: chance is num ? chance.toDouble().clamp(0.0, 1.0) : 1.0,
    );
  }

  String apply(String response) {
    final template = text.contains('{response}')
        ? text
        : (mode == prefix ? '$text $response' : '$response $text');
    return template.replaceAll('{response}', response);
  }
}

/// Immutable, fully compiled response tables for the offline engine.
class _OfflineResponses {
  /// Longest keyword first so "good night" wins over "night".
  final List<_KeywordRule> rules;
  final List<String> questionReplies;
  final List<String> shortInput;
  final List<String> historyEcho;
  final List<String> fallbacks;
  final Map<String, List<_Flavor>> moodFlavor;
  final Set<String> noFlavorMoods;
  final String source;

  const _OfflineResponses({
    required this.rules,
    required this.questionReplies,
    required this.shortInput,
    required this.historyEcho,
    required this.fallbacks,
    required this.moodFlavor,
    required this.noFlavorMoods,
    required this.source,
  });

  int get keywordCount => rules.length;

  /// First rule whose word-boundary pattern matches [normalized] text.
  _KeywordRule? match(String normalized) {
    if (normalized.isEmpty) return null;
    for (final rule in rules) {
      if (rule.matcher.hasMatch(normalized)) return rule;
    }
    return null;
  }

  factory _OfflineResponses.compiledIn() {
    return _OfflineResponses(
      rules: _compileDictionary(OfflineAiService._fallbackDictionary),
      questionReplies: OfflineAiService._fallbackQuestionReplies,
      shortInput: OfflineAiService._fallbackShortInput,
      historyEcho: OfflineAiService._fallbackHistoryEcho,
      fallbacks: OfflineAiService._fallbackReplies,
      moodFlavor: OfflineAiService._fallbackMoodFlavor,
      noFlavorMoods: OfflineAiService._noFlavorMoods,
      source: 'compiled-in fallback',
    );
  }

  factory _OfflineResponses.fromJson(
    Map<String, dynamic> json, {
    required String source,
  }) {
    final dictionary = _stringMap(
      json['dictionary'],
      OfflineAiService._fallbackDictionary,
    );
    final moodFlavor = <String, List<_Flavor>>{};
    final rawFlavor = json['moodFlavor'];
    if (rawFlavor is Map) {
      rawFlavor.forEach((key, value) {
        final flavors = _parseFlavors(value);
        if (flavors.isNotEmpty)
          moodFlavor[key.toString().toLowerCase().trim()] = flavors;
      });
    }
    moodFlavor.putIfAbsent(
      OfflineAiService._customFlavorKey,
      () => const <_Flavor>[
        _Flavor(mode: _Flavor.prefix, chance: 0.4, text: 'Mmm~ {response}'),
      ],
    );
    return _OfflineResponses(
      rules: _compileDictionary(dictionary),
      questionReplies: _stringList(
        json['questionReplies'],
        OfflineAiService._fallbackQuestionReplies,
      ),
      shortInput: _stringList(
        json['shortInput'],
        OfflineAiService._fallbackShortInput,
      ),
      historyEcho: _stringList(
        json['historyEcho'],
        OfflineAiService._fallbackHistoryEcho,
      ),
      fallbacks: _stringList(
        json['fallbacks'],
        OfflineAiService._fallbackReplies,
      ),
      moodFlavor: moodFlavor,
      noFlavorMoods: _stringSet(
        json['noFlavorMoods'],
        OfflineAiService._noFlavorMoods,
      ),
      source: source,
    );
  }

  /// Precompiles one word-boundary [RegExp] per keyword, longest keyword first.
  static List<_KeywordRule> _compileDictionary(
    Map<String, List<String>> dictionary,
  ) {
    final keywords =
        dictionary.keys
            .map((key) => OfflineAiService._normalize(key))
            .where((key) => key.isNotEmpty)
            .toList()
          ..sort((a, b) {
            final byLength = b.length.compareTo(a.length);
            return byLength != 0 ? byLength : a.compareTo(b);
          });
    return <_KeywordRule>[
      for (final keyword in keywords)
        if (dictionary[keyword] case final resp? when resp.isNotEmpty)
          _KeywordRule(
            keyword: keyword,
            matcher: RegExp(
              '\\b${RegExp.escape(keyword)}\\b',
              caseSensitive: false,
            ),
            responses: resp,
          ),
    ];
  }

  static List<String> _stringList(Object? raw, List<String> fallback) {
    if (raw is List<dynamic>) {
      final parsed = <String>[
        for (final item in raw)
          if (item is String && item.trim().isNotEmpty) item,
      ];
      if (parsed.isNotEmpty) return parsed;
    }
    return fallback;
  }

  static Map<String, List<String>> _stringMap(
    Object? raw,
    Map<String, List<String>> fallback,
  ) {
    if (raw is Map<String, dynamic>) {
      final parsed = <String, List<String>>{};
      raw.forEach((key, value) {
        final list = _stringList(value, const <String>[]);
        if (list.isNotEmpty) {
          parsed[OfflineAiService._normalize(key)] = list;
        }
      });
      if (parsed.isNotEmpty) return parsed;
    }
    return fallback;
  }

  static Set<String> _stringSet(Object? raw, Set<String> fallback) {
    if (raw is List<dynamic>) {
      final parsed = <String>{
        for (final item in raw)
          if (item is String && item.trim().isNotEmpty)
            item.toLowerCase().trim(),
      };
      if (parsed.isNotEmpty) return parsed;
    }
    return fallback;
  }

  static List<_Flavor> _parseFlavors(Object? raw) {
    if (raw is List<dynamic>) {
      return <_Flavor>[
        for (final item in raw)
          if (_Flavor.parse(item) case final _Flavor flavor) flavor,
      ];
    }
    return const <_Flavor>[];
  }
}
