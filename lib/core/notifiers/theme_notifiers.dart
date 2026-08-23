import 'package:anime_waifu/config/app_themes.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

/// Global theme notifiers — shared across the app.
///
/// Widgets should prefer `context.watch<ThemeProvider>()` or
/// `context.read<ThemeProvider>()` for theme mode reads/writes.
/// These ValueNotifiers exist for backward compatibility with
/// `ValueListenableBuilder` patterns (e.g. animated backgrounds).
const AppThemeMode defaultThemeMode = AppThemeMode.zeroTwo;

final ValueNotifier<AppThemeMode> themeNotifier =
    ValueNotifier(defaultThemeMode);

