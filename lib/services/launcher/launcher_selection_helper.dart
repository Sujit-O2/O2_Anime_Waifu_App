import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/widgets/launcher_selection_dialog.dart';

export 'package:anime_waifu/widgets/launcher_selection_dialog.dart'
    show LauncherSelectionDialog;

/// LauncherSelectionHelper — Prompts user to set O2 Launcher as default.
///
/// Shows a one-time dialog on first launch explaining that O2 Launcher
/// can be set as the default home screen. Opens Android home settings
/// when the user taps "Set as Default".
class LauncherSelectionHelper {
  LauncherSelectionHelper._();
  static final LauncherSelectionHelper instance = LauncherSelectionHelper._();

  static const _shownKey = 'o2_launcher_selection_shown';
  bool _shown = false;

  /// Check if we should show the launcher selection prompt.
  Future<bool> shouldShow() async {
    if (_shown) return false;
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_shownKey) ?? false);
  }

  /// Mark the prompt as shown (permanently).
  Future<void> markShown() async {
    _shown = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shownKey, true);
  }

  /// Show the launcher selection dialog.
  /// Returns true if user acknowledged, false if dismissed.
  Future<bool> showIfNeeded(BuildContext context) async {
    if (!await shouldShow()) return false;
    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => LauncherSelectionDialog(
        onSetDefault: () {
          unawaited(openHomeSettings());
        },
      ),
    );

    await markShown();
    return result ?? false;
  }

  /// Open Android home settings directly.
  static const _channel = MethodChannel('com.o2launcher/bridge');

  Future<void> openHomeSettings() async {
    try {
      await _channel.invokeMethod('openHomeSettings');
    } catch (e, st) {
      AppLogger.warn('LauncherSelection', 'openHomeSettings failed: $e', e, st);
      // Fallback: try via Settings intent
      try {
        await _channel.invokeMethod('openApp', {
          'packageName': 'com.android.settings',
        });
      } catch (e, st) {
        AppLogger.warn(
          'LauncherSelection',
          'Fallback Settings intent failed: $e',
          e,
          st,
        );
      }
    }
  }
}
