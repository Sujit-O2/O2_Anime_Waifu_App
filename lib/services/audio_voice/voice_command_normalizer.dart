/// ─────────────────────────────────────────────────────────────────────────────
/// VoiceCommandNormalizer
///
/// Pre-LLM voice & text command normalizer.
///
/// Purpose:
/// Detects explicit user intent commands (e.g., "open whatsapp", "set alarm at 7 am",
/// "turn on flashlight", "google search anime news") and returns a structured action block.
///
/// STRICT TRIGGER GUARANTEE:
library;

/// Uses strict regex pattern matching, word boundary guards, and an extensive
/// conversational query filter so normal waifu conversation, questions, roleplay,
/// affectionate talk, or casual phrases NEVER trigger false positive device actions.
/// ─────────────────────────────────────────────────────────────────────────────
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';

class VoiceCommandNormalizer {
  VoiceCommandNormalizer._();

  /// Returns either:
  ///   • a synthetic action-block string (bypasses LLM for direct action)
  ///   • null — fall through to LLM (for AI chat conversation)
  static String? normalize(String text) {
    final t = text.trim().toLowerCase();
    if (t.length < 3) return null;

    // ── STEP 1: Strict Conversational & Question Filter ──────────────────────
    // If the input is a question, casual chat, affection, or roleplay,
    // immediately return null so it goes to the AI waifu.
    if (_isConversationalQuery(t)) {
      return null;
    }

    // ── STEP 2: Strict Intent Parsers ────────────────────────────────────────
    // Polite/question prefixes ("can you please open whatsapp") are left for
    // the AI to understand: stripping them here risked hijacking normal
    // conversation, so the deterministic layer stays strict and only matches
    // bare commands.
    // Preserve the user's original casing in the email subject/body fields.
    return _trySendMail(text.trim()) ??
        _tryMusic(t) ??
        _tryOpenApp(t) ??
        _tryCall(t) ??
        _trySearch(t) ??
        _tryMaps(t) ??
        _tryAlarm(t) ??
        _tryTimer(t) ??
        _tryWeather(t) ??
        _tryBattery(t) ??
        _tryFlashlight(t) ??
        _tryVolume(t) ??
        _tryYoutube(t) ??
        _tryWhatsapp(t) ??
        _tryNews(t) ??
        _tryReminder(t) ??
        _tryCalendar(t) ??
        _tryWifi(t) ??
        _tryDnd(t) ??
        _tryMorningRoutine(t) ??
        _tryNightRoutine(t) ??
        _trySummarize(t) ??
        _tryTranslate(t);
  }

  // ── Conversational & Safety Filter ─────────────────────────────────────────

  static bool _isConversationalQuery(String t) {
    if (_hasExplicitCommandPrefix(t)) {
      return false;
    }

    // 1. Explicit question mark
    if (t.contains('?')) {
      return true;
    }

    // 2. Casual greetings & waifu banter that could contain action keywords
    final currentName = WaifuProfiles.current.name.toLowerCase();
    final casualPhrases = [
      'whatsup',
      'whats up',
      "what's up",
      'call me',
      'call me darling',
      'call me baby',
      'call me your',
      'play with me',
      'play a game',
      'roleplay',
      'let us play',
      'lets play',
      'wanna play',
      'want to play',
      'you are hot',
      'you look hot',
      'so hot',
      'so cold',
      'light of my life',
      'light up my',
      'social network',
      'what does',
      'how do you say',
      'tell me about',
      'who are you',
      'what are you',
      'who is zero two',
      'who is 02',
      'what is your name',
      'who created you',
      'who made you',
      'who built you',
      'tell me a story',
      'sing a song',
      'say something',
      'good morning darling',
      'good morning zero two',
      'good night darling',
      'good night zero two',
      'who is $currentName',
      'what is your name $currentName',
      'good morning $currentName',
      'good night $currentName',
    ];

    for (final phrase in casualPhrases) {
      if (t == phrase ||
          t.startsWith('$phrase ') ||
          t.endsWith(' $phrase') ||
          t.contains(' $phrase ')) {
        return true;
      }
    }

    // 3. Question starter patterns (must pass to LLM)
    final questionStarters = [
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
    ];

    for (final starter in questionStarters) {
      if (t.startsWith(starter)) {
        return true;
      }
    }

    return false;
  }

  static bool _hasExplicitCommandPrefix(String t) {
    final verbs = [
      'open',
      'launch',
      'start',
      'run',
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
      'remind',
      'translate',
      'send',
      'search',
      'google',
      'check',
      'mute',
      'enable',
      'disable',
    ];
    final match = RegExp(
      r'^(?:(?:hey|ok|okay|please)\s+)*'
      r'(?:(?:can|could|would|will)\s+you\s+|i\s+(?:want|need)\s+you\s+to\s+)?'
      r'(?:please\s+)?([a-z]+)',
      caseSensitive: false,
    ).firstMatch(t);
    final verb = match?.group(1)?.toLowerCase();
    if (verb == null) return false;
    if (verbs.contains(verb)) return true;
    if (verb == 'can' || verb == 'could' || verb == 'would' || verb == 'will') {
      return RegExp(
        r'^(?:(?:hey|ok|okay|please)\s+)*'
        r'(?:can|could|would|will)\s+you\s+(?:please\s+)?'
        r'(open|launch|start|run|turn|switch|set|play|pause|stop|call|dial|navigate|remind|translate|send|search|google|check|mute|enable|disable)\b',
        caseSensitive: false,
      ).hasMatch(t);
    }
    return false;
  }

  // ── 1. SEND MAIL ───────────────────────────────────────────────────────────

  static const String _mailWord = r'(?:e[\s-]?mail|mail|makle|mial|maile|emial)';

  static String? _trySendMail(String t) {
    final pattern = RegExp(
      '^(?:send\\s+(?:an?\\s+)?$_mailWord\\s+to|$_mailWord\\s+to)\\s+'
      r'([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})'
      r'(?:\s+(?:saying|with\s+body|body|about)\s+(.+))?$',
      caseSensitive: false,
    );
    final match = pattern.firstMatch(t);
    if (match != null) {
      final recipient = _stripNoise(match.group(1) ?? '');
      final body = _stripNoise(match.group(2) ?? '');
      if (recipient.isNotEmpty && body.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient\nSubject: ${WaifuProfiles.current.name}\nBody: $body';
      }
      if (recipient.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient';
      }
    }

    final toMe = RegExp(
      '^(?:send\\s+me\\s+(?:an?\\s+)?$_mailWord|'
      '$_mailWord\\s+me|'
      'send\\s+(?:an?\\s+)?$_mailWord\\s+to\\s+me)\\b'
      r'(?:\s+(?:saying|with\s+body|body|about)\s+(.+))?$',
      caseSensitive: false,
    ).firstMatch(t);
    if (toMe != null) {
      final recipient = UserProfileService.instance.assistantOwnerEmail.trim();
      final body = _stripNoise(toMe.group(1) ?? '');
      if (recipient.isNotEmpty && body.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient\nSubject: ${WaifuProfiles.current.name}\nBody: $body';
      }
      if (recipient.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient';
      }
      return 'Action: SEND_MAIL';
    }

    // "send mail to <name/this mail>" without a parseable address — still trigger.
    final generic = RegExp(
      '^(?:(?:please\\s+)?(?:can\\s+you\\s+)?(?:send|write)\\s+(?:an?\\s+)?$_mailWord\\b|'
      '(?:please\\s+)?$_mailWord\\s+(?:to|me)\\b)',
      caseSensitive: false,
    ).firstMatch(t);
    if (generic != null) {
      final bodyMatch = RegExp(
        r'\b(?:saying|with\s+body|body|about)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(t);
      final body = _stripNoise(bodyMatch?.group(1) ?? '');
      final ownerEmail = UserProfileService.instance.assistantOwnerEmail.trim();
      final isToMe = RegExp(
        r'\b(?:to\s+me|me)\b',
        caseSensitive: false,
      ).hasMatch(t);
      final recipient = isToMe && ownerEmail.isNotEmpty ? ownerEmail : '';
      if (recipient.isNotEmpty && body.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient\nSubject: ${WaifuProfiles.current.name}\nBody: $body';
      }
      if (recipient.isNotEmpty) {
        return 'Action: SEND_MAIL\nMail: $recipient';
      }
      return 'Action: SEND_MAIL';
    }
    return null;
  }

  // ── 2. MUSIC ───────────────────────────────────────────────────────────────

  static String? _tryMusic(String t) {
    // PAUSE
    if (RegExp(
          r'\b(pause|stop)\s+(music|song|playback)\b',
          caseSensitive: false,
        ).hasMatch(t) ||
        t == 'pause music' ||
        t == 'stop music') {
      return 'Action: MUSIC_PAUSE';
    }
    // NEXT
    if (RegExp(
          r'\b(next|skip)\s+(song|track)\b',
          caseSensitive: false,
        ).hasMatch(t) ||
        t == 'skip song' ||
        t == 'next song') {
      return 'Action: MUSIC_NEXT';
    }
    // PREVIOUS
    if (RegExp(
          r'\b(previous|prev)\s+(song|track)\b',
          caseSensitive: false,
        ).hasMatch(t) ||
        t == 'previous song') {
      return 'Action: MUSIC_PREV';
    }
    // PLAY SPECIFIC SONG OR MUSIC
    final playMatch = RegExp(
      r'^(?:play\s+song|play\s+music|play|put\s+on\s+music)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (playMatch != null) {
      var query = playMatch.group(1)?.trim() ?? '';
      // Guard against non-music phrases
      if (RegExp(
        r'\b(game|with|roleplay|around)\b',
        caseSensitive: false,
      ).hasMatch(query)) {
        return null;
      }
      query = _stripNoise(query);
      if (query.length > 1) {
        String app = '';
        if (query.contains('spotify')) {
          app = 'Spotify';
          query = query
              .replaceAll(
                RegExp(r'\s*(on|in)?\s*spotify', caseSensitive: false),
                '',
              )
              .trim();
        } else if (query.contains('youtube')) {
          app = 'YouTube';
          query = query
              .replaceAll(
                RegExp(r'\s*(on|in)?\s*youtube', caseSensitive: false),
                '',
              )
              .trim();
        }
        if (query.isNotEmpty) {
          return 'Action: MUSIC_PLAY\nQuery: $query${app.isNotEmpty ? '\nApp: $app' : ''}';
        }
      }
    }

    if (t == 'play music' || t == 'play some music' || t == 'start music') {
      return 'Action: MUSIC_PLAY\nQuery: popular songs mix';
    }

    return null;
  }

  // ── 3. OPEN APP ────────────────────────────────────────────────────────────

  static String? _tryOpenApp(String t) {
    final cleanT = t.replaceAll(RegExp(r'[?.!]+$'), '').trim();
    final openMatch = RegExp(
      r'^(?:(?:hey|ok|okay)\s+)?(?:please\s+)?'
      r'(?:(?:(?:can|could|would|will)\s+you)|(?:i\s+(?:want|need)\s+you\s+to))?\s*'
      r'(?:please\s+)?(?:open\s+up|open|launch|start|run)\s+'
      r'(?:the\s+)?(?:app\s+)?([a-zA-Z0-9][a-zA-Z0-9\s._-]*)$',
      caseSensitive: false,
    ).firstMatch(cleanT);

    if (openMatch == null) return null;

    final appQuery =
        openMatch
            .group(1)
            ?.trim()
            .toLowerCase()
            .replaceAll(RegExp(r'\s+'), ' ') ??
        '';
    if (appQuery.isEmpty) return null;

    final appRegistry = {
      'whatsapp': 'WhatsApp',
      'wa': 'WhatsApp',
      'instagram': 'Instagram',
      'insta': 'Instagram',
      'ig': 'Instagram',
      'telegram': 'Telegram',
      'twitter': 'Twitter',
      'facebook': 'Facebook',
      'fb': 'Facebook',
      'snapchat': 'Snapchat',
      'youtube': 'YouTube',
      'yt': 'YouTube',
      'spotify': 'Spotify',
      'netflix': 'Netflix',
      'maps': 'Google Maps',
      'google maps': 'Google Maps',
      'gmail': 'Gmail',
      'chrome': 'Chrome',
      'camera': 'Camera',
      'gallery': 'Gallery',
      'photos': 'Gallery',
      'settings': 'Settings',
      'calculator': 'Calculator',
      'clock': 'Clock',
      'play store': 'Play Store',
      'code': 'Code',
      'vscode': 'Code',
      'vs code': 'Code',
      'vsc': 'Code',
      'visual studio code': 'Code',
      'vscodium': 'Code',
      'cod': 'Call of Duty',
      'call of duty': 'Call of Duty',
    };

    final key = _closestAppKey(appQuery, appRegistry.keys);
    final resolved = key == null ? null : appRegistry[key];
    if (resolved != null) {
      return 'Action: OPEN_APP\nApp: $resolved';
    }
    // Unknown app name: do NOT guess a device action from the verb alone —
    // "open the water bottle" is not an app command. Single-word unknowns
    // (e.g. "discord") still fall through to the installed-apps resolver /
    // LLM, which decide with full context.
    return null;
  }

  // ── 4. CALL NUMBER ─────────────────────────────────────────────────────────

  static String? _tryCall(String t) {
    // Must strictly start with call/dial
    final callMatch = RegExp(
      r'^(?:call\s+contact|call\s+number|call|dial)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (callMatch == null) return null;

    var target = callMatch.group(1)?.trim() ?? '';
    if (target.isEmpty) return null;

    // Guard against conversational "call me...", "call you...", "what do you call"
    final forbiddenTargets = [
      'me',
      'you',
      WaifuProfiles.currentPetName,
      'baby',
      'hero',
      'user',
      WaifuProfiles.current.name.toLowerCase(),
      '02',
      'back',
      'it',
      'this',
      'that',
      'again',
      'later',
      'him',
      'her',
      'them',
    ];

    final lowerTarget = target.toLowerCase();
    final firstWord = lowerTarget.split(RegExp(r'\s+')).first;
    if (forbiddenTargets.contains(lowerTarget) ||
        forbiddenTargets.contains(firstWord) ||
        lowerTarget.startsWith('me ') ||
        lowerTarget.startsWith('you ')) {
      return null;
    }

    target = _stripNoise(target);
    if (target.length > 1) {
      return 'Action: CALL_NUMBER\nNumber: $target';
    }

    return null;
  }

  // ── 5. WEB SEARCH ──────────────────────────────────────────────────────────

  static String? _trySearch(String t) {
    // Strict search commands ONLY
    final searchMatch = RegExp(
      r'^(?:google\s+search\s+for|search\s+google\s+for|search\s+online\s+for|search\s+for|google)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (searchMatch == null) return null;

    var query = searchMatch.group(1)?.trim() ?? '';
    query = _stripNoise(query);

    if (query.length > 1) {
      return 'Action: WEB_SEARCH\nQuery: $query';
    }

    return null;
  }

  // ── 6. MAPS NAVIGATE ───────────────────────────────────────────────────────

  static String? _tryMaps(String t) {
    final mapsMatch = RegExp(
      r'^(?:navigate\s+to|directions\s+to|show\s+directions\s+to|open\s+maps\s+for)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (mapsMatch == null) return null;

    var place = mapsMatch.group(1)?.trim() ?? '';
    place = _stripNoise(place);

    if (place.length > 1) {
      return 'Action: MAPS_NAVIGATE\nPlace: $place';
    }

    return null;
  }

  // ── 7. SET ALARM ───────────────────────────────────────────────────────────

  static String? _tryAlarm(String t) {
    final alarmMatch = RegExp(
      r'^(?:set\s+(?:an?\s+)?alarm\s+(?:for|at)|wake\s+me\s+(?:up\s+)?at)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (alarmMatch == null) return null;

    final timeStr = alarmMatch.group(1)?.trim() ?? '';
    if (timeStr.isNotEmpty) {
      return 'Action: SET_ALARM\nTime: $timeStr';
    }

    return null;
  }

  // ── 8. SET TIMER ───────────────────────────────────────────────────────────

  static String? _tryTimer(String t) {
    final timerMatch = RegExp(
      r'^(?:set\s+(?:a\s+)?timer\s+(?:for|of)|start\s+(?:a\s+)?timer\s+(?:for|of)|countdown\s+for)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (timerMatch == null) return null;

    final durStr = timerMatch.group(1)?.trim() ?? '';
    if (durStr.isNotEmpty) {
      return 'Action: SET_TIMER\nDuration: $durStr';
    }

    return null;
  }

  // ── 9. GET WEATHER ─────────────────────────────────────────────────────────

  static String? _tryWeather(String t) {
    final weatherMatch = RegExp(
      r'^(?:what\s+is\s+the\s+weather\s+in|weather\s+in|weather\s+forecast\s+for|check\s+weather\s+for)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (weatherMatch != null) {
      final city = weatherMatch.group(1)?.trim() ?? 'current location';
      return 'Action: GET_WEATHER\nCity: $city';
    }

    if (t == 'what is the weather' ||
        t == 'weather forecast' ||
        t == 'outside weather') {
      return 'Action: GET_WEATHER\nCity: current location';
    }

    return null;
  }

  // ── 10. BATTERY STATUS ─────────────────────────────────────────────────────

  static String? _tryBattery(String t) {
    if (t == 'check battery' ||
        t == 'battery status' ||
        t == 'battery level' ||
        t == 'phone battery') {
      return 'Action: BATTERY_STATUS';
    }
    return null;
  }

  // ── 11. FLASHLIGHT ─────────────────────────────────────────────────────────

  static String? _tryFlashlight(String t) {
    if (t == 'turn on flashlight' ||
        t == 'turn on torch' ||
        t == 'flashlight on' ||
        t == 'torch on') {
      return 'Action: FLASHLIGHT_ON';
    }
    if (t == 'turn off flashlight' ||
        t == 'turn off torch' ||
        t == 'flashlight off' ||
        t == 'torch off') {
      return 'Action: FLASHLIGHT_OFF';
    }
    return null;
  }

  // ── 12. VOLUME ─────────────────────────────────────────────────────────────

  static String? _tryVolume(String t) {
    final volMatch = RegExp(
      r'^(?:set\s+volume\s+to|change\s+volume\s+to|volume\s+to)\s+(\d+)\%?$',
      caseSensitive: false,
    ).firstMatch(t);

    if (volMatch != null) {
      return 'Action: VOLUME_SET\nLevel: ${volMatch.group(1)}';
    }

    if (t == 'mute volume' || t == 'mute audio') {
      return 'Action: VOLUME_SET\nLevel: 0';
    }
    if (t == 'max volume' || t == 'full volume') {
      return 'Action: VOLUME_SET\nLevel: 100';
    }

    return null;
  }

  // ── 13. YOUTUBE ────────────────────────────────────────────────────────────

  static String? _tryYoutube(String t) {
    final ytMatch = RegExp(
      r'^(?:play\s+(.+)\s+on\s+youtube|search\s+youtube\s+for\s+(.+))$',
      caseSensitive: false,
    ).firstMatch(t);

    if (ytMatch != null) {
      final q = ytMatch.group(1) ?? ytMatch.group(2) ?? '';
      final sanitized = _stripNoise(q);
      if (sanitized.isNotEmpty) {
        return 'Action: YOUTUBE_PLAY\nQuery: $sanitized';
      }
    }

    if (t == 'open youtube') {
      return 'Action: OPEN_APP\nApp: YouTube';
    }

    return null;
  }

  // ── 14. WHATSAPP MSG ───────────────────────────────────────────────────────

  static String? _tryWhatsapp(String t) {
    String? build(String target, String text) {
      final to = _stripNoise(target);
      final msg = _stripNoise(text);
      if (to.isEmpty) return null;
      return 'Action: WHATSAPP_MSG\nTo: $to\nText: $msg';
    }

    // "send <message> to <contact> on/in/via whatsapp"
    final sendTo = RegExp(
      r'^send\s+(.+?)\s+to\s+(.+?)\s+(?:on|in|via)\s+whats\s*app$',
      caseSensitive: false,
    ).firstMatch(t);
    if (sendTo != null) return build(sendTo.group(2)!, sendTo.group(1)!);

    // "send this in whatsapp" → open WhatsApp's share sheet.
    if (RegExp(
      r'^(?:send|share)\s+(?:this|that|it)\s+(?:on|in|via)\s+whats\s*app$',
      caseSensitive: false,
    ).hasMatch(t)) {
      return 'Action: WHATSAPP_MSG\nText: ';
    }

    // "send a whatsapp message to <contact> [saying <text>]"
    final sendMsg = RegExp(
      r'^(?:send\s+(?:a\s+)?whats\s*app\s+message\s+to|'
      r'whats\s*app\s+message\s+to)\s+(.+?)'
      r'(?:\s+(?:saying|with\s+text|text)\s+(.+))?$',
      caseSensitive: false,
    ).firstMatch(t);
    if (sendMsg != null) return build(sendMsg.group(1)!, sendMsg.group(2) ?? '');

    // "whatsapp <contact> saying|message|msg <text>"
    final wa = RegExp(
      r'^whats\s*app\s+(\S+)\s+(?:saying|message|msg)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);
    if (wa != null) return build(wa.group(1)!, wa.group(2)!);

    return null;
  }

  // ── 15. NEWS ───────────────────────────────────────────────────────────────

  static String? _tryNews(String t) {
    if (RegExp(
      r'^(?:read|show|get|give\s+me|tell\s+me)\s+(?:the\s+|some\s+)?'
      r'(?:latest\s+|today\s+|todays\s+|top\s+)?'
      r'(?:news|news\s+headlines|headlines|top\s+stories)$',
      caseSensitive: false,
    ).hasMatch(t) ||
        t == 'today news headlines' ||
        t == 'whats the news' ||
        t == "what's the news") {
      return 'Action: GET_NEWS';
    }
    return null;
  }

  // ── 16. REMINDER ───────────────────────────────────────────────────────────

  static String? _tryReminder(String t) {
    final remMatch = RegExp(
      r'^(?:remind\s+me\s+to|set\s+(?:a\s+)?reminder\s+to)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (remMatch != null) {
      final task = _stripNoise(remMatch.group(1) ?? '');
      if (task.isNotEmpty) {
        return 'Action: SET_REMINDER\nText: $task\nDelay: in 30 minutes';
      }
    }
    return null;
  }

  // ── 17. CALENDAR ───────────────────────────────────────────────────────────

  static String? _tryCalendar(String t) {
    if (t == 'open calendar' ||
        t == 'show my calendar' ||
        t == 'check my schedule') {
      return 'Action: OPEN_CALENDAR';
    }
    return null;
  }

  // ── 18. WIFI CHECK ─────────────────────────────────────────────────────────

  static String? _tryWifi(String t) {
    if (t == 'check wifi' ||
        t == 'wifi status' ||
        t == 'check internet connection') {
      return 'Action: WIFI_CHECK';
    }
    return null;
  }

  // ── 19. DND ────────────────────────────────────────────────────────────────

  static String? _tryDnd(String t) {
    if (t == 'turn on dnd' ||
        t == 'turn on do not disturb' ||
        t == 'enable dnd') {
      return 'Action: DND_ON';
    }
    if (t == 'turn off dnd' ||
        t == 'turn off do not disturb' ||
        t == 'disable dnd') {
      return 'Action: DND_OFF';
    }
    return null;
  }

  // ── 20. MORNING & NIGHT ROUTINE ───────────────────────────────────────────

  static String? _tryMorningRoutine(String t) {
    if (t == 'start morning routine' || t == 'run morning routine') {
      return 'Action: MORNING_ROUTINE';
    }
    return null;
  }

  static String? _tryNightRoutine(String t) {
    if (t == 'start night routine' || t == 'run night routine') {
      return 'Action: NIGHT_ROUTINE';
    }
    return null;
  }

  // ── 21. SUMMARIZE CHAT ─────────────────────────────────────────────────────

  static String? _trySummarize(String t) {
    if (t == 'summarize chat' ||
        t == 'summarize our chat' ||
        t == 'summarize conversation') {
      return 'Action: SUMMARIZE_CHAT';
    }
    return null;
  }

  // ── 22. TRANSLATE ──────────────────────────────────────────────────────────

  static String? _tryTranslate(String t) {
    final transMatch = RegExp(
      r'^(?:translate)\s+(.+)\s+to\s+([a-zA-Z]+)$',
      caseSensitive: false,
    ).firstMatch(t);

    if (transMatch != null) {
      final textToTrans = _stripNoise(transMatch.group(1) ?? '');
      final lang = transMatch.group(2)?.trim() ?? '';
      if (textToTrans.isNotEmpty && lang.isNotEmpty) {
        return 'Action: TRANSLATE\nText: $textToTrans\nLanguage: $lang';
      }
    }
    return null;
  }

  // ── Helper Utilities ───────────────────────────────────────────────────────

  static String? _closestAppKey(String query, Iterable<String> keys) {
    final q = query.replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (q.isEmpty) return null;
    String? best;
    var bestDistance = q.length <= 5 ? 2 : 3;
    for (final key in keys) {
      final k = key.replaceAll(RegExp(r'[^a-z0-9]'), '');
      if ((q.length - k.length).abs() > bestDistance) continue;
      final distance = _editDistance(q, k);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = key;
      }
    }
    return best;
  }

  static int _editDistance(String a, String b) {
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

  static String _stripNoise(String text) {
    final currentName = WaifuProfiles.current.name.toLowerCase();
    final petName = WaifuProfiles.currentPetName;
    return text
        .replaceAll(
          RegExp(
            r'\b(please|bro|yaar|na|now|for me|can you|hey|ok|okay|buddy|darling|zero two)\b'
                .replaceAll('darling', petName)
                .replaceAll('zero two', '$currentName|zero two'),
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
