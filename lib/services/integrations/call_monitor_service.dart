import 'dart:async';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter/foundation.dart';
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

  bool _initialized = false;
  StreamSubscription<BridgeEvent>? _eventSub;
  final _cancelCompleter = Completer<void>();

  bool _enabled = true;
  String _style = 'casual';
  int _delaySec = 0;
  bool _respectDnd = true;
  bool _logChat = true;

  bool _contactsPermissionCached = false;
  PermissionStatus _contactsPermStatus = PermissionStatus.denied;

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

    _prefs = await SharedPreferences.getInstance();
    _loadPrefs();

    _eventSub = AndroidBridge.instance.events.listen(
      (event) {
        if (event.type == 'missed_call') {
          _handleMissedCall(event.data);
        }
      },
      onError: (e) {
        debugPrint('CallMonitor: event stream error — re-subscribing');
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

    debugPrint('CallMonitor: initialized');
  }

  Future<void> dispose() async {
    _initialized = false;
    if (!_cancelCompleter.isCompleted) _cancelCompleter.complete();
    await _eventSub?.cancel();
  }

  void _loadPrefs() {
    final p = _prefs;
    if (p == null) return;
    _enabled = p.getBool(_prefEnabled) ?? true;
    _style = p.getString(_prefStyle) ?? 'casual';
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

  Future<void> _handleMissedCall(Map<String, dynamic> data) async {
    if (!_enabled) {
      debugPrint('CallMonitor: disabled, skipping');
      return;
    }

    // Debounce: skip if we just handled a missed call within cooldown
    final now = DateTime.now();
    if (now.difference(_lastHandledAt) < _cooldown) {
      debugPrint('CallMonitor: cooldown active — skipping');
      return;
    }
    _lastHandledAt = now;

    final number = data['number'] as String? ?? '';
    if (number.isEmpty) return;

    debugPrint('CallMonitor: missed call from $number');

    if (_respectDnd) {
      try {
        final dnd = await AndroidBridge.instance.isDndActive();
        if (dnd) {
          debugPrint('CallMonitor: DND active, skipping');
          return;
        }
      } catch (_) {}
    }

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
              callerName = c.displayName ?? number;
              break;
            }
          }
          if (callerName != number) break;
        }
      }
    } catch (_) {
      // FlutterContacts may throw PlatformException or NoSuchMethodError on some devices
    }

    if (!_enabled) return;

    if (_delaySec > 0) {
      final cancelled = await _waitWithCancellation(Duration(seconds: _delaySec));
      if (cancelled) {
        debugPrint('CallMonitor: cancelled during delay');
        return;
      }
    }

    if (!_enabled) return;

    final message = await _generateMissedCallMessage(callerName, number);
    if (message.isEmpty) return;

    await AndroidBridge.instance.sendSms(
      number: number,
      body: message,
    );

    _openWhatsApp(number, message);

    if (_logChat) {
      _logToChat(callerName, number);
    }
  }

  /// Waits for [duration] and returns true if cancelled.
  Future<bool> _waitWithCancellation(Duration duration) async {
    try {
      await Future.any([
        Future.delayed(duration),
        _cancelCompleter.future,
      ]);
      return !_initialized;
    } catch (_) {
      return true;
    }
  }

  Future<bool> _ensureContactsPermission() async {
    if (_contactsPermissionCached) {
      return _contactsPermStatus == PermissionStatus.granted ||
          _contactsPermStatus == PermissionStatus.limited;
    }
    final status = await FlutterContacts.permissions.request(
      PermissionType.read,
    );
    _contactsPermissionCached = true;
    _contactsPermStatus = status;
    return status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
  }

  Future<String> _generateMissedCallMessage(
    String callerName,
    String number,
  ) async {
    try {
      final api = ApiService();
      if (!api.hasApiKey) return _defaultMessage(callerName);

      final styleGuide = _stylePrompt(_style);

      final response = await api.sendConversation([
        {
          'role': 'system',
          'content': 'You are a polite AI assistant. $styleGuide'
              ' No markdown, no quotes, no formatting. Just plain text.',
        },
        {
          'role': 'user',
          'content': 'Caller: $callerName ($number). Generate a missed-call reply.',
        },
      ]);

      return response.trim();
    } catch (_) {
      return _defaultMessage(callerName);
    }
  }

  String _stylePrompt(String style) {
    switch (style) {
      case 'formal':
        return 'Generate a formal, professional SMS message (max 2 sentences)'
            ' apologizing for missing the call and stating you will return it shortly.';
      case 'waifu':
        return 'Generate a cute, affectionate SMS message (max 2 sentences)'
            ' in a warm anime-girl style, apologizing for missing the call.';
      default:
        return 'Generate a short, natural SMS message (max 2 sentences)'
            ' telling the caller that you missed their call and are currently busy.'
            ' Say you\'ll call them back later. Use the caller\'s name if known.'
            ' Be warm but brief.';
    }
  }

  String _defaultMessage(String callerName) {
    return 'Sorry $callerName, I missed your call. I\'m busy right now — I\'ll call you back later. Thanks!';
  }

  Future<void> _openWhatsApp(String number, String message) async {
    try {
      final cleanNum = number.replaceAll(RegExp(r'[^\d+]'), '');
      final encoded = Uri.encodeQueryComponent(message);
      final uri = Uri.parse('https://wa.me/$cleanNum?text=$encoded');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('CallMonitor: WhatsApp launch failed: $e');
    }
  }

  Future<void> _logToChat(String callerName, String number) async {
    try {
      final displayName = callerName != number
          ? callerName
          : '${number.substring(0, number.length > 4 ? number.length - 4 : 0)}****';
      final msg = ChatMessage(
        role: 'system',
        content: '📞 Auto-replied to missed call from $displayName',
        timestamp: DateTime.now(),
      );
      await FirestoreService().addMessage(msg);
    } catch (e) {
      debugPrint('CallMonitor: chat log failed: $e');
    }
  }
}
