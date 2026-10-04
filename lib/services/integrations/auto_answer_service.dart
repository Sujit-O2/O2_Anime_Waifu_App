import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wraps the native Auto-Answer Accessibility Service.
///
/// Auto-answering requires TWO things to be on:
///   1. The app-level toggle (persisted here + mirrored to native prefs).
///   2. The user enabling the Accessibility Service in system settings.
///
/// `requestPermissions()` only opens the Accessibility settings screen — the
/// user must flip the switch there; that cannot be done programmatically.
///
/// When [contactsOnly] is on, only calls from saved contacts are answered
/// (needs READ_PHONE_NUMBERS + READ_CONTACTS, requested via
/// [requestAutoAnswerPermissions]).
class AutoAnswerService {
  AutoAnswerService._();
  static final AutoAnswerService instance = AutoAnswerService._();

  static const _prefEnabled = 'auto_answer_enabled_v1';
  static const _prefDelay = 'auto_answer_delay_ms_v1';
  static const _prefContactsOnly = 'auto_answer_contacts_only_v1';

  bool _enabled = false;
  int _delayMs = 1500;
  bool _contactsOnly = false;

  bool get enabled => _enabled;
  int get delayMs => _delayMs;
  bool get contactsOnly => _contactsOnly;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefEnabled) ?? false;
    _delayMs = prefs.getInt(_prefDelay) ?? 1500;
    _contactsOnly = prefs.getBool(_prefContactsOnly) ?? false;
  }

  Future<bool> isAccessibilityEnabled() =>
      // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.isAccessibilityServiceEnabled();

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, value);
    await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.setAutoAnswerEnabled(value);
  }

  Future<void> setDelayMs(int ms) async {
    _delayMs = ms;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefDelay, ms);
    await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.setAutoAnswerDelayMs(ms);
  }

  Future<void> setContactsOnly(bool value) async {
    _contactsOnly = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefContactsOnly, value);
    await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.setAutoAnswerContactsOnly(value);
    // The contacts filter needs runtime access to the number + contacts.
    if (value) await requestAutoAnswerPermissions();
  }

  /// Requests the runtime permissions needed for the contacts-only filter.
  Future<Map<String, bool>> requestAutoAnswerPermissions() =>
      // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.requestAutoAnswerPermissions();

  /// Opens the Accessibility settings screen so the user can enable the service.
  Future<void> requestPermissions() async {
    await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openAccessibilitySettings();
  }
}
