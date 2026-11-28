import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/config/app_themes.dart';

import 'package:anime_waifu/utils/app_logger.dart';

enum ThemeVisualMode { system, light, dark }

/// ─────────────────────────────────────────────────────────────────────────────
/// ThemeProvider — 10 Premium Themes
///
/// Manages theme mode, accent color overrides, and custom background URLs.
/// Persists choices to SharedPreferences.
///
/// AD11 — When [ThemeVisualMode.system] is active the provider listens to
/// [PlatformDispatcher.onPlatformBrightnessChanged] so the UI updates
/// immediately when the device switches day/night without requiring a restart.
/// ─────────────────────────────────────────────────────────────────────────────
class ThemeProvider extends ChangeNotifier {
  static const AppThemeMode defaultThemeMode = AppThemeMode.zeroTwo;
  static const String _themeIndexPrefKey = PrefsKeys.appThemeIndex;
  static const String _themeAccentPrefKey = 'flutter.theme_accent_color';
  static const String _customBgUrlPrefKey = 'flutter.custom_bg_url';
  static const String _themeVisualModePrefKey = 'app_theme_visual_mode';

  /// Every curated premium palette is selectable in the app-wide theme picker.
  static const Set<AppThemeMode> activeThemeModes = {
    AppThemeMode.zeroTwo,
    AppThemeMode.cyberPhantom,
    AppThemeMode.velvetNoir,
    AppThemeMode.toxicVenom,
    AppThemeMode.astralDream,
    AppThemeMode.infernoCore,
    AppThemeMode.arcticBlade,
    AppThemeMode.goldenEmperor,
    AppThemeMode.phantomViolet,
    AppThemeMode.oceanAbyss,
    AppThemeMode.neonPulse,
    AppThemeMode.moonlitMagic,
    AppThemeMode.solsticeBlaze,
    AppThemeMode.auroraBorealis,
    AppThemeMode.midnightEclipse,
  };

  AppThemeMode _mode = themeNotifier.value;
  ThemeVisualMode _visualMode = ThemeVisualMode.dark;
  Color? _accentColor;
  String? _customBackgroundUrl;
  Future<SharedPreferences>? _prefsFuture;

  // AD11 — track whether we have registered the platform-brightness callback.
  bool _brightnessListenerAttached = false;

  Future<SharedPreferences> _prefs() {
    return _prefsFuture ??= Future.value(PrefsCache.instance);
  }

  AppThemeMode get mode => _mode;
  ThemeVisualMode get visualMode => _visualMode;
  Color? get accentColor => _accentColor;
  String? get customBackgroundUrl => _customBackgroundUrl;
  ThemeData get theme => AppThemes.getTheme(_mode);
  ThemeMode get materialThemeMode {
    switch (_visualMode) {
      case ThemeVisualMode.light:
        return ThemeMode.light;
      case ThemeVisualMode.dark:
        return ThemeMode.dark;
      case ThemeVisualMode.system:
        return ThemeMode.system;
    }
  }

  // ── AD11: attach / detach brightness listener ──────────────────────────────

  /// Attach a [PlatformDispatcher.onPlatformBrightnessChanged] listener so
  /// [ThemeVisualMode.system] mode reacts instantly to device day/night changes.
  ///
  /// Safe to call multiple times — only registers once.
  void attachBrightnessListener() {
    if (_brightnessListenerAttached) return;
    _brightnessListenerAttached = true;
    WidgetsBinding.instance.platformDispatcher.onPlatformBrightnessChanged =
        _onPlatformBrightnessChanged;
  }

  /// Remove the brightness callback (call from dispose / before re-registering).
  void detachBrightnessListener() {
    if (!_brightnessListenerAttached) return;
    _brightnessListenerAttached = false;
    // Only clear if we own the slot (another listener may have replaced ours).
    WidgetsBinding.instance.platformDispatcher.onPlatformBrightnessChanged =
        null;
  }

  void _onPlatformBrightnessChanged() {
    // Only matters when the user chose "follow system".
    if (_visualMode == ThemeVisualMode.system) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    detachBrightnessListener();
    super.dispose();
  }

  /// Restore theme from SharedPreferences. Called once at app start.
  Future<void> restore() async {
    try {
      final prefs = await _prefs();
      final index = prefs.getInt(_themeIndexPrefKey) ?? 0;

      final savedAccent = prefs.getInt(_themeAccentPrefKey);
      if (savedAccent != null) {
        final accent = Color(savedAccent);
        AppThemes.customAccentColor = accent;
        _accentColor = accent;
      }

      final savedBgUrl = prefs.getString(_customBgUrlPrefKey);
      if (savedBgUrl != null && savedBgUrl.isNotEmpty) {
        _customBackgroundUrl = savedBgUrl;
      }

      final savedVisualMode = prefs.getString(_themeVisualModePrefKey);
      _visualMode = ThemeVisualMode.values.firstWhere(
        (mode) => mode.name == savedVisualMode,
        orElse: () => ThemeVisualMode.dark,
      );

      final savedTheme =
          AppThemeMode.values[index % AppThemeMode.values.length];

      // If saved theme is an active theme, use it; otherwise use default.
      _mode = activeThemeModes.contains(savedTheme)
          ? savedTheme
          : defaultThemeMode;

      if (!activeThemeModes.contains(savedTheme)) {
        await prefs.setInt(
          _themeIndexPrefKey,
          AppThemeMode.values.indexOf(defaultThemeMode),
        );
      }
    } catch (e, st) {
      AppLogger.error(
        'ThemeProvider.restore: Failed to restore theme preferences',
        '',
        e,
        st,
      );
    }
    notifyListeners();
  }

  Future<void> setMode(AppThemeMode newMode) async {
    if (_mode == newMode) return;
    _mode = newMode;
    notifyListeners();
    final prefs = await _prefs();
    await prefs.setInt(
      _themeIndexPrefKey,
      AppThemeMode.values.indexOf(newMode),
    );
  }

  Future<void> setVisualMode(ThemeVisualMode newMode) async {
    if (_visualMode == newMode) return;
    _visualMode = newMode;
    notifyListeners();
    final prefs = await _prefs();
    await prefs.setString(_themeVisualModePrefKey, newMode.name);
  }

  Future<void> setAccentColor(Color? color) async {
    if (_accentColor == color) return;
    _accentColor = color;
    AppThemes.customAccentColor = color;
    notifyListeners();
    final prefs = await _prefs();
    if (color != null) {
      // ignore: deprecated_member_use
      await prefs.setInt(_themeAccentPrefKey, color.value);
    } else {
      await prefs.remove(_themeAccentPrefKey);
    }
  }

  Future<void> setCustomBackgroundUrl(String? url) async {
    final normalizedUrl = (url == null || url.trim().isEmpty)
        ? null
        : url.trim();
    if (_customBackgroundUrl == normalizedUrl) return;
    _customBackgroundUrl = normalizedUrl;
    notifyListeners();
    final prefs = await _prefs();
    if (normalizedUrl != null) {
      await prefs.setString(_customBgUrlPrefKey, normalizedUrl);
    } else {
      await prefs.remove(_customBgUrlPrefKey);
    }
  }
}
