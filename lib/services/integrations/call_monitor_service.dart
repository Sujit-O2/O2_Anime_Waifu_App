import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class CallMonitorService {
  CallMonitorService._();
  static final CallMonitorService instance = CallMonitorService._();

  static const _prefEnabled = 'call_monitor_enabled_v1';
  static const _prefStyle = 'call_monitor_style_v1';
  static const _prefDelay = 'call_monitor_delay_v1';
  static const _prefRespectDnd = 'call_monitor_respect_dnd_v1';
  static const _prefLogChat = 'call_monitor_log_chat_v1';
  static const _prefReplies = 'call_monitor_replies_v1';

  bool _initialized = false;
  StreamSubscription<BridgeEvent>? _eventSub;
  // Use a nullable completer so it can be refreshed after dispose.
  Completer<void>? _cancelCompleter;

  bool _enabled = true;
  String _style = 'waifu'; // Default to waifu persona
  int _delaySec = 0;
  bool _respectDnd = true;
  bool _logChat = true;
  final List<Map<String, dynamic>> _replies = [];
  int get repliesCount => _replies.length;
  List<Map<String, dynamic>> get replies => List.unmodifiable(_replies);

  bool _contactsPermissionCached = false;
  bool _contactsPermGranted = false;

  DateTime _lastHandledAt = DateTime(2000);
  static const _cooldown = Duration(seconds: 30);

  SharedPreferences? _prefs;

  bool get enabled => _enabled;
  String get style => _style;
  int get delaySec => _delaySec;
  bool get respectDnd => _respectDnd;
  bool get logChat => _logChat;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _cancelCompleter = Completer<void>();

    _prefs = await SharedPreferences.getInstance();
    _loadPrefs();

    final raw = _prefs?.getString(_prefReplies);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        _replies.addAll(list.map((e) => Map<String, dynamic>.from(e)));
      } catch (e, st) { AppLogger.warn('CallMonitor', 'Caught: $e', e, st); }
    }

    _eventSub = AndroidBridge.instance.events.listen(
      (event) {
        if (event.type == 'missed_call') {
          _handleMissedCall(event.data);
        }
      },
      onError: (e) {
        AppLogger.debug('Auto', 'CallMonitor: event stream error — re-subscribing');
        _eventSub?.cancel();
        _eventSub = AndroidBridge.instance.events.listen(
          (event) {
            if (event.type == 'missed_call') {
              _handleMissedCall(event.data);
            }
          },
          onError: (_) {},
        );
      },
    );

    AppLogger.debug('Auto', 'CallMonitor: initialized');
  }

  Future<void> dispose() async {
    _initialized = false;
    final c = _cancelCompleter;
    if (c != null && !c.isCompleted) c.complete();
    _cancelCompleter = null;
    await _eventSub?.cancel();
  }

  void _loadPrefs() {
    final p = _prefs;
    if (p == null) return;
    _enabled = p.getBool(_prefEnabled) ?? true;
    _style = p.getString(_prefStyle) ?? 'waifu';
    _delaySec = p.getInt(_prefDelay) ?? 0;
    _respectDnd = p.getBool(_prefRespectDnd) ?? true;
    _logChat = p.getBool(_prefLogChat) ?? true;
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    (await SharedPreferences.getInstance()).setBool(_prefEnabled, v);
    unawaited(AndroidBridge.instance.setCallMonitorEnabled(v));
  }

  Future<void> setStyle(String v) async {
    _style = v;
    (await SharedPreferences.getInstance()).setString(_prefStyle, v);
  }

  Future<void> setDelaySec(int v) async {
    _delaySec = v;
    (await SharedPreferences.getInstance()).setInt(_prefDelay, v);
  }

  Future<void> setRespectDnd(bool v) async {
    _respectDnd = v;
    (await SharedPreferences.getInstance()).setBool(_prefRespectDnd, v);
  }

  Future<void> setLogChat(bool v) async {
    _logChat = v;
    (await SharedPreferences.getInstance()).setBool(_prefLogChat, v);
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
    final clean = number.trim();
    if (clean.isEmpty || body.trim().isEmpty) return false;
    return AndroidBridge.instance.sendSms(number: clean, body: body);
  }

  /// Simulates a missed call from [number] and runs the full auto-reply
  /// pipeline (AI message generation + SMS send + chat log).
  /// Useful for verifying the feature works without waiting for a real call.
  /// Returns true if the SMS was sent successfully.
  Future<bool> sendTestReply(String number) async {
    final clean = number.trim();
    if (clean.isEmpty) return false;
    final message = await _generateMissedCallMessage(clean, clean);
    if (message.isEmpty) return false;
    final smsSent = await AndroidBridge.instance.sendSms(
      number: clean,
      body: message,
    );
    if (_logChat) unawaited(_logToChat(clean, clean, message));
    _recordReply(clean, clean, message);
    return smsSent;
  }

  void _recordReply(String name, String number, String message) {
    _replies.add({
      't': DateTime.now().millisecondsSinceEpoch,
      'name': name,
      'number': number,
      'message': message,
    });
    if (_replies.length > 50) _replies.removeAt(0);
    _saveReplies();
  }

  Future<void> _saveReplies() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefReplies, jsonEncode(_replies));
    } catch (e, st) { AppLogger.warn('CallMonitor', 'Caught: $e', e, st); }
  }

  Future<void> clearReplies() async {
    _replies.clear();
    final p = await SharedPreferences.getInstance();
    await p.setString(_prefReplies, jsonEncode(_replies));
  }

  Future<void> _handleMissedCall(Map<String, dynamic> data) async {
    if (!_enabled) {
      AppLogger.debug('Auto', 'CallMonitor: disabled, skipping');
      return;
    }

    // Debounce: skip if we just handled a missed call within cooldown
    final now = DateTime.now();
    if (now.difference(_lastHandledAt) < _cooldown) {
      AppLogger.debug('Auto', 'CallMonitor: cooldown active — skipping');
      return;
    }
    _lastHandledAt = now;

    final number = data['number'] as String? ?? '';
    if (number.isEmpty) return;

    AppLogger.debug('Auto', 'CallMonitor: missed call from $number');

    if (_respectDnd) {
      try {
        final dnd = await AndroidBridge.instance.isDndActive();
        if (dnd) {
          AppLogger.debug('Auto', 'CallMonitor: DND active, skipping');
          return;
        }
      } catch (e, st) { AppLogger.warn('CallMonitor', 'Caught: $e', e, st); }
    }

    // Resolve caller name from contacts
    String callerName = number;
    try {
      final hasPerm = await _ensureContactsPermission();
      if (hasPerm) {
        final contacts = await FlutterContacts.getAll(
          properties: {ContactProperty.phone},
        );
        final cleanNum = number.replaceAll(RegExp(r'[^\d]'), '');
        for (final c in contacts) {
          for (final p in c.phones) {
            final cleanContact = p.number.replaceAll(RegExp(r'[^\d]'), '');
            if (cleanNum.endsWith(cleanContact) || cleanContact.endsWith(cleanNum)) {
              final name = c.displayName;
              if (name != null && name.isNotEmpty) callerName = name;
              break;
            }
          }
          if (callerName != number) break;
        }
      }
    } catch (e) {
      AppLogger.debug('Auto', 'CallMonitor: contacts lookup failed: $e');
    }

    if (!_enabled) return;

    if (_delaySec > 0) {
      final cancelled = await _waitWithCancellation(Duration(seconds: _delaySec));
      if (cancelled) {
        AppLogger.debug('Auto', 'CallMonitor: cancelled during delay');
        return;
      }
    }

    if (!_enabled) return;

    final message = await _generateMissedCallMessage(callerName, number);
    if (message.isEmpty) return;

    // Send REAL SMS via the phone's SIM (SmsManager) — not just in-app storage
    final smsSent = await AndroidBridge.instance.sendSms(
      number: number,
      body: message,
    );
    AppLogger.debug('Auto', 'CallMonitor: SMS sent=$smsSent to $number via SmsManager (body=${message.length} chars)');
    if (!smsSent) {
      AppLogger.debug('Auto', 'CallMonitor: SMS FAILED — likely SEND_SMS permission not granted. User must grant via Dashboard > Grant / Check Permissions');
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
      await Future.any([
        Future.delayed(duration),
        completer.future,
      ]);
      return !_initialized;
    } catch (_) {
      return true;
    }
  }

  /// Request contacts permission using the flutter_contacts 2.x API.
  Future<bool> _ensureContactsPermission() async {
    if (_contactsPermissionCached) return _contactsPermGranted;
    try {
      final status = await FlutterContacts.permissions.request(PermissionType.read);
      _contactsPermissionCached = true;
      _contactsPermGranted = status == PermissionStatus.granted ||
          status == PermissionStatus.limited;
      return _contactsPermGranted;
    } catch (e) {
      AppLogger.debug('Auto', 'CallMonitor: contacts permission error: $e');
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

      final response = await api.sendConversation([
        {
          'role': 'system',
          'content': systemPrompt,
        },
        {
          'role': 'user',
          'content': userPrompt,
        },
      ]);

      final trimmed = response.trim();
      return trimmed.isNotEmpty ? trimmed : _defaultMessage(callerName);
    } catch (e) {
      AppLogger.debug('Auto', 'CallMonitor: AI message generation failed: $e');
      return _defaultMessage(callerName);
    }
  }

  /// Builds the waifu persona system prompt.
  String _buildPersonaSystemPrompt() {
    switch (_style) {
      case 'formal':
        return 'You are a professional personal assistant. '
            'Write a concise, formal SMS (1–2 sentences) apologizing for '
            'missing the call and stating you will return it shortly. '
            'No markdown, no quotes, plain text only.';

      case 'casual':
        return 'You are a warm and friendly personal assistant. '
            'Write a short, natural SMS (1–2 sentences) telling the caller '
            'you missed their call and will call them back soon. '
            'Be warm but brief. No markdown, no quotes, plain text only.';

      case 'waifu':
      default:
        return 'You are ${WaifuProfiles.current.name}, a confident, playful, and affectionate anime girl '
            'who speaks with a mix of charm, teasing, and warmth. '
            'You sometimes call people "${WaifuProfiles.currentPetName}". '
            'Write a cute, short SMS reply (1–2 sentences) in ${WaifuProfiles.current.name}\'s voice '
            'telling the caller you missed their call and will reach them soon. '
            'Stay in character — be charming, slightly cheeky, and warm. '
            'No markdown, no quotes, just plain SMS text.';
    }
  }

  /// Builds the user turn prompt with caller context.
  String _buildUserPrompt(String callerName, String number) {
    final nameContext = callerName != number
        ? 'The caller\'s name is $callerName.'
        : 'The caller\'s number is $number (name unknown).';
    return '$nameContext Write the missed-call SMS reply now.';
  }

  String _defaultMessage(String callerName) {
    final name = callerName.isNotEmpty ? callerName : WaifuProfiles.currentPetName;
    return _style == 'waifu'
        ? 'Oops~ missed your call, $name! 📞 I\'ll reach you soon, I promise! 💕'
        : 'Sorry $name, I missed your call. I\'m busy right now — I\'ll call you back later!';
  }

  Future<void> _openWhatsApp(String number, String message) async {
    try {
      final cleanNum = number.replaceAll(RegExp(r'[^+\d]'), '');
      final encoded = Uri.encodeQueryComponent(message);
      final uri = Uri.parse('https://wa.me/$cleanNum?text=$encoded');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      AppLogger.debug('Auto', 'CallMonitor: WhatsApp launch failed: $e');
    }
  }

  Future<void> _logToChat(String callerName, String number, String sentMessage) async {
    try {
      final displayName = callerName != number
          ? callerName
          : '${number.substring(0, number.length > 4 ? number.length - 4 : 0)}****';
      final msg = ChatMessage(
        role: 'system',
        content: '📞 Missed call from $displayName — auto-replied:\n"$sentMessage"',
        timestamp: DateTime.now(),
      );
      final personaId = PrefsCache.instance.getString(PrefsKeys.selectedPersona) ?? 'zero_two';
      await FirestoreService().addMessage(msg, personaId: personaId);
    } catch (e) {
      AppLogger.debug('Auto', 'CallMonitor: chat log failed: $e');
    }
  }
}
