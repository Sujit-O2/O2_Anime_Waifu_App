import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class CallMonitorReplyTemplate {
  final String id;
  final String title;
  final String description;
  final String instruction;
  final String emojiPreview;
  final int colorValue;

  const CallMonitorReplyTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.instruction,
    required this.emojiPreview,
    required this.colorValue,
  });
}

/// Pure prompt and fallback builders so the wording can be verified without
/// calling the configured AI provider.
class CallMonitorReplyPromptBuilder {
  static String systemPrompt({
    required String ownerName,
    required String style,
    String ownerGender = '',
    String companionName = '',
  }) {
    final voicePrompt = switch (style) {
      'formal' => 'Use a polished, respectful voice.',
      'casual' => 'Use a warm, friendly, conversational voice.',
      _ =>
        'Use a cute, sweet, warm voice with light affectionate charm. Keep it respectful and natural.',
    };
    final name = ownerName.trim();
    final ownerLabel = name.isEmpty ? 'the owner' : name;
    final companion = companionName.trim().isEmpty
        ? 'the owner\'s companion'
        : companionName.trim();
    final identity = name.isEmpty
        ? 'You are $companion, the owner\'s wife and companion.'
        : 'You are $companion, $name\'s wife and companion.';
    return '$identity $voicePrompt '
        'Speak cutely and warmly as $companion, never impersonate $ownerLabel. '
        'Introduce yourself as $companion ($ownerLabel\'s wife) in a natural way, say $ownerLabel missed their call, and ask if they needed something from $ownerLabel or what happened. '
        'Do not ask whether $ownerLabel is okay; the caller called them. '
        '${_genderHint(ownerGender)} '
        'Never say you are a waifu, anime character, AI, or bot. '
        'Use 1–2 short sentences. Return plain SMS text only, with no quotes or explanation.';
  }

  static String userPrompt({
    required String ownerName,
    required String callerName,
    required String number,
    required CallMonitorReplyTemplate template,
    String ownerGender = '',
    String companionName = '',
  }) {
    final name = ownerName.trim();
    final owner = name.isEmpty ? 'the owner' : name;
    final ownerPossessive = name.isEmpty ? 'the owner\'s' : '$name\'s';
    final companion = companionName.trim().isEmpty
        ? 'the owner\'s companion'
        : companionName.trim();
    final callerContext = callerName != number
        ? 'The caller is $callerName.'
        : 'The caller is known only by this number: $number.';
    return '$callerContext\n'
        'Write as $companion, $ownerPossessive wife, not as $owner. '
        'Example vibe (adapt naturally, do not copy exactly): "Hi, this is $companion, $owner\'s wife~ $owner missed your call. Did you need something from $owner?"\n'
        'Say $owner missed the call and kindly ask what happened or if they needed something from $owner. Do not ask if $owner is okay.\n'
        '${_genderHint(ownerGender)}\n'
        'Use the selected reply template, "${template.title}": ${template.instruction}\n'
        'Write a fresh, natural, cute version each time. Keep it brief. Do not invent why the owner missed the call, claim you passed on a message, or promise an exact callback time. '
        'Do not mention waifu, anime, AI, or bot. Return only the message text.';
  }

  static String fallback({
    required String ownerName,
    required CallMonitorReplyTemplate template,
    String companionName = '',
  }) {
    final name = ownerName.trim();
    final companion = companionName.trim().isEmpty
        ? 'your companion'
        : companionName.trim();
    final introduction = name.isEmpty
        ? 'Hi, this is $companion~'
        : 'Hi, this is $companion, $name\'s wife~';
    final missedCall = name.isEmpty
        ? 'They missed your call just now.'
        : '$name missed your call just now.';
    final checkIn = name.isEmpty
        ? 'Did you need something?'
        : 'Did you need something from $name?';
    final emojis = template.emojiPreview.trim();
    return '$introduction $missedCall $checkIn${emojis.isEmpty ? '' : ' $emojis'}';
  }

  static String _genderHint(String gender) {
    switch (gender.trim().toLowerCase()) {
      case 'male':
      case 'man':
      case 'm':
        return 'The owner is male; use he/him pronouns only if a pronoun is needed.';
      case 'female':
      case 'woman':
      case 'f':
        return 'The owner is female; use she/her pronouns only if a pronoun is needed.';
      case 'nonbinary':
      case 'non-binary':
      case 'non binary':
      case 'nb':
        return 'The owner is non-binary; use they/them pronouns only if a pronoun is needed.';
      default:
        return 'Use the owner\'s name instead of guessing pronouns.';
    }
  }

  static bool isAcceptableGeneratedReply(
    String message, {
    required String ownerName,
  }) {
    final lower = message.toLowerCase();
    if (message.trim().isEmpty ||
        RegExp(
          r'\b(waifu|anime|artificial intelligence|\bai\b|bot)\b',
        ).hasMatch(lower)) {
      return false;
    }
    final owner = ownerName.trim().toLowerCase();
    if (owner.isNotEmpty && lower.contains('phone owner')) return false;
    final questionEnd = lower.lastIndexOf('?');
    final questionStart = questionEnd < 0
        ? 0
        : lower.substring(0, questionEnd).lastIndexOf('.') + 1;
    final question = lower.substring(
      questionStart,
      questionEnd < 0 ? null : questionEnd,
    );
    final asksOwnerStatus = owner.isNotEmpty &&
        question.contains(owner) &&
        RegExp(r'\b(ok|okay|fine|alright)\b').hasMatch(question);
    if (asksOwnerStatus) return false;
    final speaksAsCompanion =
        lower.contains('wife') || lower.contains('companion');
    return speaksAsCompanion &&
        questionEnd >= 0 &&
        RegExp(r'\b(happened|need|needed|help|anything)\b').hasMatch(question);
  }
}

class CallMonitorService {
  CallMonitorService._();
  static final CallMonitorService instance = CallMonitorService._();

  static const _prefEnabled = 'call_monitor_enabled_v1';
  static const _prefStyle = 'call_monitor_style_v1';
  static const _prefTemplate = 'call_monitor_message_template_v1';
  static const _prefDelay = 'call_monitor_delay_v1';
  static const _prefRespectDnd = 'call_monitor_respect_dnd_v1';
  static const _prefLogChat = 'call_monitor_log_chat_v1';
  static const _prefReplies = 'call_monitor_replies_v1';

  static const List<CallMonitorReplyTemplate> replyTemplates = [
    CallMonitorReplyTemplate(
      id: 'balanced',
      title: 'Cute hearts',
      description: 'Soft pink card with heart and sparkle emojis.',
      instruction:
          'Use cute, affectionate wording with one or two heart or sparkle emojis. Stay respectful and not overly romantic.',
      emojiPreview: '💗 ✨',
      colorValue: 0xFFFF79A8,
    ),
    CallMonitorReplyTemplate(
      id: 'warm',
      title: 'Soft blossom',
      description: 'Blossom colors with gentle flower emojis.',
      instruction:
          'Use a gentle, warm tone and one or two flower or soft-sparkle emojis.',
      emojiPreview: '🌸 💫',
      colorValue: 0xFFE895D8,
    ),
    CallMonitorReplyTemplate(
      id: 'professional',
      title: 'Polished',
      description: 'Clean blue card and simple wording, without emojis.',
      instruction:
          'Use clean, polite wording with no emoji. Keep it suitable for any caller.',
      emojiPreview: '',
      colorValue: 0xFF6996C8,
    ),
    CallMonitorReplyTemplate(
      id: 'callback_soon',
      title: 'Playful phone',
      description: 'Bright phone-card style with a cheerful call emoji.',
      instruction:
          'Use friendly, playful wording with a phone emoji. Do not promise an exact callback time.',
      emojiPreview: '📞 😊',
      colorValue: 0xFF5EB5D6,
    ),
    CallMonitorReplyTemplate(
      id: 'ask_to_text',
      title: 'Sweet note',
      description: 'A note-card look with a friendly message emoji.',
      instruction: 'Use a sweet, natural tone with one note or message emoji.',
      emojiPreview: '💌 🌷',
      colorValue: 0xFFF18D7D,
    ),
    CallMonitorReplyTemplate(
      id: 'urgent',
      title: 'Sunshine',
      description: 'Sunny yellow card with a cheerful emoji style.',
      instruction:
          'Use cheerful, upbeat wording with one sunshine or yellow-heart emoji.',
      emojiPreview: '☀️ 💛',
      colorValue: 0xFFFFBE55,
    ),
    CallMonitorReplyTemplate(
      id: 'apology',
      title: 'Gentle apology',
      description: 'A soft coral card with a sincere, gentle tone.',
      instruction:
          'Offer a sincere but brief apology. Use at most one gentle emoji.',
      emojiPreview: '🥺 💐',
      colorValue: 0xFFE98A91,
    ),
    CallMonitorReplyTemplate(
      id: 'short',
      title: 'Minimal',
      description: 'A simple lavender card and one concise sentence.',
      instruction:
          'Write one short sentence. Use no emoji or just one small sparkle.',
      emojiPreview: '✨',
      colorValue: 0xFF9B8BE8,
    ),
    CallMonitorReplyTemplate(
      id: 'light_humor',
      title: 'Light playful',
      description: 'Warm orange card with a tiny playful touch.',
      instruction:
          'Add gentle, harmless playfulness and one suitable emoji. Keep the missed call clear.',
      emojiPreview: '😅 📞',
      colorValue: 0xFFFF9C64,
    ),
    CallMonitorReplyTemplate(
      id: 'busy_polite',
      title: 'Friendly casual',
      description: 'Aqua card with a relaxed wave and smile style.',
      instruction:
          'Sound relaxed and friendly with one wave or smile emoji. Do not invent a reason for missing the call.',
      emojiPreview: '👋 🙂',
      colorValue: 0xFF55BCA7,
    ),
    CallMonitorReplyTemplate(
      id: 'no_time_promise',
      title: 'Soft & simple',
      description: 'Muted mint card and calm, understated wording.',
      instruction:
          'Use calm, considerate wording with at most one soft emoji. Do not promise a callback time.',
      emojiPreview: '💛',
      colorValue: 0xFF80B8A2,
    ),
    CallMonitorReplyTemplate(
      id: 'details',
      title: 'Sparkly cute',
      description: 'Violet card with a bright, cute sparkle style.',
      instruction:
          'Use cute, lively wording and one or two tasteful sparkle emojis. Keep it natural and respectful.',
      emojiPreview: '✨ 🌷',
      colorValue: 0xFFAD83E8,
    ),
  ];

  /// Keeps a leading `+` — used when building `wa.me` links.
  static final RegExp _nonDialableChars = RegExp(r'[^+\d]');

  /// Strips every non-digit character so two numbers can be suffix-matched.
  static final RegExp _nonDigitChars = RegExp(r'[^\d]');

  bool _initialized = false;
  StreamSubscription<BridgeEvent>? _eventSub;
  // Use a nullable completer so it can be refreshed after dispose.
  Completer<void>? _cancelCompleter;

  bool _enabled = true;
  String _style = 'waifu'; // Default to waifu persona
  String _templateId = 'balanced';
  int _delaySec = 0;
  bool _respectDnd = true;
  bool _logChat = true;
  final List<Map<String, dynamic>> _replies = [];
  final StreamController<SmsTrackingStatus> _smsStatusController =
      StreamController<SmsTrackingStatus>.broadcast();
  final Map<int, SmsTrackingStatus> _smsTracking = <int, SmsTrackingStatus>{};
  int get repliesCount => _replies.length;
  List<Map<String, dynamic>> get replies => List.unmodifiable(_replies);
  Stream<SmsTrackingStatus> get smsStatusStream => _smsStatusController.stream;
  SmsTrackingStatus? smsTrackingFor(int? requestId) =>
      requestId == null ? null : _smsTracking[requestId];
  SmsTrackingStatus? get latestSmsTracking => _smsTracking.values.isEmpty
      ? null
      : _smsTracking.values.reduce(
          (a, b) => a.updatedAtMs >= b.updatedAtMs ? a : b,
        );

  bool _contactsPermissionCached = false;
  bool _contactsPermGranted = false;

  DateTime _lastHandledAt = DateTime(2000);
  static const _cooldown = Duration(seconds: 30);
  static const _repeatCallerCooldown = Duration(minutes: 10);
  final Map<String, DateTime> _lastReplyByNumber = <String, DateTime>{};

  SharedPreferences? _prefs;

  bool get enabled => _enabled;
  String get style => _style;
  String get templateId => _templateId;
  CallMonitorReplyTemplate get selectedTemplate => replyTemplates.firstWhere(
    (template) => template.id == _templateId,
    orElse: () => replyTemplates.first,
  );
  int get delaySec => _delaySec;
  bool get respectDnd => _respectDnd;
  bool get logChat => _logChat;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _cancelCompleter = Completer<void>();

    // Offline-first: an unavailable prefs backend must not abort the whole
    // bootstrap. The service simply runs on its in-memory defaults.
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadPrefs();
    } catch (e, st) {
      _prefs = null;
      AppLogger.warn(
        'CallMonitor',
        'prefs unavailable, using defaults: $e',
        e,
        st,
      );
    }

    final String? raw = _prefs?.getString(_prefReplies);
    if (raw != null) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          _replies.addAll(
            decoded.whereType<Map<String, Object?>>().map(
              (Map<String, Object?> entry) => Map<String, dynamic>.from(entry),
            ),
          );
        } else {
          AppLogger.warn(
            'CallMonitor',
            'Cached replies were not a JSON list (${decoded.runtimeType}) — '
                'starting with an empty history',
          );
        }
      } catch (e, st) {
        AppLogger.warn('CallMonitor', 'Caught: $e', e, st);
      }
    }

    _eventSub = AndroidBridge.instance.events.listen(
      _onBridgeEvent,
      onError: (Object e, StackTrace st) => _resubscribe(e, st),
    );
    unawaited(refreshSmsTracking());

    AppLogger.debug('CallMonitor', 'initialized');
  }

  void _onBridgeEvent(BridgeEvent event) {
    if (event.type == 'missed_call') {
      unawaited(_handleMissedCall(event.data));
    } else if (event.type == 'sms_status') {
      _acceptSmsTracking(event.data);
    }
  }

  void _acceptSmsTracking(Map<String, dynamic> data) {
    final status = SmsTrackingStatus.fromMap(data);
    _smsTracking[status.requestId] = status;
    while (_smsTracking.length > 50) {
      _smsTracking.remove(_smsTracking.keys.first);
    }
    _smsStatusController.add(status);
  }

  /// Reloads persisted SIM send/delivery results after the app resumes.
  Future<void> refreshSmsTracking() async {
    final records = await AndroidBridge.instance.getSmsTracking();
    for (final record in records) {
      _acceptSmsTracking(record);
    }
  }

  /// Re-attaches to the bridge stream after an error so monitoring keeps
  /// working for the rest of the session.
  void _resubscribe(Object error, StackTrace stack) {
    AppLogger.debug(
      'CallMonitor',
      'event stream error — re-subscribing: $error',
      error,
      stack,
    );
    unawaited(_eventSub?.cancel());
    _eventSub = AndroidBridge.instance.events.listen(
      _onBridgeEvent,
      onError: (Object e, StackTrace st) =>
          AppLogger.debug('CallMonitor', 'event stream error: $e', e, st),
    );
  }

  Future<void> dispose() async {
    _initialized = false;
    final c = _cancelCompleter;
    if (c != null && !c.isCompleted) c.complete();
    _cancelCompleter = null;
    await _eventSub?.cancel();
    _eventSub = null;
    _prefs = null;
  }

  void _loadPrefs() {
    final p = _prefs;
    if (p == null) return;
    _enabled = p.getBool(_prefEnabled) ?? true;
    _style = p.getString(_prefStyle) ?? 'waifu';
    final savedTemplate = p.getString(_prefTemplate) ?? 'balanced';
    _templateId = replyTemplates.any((template) => template.id == savedTemplate)
        ? savedTemplate
        : 'balanced';
    _delaySec = p.getInt(_prefDelay) ?? 0;
    _respectDnd = p.getBool(_prefRespectDnd) ?? true;
    _logChat = p.getBool(_prefLogChat) ?? true;
  }

  /// Returns the cached prefs instance, initialising it on first use.
  ///
  /// Returns `null` (and records the failure) instead of throwing, so a broken
  /// prefs backend can never bubble an exception out of a settings toggle.
  Future<SharedPreferences?> _prefsOrNull() async {
    final SharedPreferences? cached = _prefs;
    if (cached != null) return cached;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      return prefs;
    } catch (e, st) {
      AppLogger.warn('CallMonitor', 'prefs unavailable: $e', e, st);
      return null;
    }
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setBool(_prefEnabled, v);
    unawaited(AndroidBridge.instance.setCallMonitorEnabled(v));
  }

  Future<void> setStyle(String v) async {
    _style = v;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setString(_prefStyle, v);
  }

  Future<void> setTemplate(String id) async {
    if (!replyTemplates.any((template) => template.id == id)) return;
    _templateId = id;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setString(_prefTemplate, id);
  }

  Future<void> setDelaySec(int v) async {
    _delaySec = v;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setInt(_prefDelay, v);
  }

  Future<void> setRespectDnd(bool v) async {
    _respectDnd = v;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setBool(_prefRespectDnd, v);
  }

  Future<void> setLogChat(bool v) async {
    _logChat = v;
    final prefs = await _prefsOrNull();
    if (prefs != null) await prefs.setBool(_prefLogChat, v);
  }

  /// Requests the runtime permissions needed for call monitoring.
  /// Returns a map of permission name -> granted.
  Future<Map<String, bool>> requestPermissions() =>
      AndroidBridge.instance.requestCallMonitorPermissions();

  /// Returns the current permission grant state without prompting the user.
  Future<Map<String, bool>> permissionStatus() =>
      AndroidBridge.instance.checkCallMonitorPermissions();

  /// Sends a plain test SMS to verify the SMS pipeline works end-to-end.
  Future<bool> sendTestSms(String number, String body) async {
    return (await sendTestSmsTracked(number, body)).accepted;
  }

  Future<SmsSendReceipt> sendTestSmsTracked(String number, String body) async {
    final clean = number.trim();
    if (clean.isEmpty || body.trim().isEmpty) {
      return const SmsSendReceipt(requestId: null, accepted: false);
    }
    return AndroidBridge.instance.sendSmsTracked(number: clean, body: body);
  }

  /// Simulates a missed call from [number] and runs the full auto-reply
  /// pipeline (AI message generation + SMS send + chat log).
  /// Useful for verifying the feature works without waiting for a real call.
  /// Returns true if the SMS was sent successfully.
  Future<bool> sendTestReply(String number) async {
    return (await sendTestReplyTracked(number)).accepted;
  }

  Future<SmsSendReceipt> sendTestReplyTracked(String number) async {
    final clean = number.trim();
    if (clean.isEmpty) {
      return const SmsSendReceipt(requestId: null, accepted: false);
    }
    final message = await _generateMissedCallMessage(clean, clean);
    if (message.isEmpty) {
      return const SmsSendReceipt(requestId: null, accepted: false);
    }
    final receipt = await AndroidBridge.instance.sendSmsTracked(
      number: clean,
      body: message,
      templateId: _templateId,
    );
    if (receipt.accepted) {
      if (_logChat) unawaited(_logToChat(clean, clean, message));
      _recordReply(clean, clean, message);
    }
    return receipt;
  }

  void _recordReply(String name, String number, String message) {
    _replies.add(<String, dynamic>{
      't': DateTime.now().millisecondsSinceEpoch,
      'name': name,
      'number': number,
      'message': message,
    });
    if (_replies.length > 50) _replies.removeAt(0);
    unawaited(_saveReplies());
  }

  Future<void> _saveReplies() async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return;
    try {
      await prefs.setString(_prefReplies, jsonEncode(_replies));
    } catch (e, st) {
      AppLogger.warn('CallMonitor', 'Caught: $e', e, st);
    }
  }

  Future<void> clearReplies() async {
    _replies.clear();
    await _saveReplies();
  }

  Future<void> _handleMissedCall(Map<String, dynamic> data) async {
    if (!_enabled) {
      AppLogger.debug('CallMonitor', 'disabled, skipping');
      return;
    }

    // The bridge payload is untyped JSON, so read the number defensively
    // instead of relying on a `as String?` cast that throws on other types.
    // Validate it before consuming the cooldown so an unusable event does
    // not suppress the next real missed call.
    final Object? rawNumber = data['number'];
    final String number = rawNumber is String ? rawNumber.trim() : '';
    if (number.isEmpty) {
      AppLogger.warn(
        'CallMonitor',
        'missed_call event had no usable number (got '
            '${rawNumber.runtimeType}) — skipping',
      );
      return;
    }

    // Debounce: skip if we just handled a missed call within cooldown
    final now = DateTime.now();
    if (now.difference(_lastHandledAt) < _cooldown) {
      AppLogger.debug('CallMonitor', 'cooldown active — skipping');
      return;
    }
    final lastReply = _lastReplyByNumber[number];
    if (lastReply != null &&
        now.difference(lastReply) < _repeatCallerCooldown) {
      AppLogger.debug('CallMonitor', 'recent reply sent to $number — skipping');
      return;
    }
    _lastHandledAt = now;
    _lastReplyByNumber[number] = now;

    AppLogger.debug('CallMonitor', 'missed call from $number');

    if (_respectDnd) {
      try {
        final dnd = await AndroidBridge.instance.isDndActive();
        if (dnd) {
          AppLogger.debug('CallMonitor', 'DND active, skipping');
          return;
        }
      } catch (e, st) {
        AppLogger.warn('CallMonitor', 'Caught: $e', e, st);
      }
    }

    // Resolve caller name from contacts
    String callerName = number;
    try {
      final hasPerm = await _ensureContactsPermission();
      if (hasPerm) {
        final contacts = await FlutterContacts.getAll(
          properties: {ContactProperty.phone},
        );
        final cleanNum = number.replaceAll(_nonDigitChars, '');
        for (final c in contacts) {
          for (final p in c.phones) {
            final cleanContact = p.number.replaceAll(_nonDigitChars, '');
            if (cleanNum.endsWith(cleanContact) ||
                cleanContact.endsWith(cleanNum)) {
              final name = c.displayName;
              if (name != null && name.isNotEmpty) callerName = name;
              break;
            }
          }
          if (callerName != number) break;
        }
      }
    } catch (e, st) {
      AppLogger.debug('CallMonitor', 'contacts lookup failed: $e', e, st);
    }

    if (!_enabled) return;

    if (_delaySec > 0) {
      final cancelled = await _waitWithCancellation(
        Duration(seconds: _delaySec),
      );
      if (cancelled) {
        AppLogger.debug('CallMonitor', 'cancelled during delay');
        return;
      }
    }

    if (!_enabled) return;

    final message = await _generateMissedCallMessage(callerName, number);
    if (message.isEmpty) return;

    // Send REAL SMS via the phone's SIM (SmsManager) — not just in-app storage
    final smsReceipt = await AndroidBridge.instance.sendSmsTracked(
      number: number,
      body: message,
      templateId: _templateId,
    );
    final smsSent = smsReceipt.accepted;
    AppLogger.debug(
      'CallMonitor',
      'SIM send accepted=$smsSent (body=${message.length} chars)',
    );
    if (!smsSent) {
      AppLogger.warn(
        'CallMonitor',
        'Android reported SMS send failure. Check SEND_SMS permission, selected SIM, signal, and carrier SMS service.',
      );
      return;
    }
    _recordReply(callerName, number, message);

    // Only open WhatsApp if user explicitly chose 'whatsapp' style
    if (_style == 'whatsapp') {
      await _openWhatsApp(number, message);
    }

    if (_logChat) {
      unawaited(_logToChat(callerName, number, message));
    }
  }

  /// Waits for [duration] and returns true if cancelled.
  Future<bool> _waitWithCancellation(Duration duration) async {
    final completer = _cancelCompleter;
    if (completer == null || completer.isCompleted) return !_initialized;
    try {
      await Future.any(<Future<void>>[
        Future<void>.delayed(duration),
        completer.future,
      ]);
      return !_initialized;
    } catch (e, st) {
      // Defensive: neither future completes with an error today, but if one
      // ever does we must not swallow it silently.
      AppLogger.warn('CallMonitor', 'delay wait threw: $e', e, st);
      return true;
    }
  }

  /// Request contacts permission using the flutter_contacts 2.x API.
  Future<bool> _ensureContactsPermission() async {
    if (_contactsPermissionCached) return _contactsPermGranted;
    try {
      final status = await FlutterContacts.permissions.request(
        PermissionType.read,
      );
      _contactsPermissionCached = true;
      _contactsPermGranted =
          status == PermissionStatus.granted ||
          status == PermissionStatus.limited;
      return _contactsPermGranted;
    } catch (e, st) {
      AppLogger.warn('CallMonitor', 'contacts permission error: $e', e, st);
      _contactsPermissionCached = true;
      _contactsPermGranted = false;
      return false;
    }
  }

  Future<String> _generateMissedCallMessage(
    String callerName,
    String number,
  ) async {
    try {
      final api = ApiService();
      if (!api.hasApiKey) return _defaultMessage(callerName);

      final systemPrompt = _buildPersonaSystemPrompt();
      final userPrompt = _buildUserPrompt(callerName, number);

      final response = await api
          .sendConversation(<Map<String, dynamic>>[
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userPrompt},
          ])
          .timeout(const Duration(seconds: 4));

      final trimmed = response.trim();
      return CallMonitorReplyPromptBuilder.isAcceptableGeneratedReply(
            trimmed,
            ownerName: UserProfileService.instance.assistantOwnerName,
          )
          ? trimmed
          : _defaultMessage(callerName);
    } catch (e, st) {
      // Offline-first: the persona message is optional, so fall back to the
      // local template instead of leaving the caller with no reply.
      AppLogger.warn('CallMonitor', 'AI message generation failed: $e', e, st);
      return _defaultMessage(callerName);
    }
  }

  /// Builds a transparent assistant prompt with the selected reply voice.
  String _buildPersonaSystemPrompt() {
    return CallMonitorReplyPromptBuilder.systemPrompt(
      ownerName: UserProfileService.instance.assistantOwnerName,
      ownerGender: UserProfileService.instance.assistantOwnerGender,
      companionName: WaifuProfiles.current.name,
      style: _style,
    );
  }

  /// Builds the user turn prompt with caller context.
  String _buildUserPrompt(String callerName, String number) {
    return CallMonitorReplyPromptBuilder.userPrompt(
      ownerName: UserProfileService.instance.assistantOwnerName,
      ownerGender: UserProfileService.instance.assistantOwnerGender,
      companionName: WaifuProfiles.current.name,
      callerName: callerName,
      number: number,
      template: selectedTemplate,
    );
  }

  String _defaultMessage(String _) {
    return CallMonitorReplyPromptBuilder.fallback(
      ownerName: UserProfileService.instance.assistantOwnerName,
      companionName: WaifuProfiles.current.name,
      template: selectedTemplate,
    );
  }

  Future<void> _openWhatsApp(String number, String message) async {
    try {
      final cleanNum = number.replaceAll(_nonDialableChars, '');
      final encoded = Uri.encodeQueryComponent(message);
      final uri = Uri.parse('https://wa.me/$cleanNum?text=$encoded');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e, st) {
      AppLogger.debug('CallMonitor', 'WhatsApp launch failed: $e', e, st);
    }
  }

  Future<void> _logToChat(
    String callerName,
    String number,
    String sentMessage,
  ) async {
    try {
      final displayName = callerName != number
          ? callerName
          : '${number.substring(0, number.length > 4 ? number.length - 4 : 0)}****';
      final msg = ChatMessage(
        role: 'system',
        content:
            '📞 Missed call from $displayName — auto-replied:\n"$sentMessage"',
        timestamp: DateTime.now(),
      );
      final personaId =
          PrefsCache.instance.getString(PrefsKeys.selectedPersona) ??
          'zero_two';
      await FirestoreService().addMessage(msg, personaId: personaId);
    } catch (e, st) {
      // A chat log failure must not change the result of the SIM send.
      AppLogger.debug('CallMonitor', 'chat log failed: $e', e, st);
    }
  }
}

class SmsTrackingStatus {
  final int requestId;
  final String number;
  final String status;
  final int totalParts;
  final int sentParts;
  final int sendFailedParts;
  final int deliveredParts;
  final int deliveryFailedParts;
  final String transportStage;
  final bool smsAccepted;
  final bool mmsAccepted;
  final int createdAtMs;
  final int updatedAtMs;

  const SmsTrackingStatus({
    required this.requestId,
    required this.number,
    required this.status,
    required this.totalParts,
    required this.sentParts,
    required this.sendFailedParts,
    required this.deliveredParts,
    required this.deliveryFailedParts,
    required this.transportStage,
    required this.smsAccepted,
    required this.mmsAccepted,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  factory SmsTrackingStatus.fromMap(Map<String, dynamic> data) {
    int readInt(String key, [int fallback = 0]) {
      final value = data[key];
      return value is num ? value.toInt() : fallback;
    }

    final requestId = readInt('requestId', -1);
    if (requestId < 0) throw const FormatException('Missing SMS request id');
    return SmsTrackingStatus(
      requestId: requestId,
      number: data['number'] is String ? data['number'] as String : '',
      status: data['status'] is String ? data['status'] as String : 'sending',
      totalParts: readInt('totalParts', 1),
      sentParts: readInt('sentParts'),
      sendFailedParts: readInt('sendFailedParts'),
      deliveredParts: readInt('deliveredParts'),
      deliveryFailedParts: readInt('deliveryFailedParts'),
      transportStage: data['transportStage'] is String
          ? data['transportStage'] as String
          : 'sms',
      smsAccepted: data['smsAccepted'] == true,
      mmsAccepted: data['mmsAccepted'] == true,
      createdAtMs: readInt('createdAt'),
      updatedAtMs: readInt('updatedAt'),
    );
  }

  String get displayStatus {
    switch (status) {
      case 'sending':
        return 'Sending with your SIM';
      case 'send_failed':
        return 'SIM or network could not send the message';
      case 'mms_sending':
        return 'SMS failed; sending the styled MMS card';
      case 'mms_sent':
        return 'MMS accepted for sending; recipient delivery is not confirmed';
      case 'both_sending':
        return 'Retrying SMS and MMS after the earlier sends failed';
      case 'both_accepted':
        return 'A final SMS or MMS send was accepted; recipient delivery may be unconfirmed';
      case 'all_methods_failed':
        return 'SMS and MMS attempts failed';
      case 'awaiting_delivery':
        final waitingParts = totalParts - deliveredParts - deliveryFailedParts;
        if (deliveryFailedParts > 0) {
          return '$deliveredParts delivered, $deliveryFailedParts failed; waiting for $waitingParts more report(s)';
        }
        if (deliveredParts > 0) {
          return 'Delivered $deliveredParts of $totalParts parts; waiting for the rest';
        }
        return 'SIM accepted the SMS; waiting for carrier report';
      case 'delivered':
        return 'Delivered — confirmed by the carrier';
      case 'delivery_failed':
        return deliveredParts > 0
            ? 'Partially delivered ($deliveredParts of $totalParts parts confirmed)'
            : 'Carrier reported that delivery failed';
      case 'unconfirmed':
        if (deliveredParts > 0 || deliveryFailedParts > 0) {
          final waitingParts =
              totalParts - deliveredParts - deliveryFailedParts;
          return '$deliveredParts delivered, $deliveryFailedParts failed, $waitingParts without a report';
        }
        return 'Sent by SIM; no delivery report was received';
      default:
        return 'Checking SMS status';
    }
  }
}
