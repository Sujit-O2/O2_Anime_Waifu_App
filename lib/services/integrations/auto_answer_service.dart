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
class AutoAnswerService {
  AutoAnswerService._();
  static final AutoAnswerService instance = AutoAnswerService._();

  static const _prefEnabled = 'auto_answer_enabled_v1';
  static const _prefDelay = 'auto_answer_delay_ms_v1';

  bool _enabled = false;
  int _delayMs = 1500;

  bool get enabled => _enabled;
  int get delayMs => _delayMs;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefEnabled) ?? false;
    _delayMs = prefs.getInt(_prefDelay) ?? 1500;
  }

  Future<bool> isAccessibilityEnabled() =>
      AndroidBridge.instance.isAccessibilityServiceEnabled();

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, value);
    await AndroidBridge.instance.setAutoAnswerEnabled(value);
  }

  Future<void> setDelayMs(int ms) async {
    _delayMs = ms;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefDelay, ms);
    await AndroidBridge.instance.setAutoAnswerDelayMs(ms);
  }

  /// Opens the Accessibility settings screen so the user can enable the service.
  Future<void> requestPermissions() async {
    await AndroidBridge.instance.openAccessibilitySettings();
  }
}
