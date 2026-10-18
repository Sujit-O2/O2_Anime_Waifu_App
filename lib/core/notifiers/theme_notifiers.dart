import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
// ignore: unnecessary_import — ValueNotifier also via widgets, keep explicit for clarity
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Global theme notifiers — shared across the app.
///
/// #50 Top-level ValueNotifiers are global mutable state — retained for
/// backward compatibility but new code should use [ThemeProvider] via Provider.
/// This file documents the migration path and provides an InheritedWidget wrapper.
///
/// Migration: `ValueListenableBuilder(valueListenable: themeNotifier)` →
/// `Consumer<ThemeProvider>` or `context.watch<ThemeProvider>().mode`.
/// For testing, override via `Provider<ThemeProvider>` in widget tree instead of
/// mutating the global notifier. The notifier is kept in sync by
/// `_VoiceAiAppState._syncThemeNotifiers()` and will be removed once all
/// `ValueListenableBuilder` call-sites are migrated (see ALL_ISSUES #50).
///
/// Widgets should prefer `context.watch<ThemeProvider>()` or
/// `context.read<ThemeProvider>()` for theme mode reads/writes.
/// These ValueNotifiers exist for backward compatibility with
/// `ValueListenableBuilder` patterns (e.g. animated backgrounds).

const AppThemeMode defaultThemeMode = AppThemeMode.zeroTwo;

final ValueNotifier<AppThemeMode> themeNotifier = ValueNotifier(
  defaultThemeMode,
);

/// InheritedWidget wrapper that exposes [themeNotifier] via Provider tree.
/// Prefer `context.watch<ThemeProvider>()` — this wrapper exists to document
/// the Provider alternative and to allow test overrides.
class ThemeNotifierScope extends InheritedWidget {
  final ValueNotifier<AppThemeMode> notifier;
  const ThemeNotifierScope({
    super.key,
    required this.notifier,
    required super.child,
  });
  static ThemeNotifierScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeNotifierScope>();
  static ValueNotifier<AppThemeMode> of(BuildContext context) =>
      maybeOf(context)?.notifier ?? themeNotifier;
  @override
  bool updateShouldNotify(covariant ThemeNotifierScope oldWidget) =>
      oldWidget.notifier != notifier;
}

/// Helper to provide theme via Provider for tests / new code.
Widget wrapWithThemeProvider(Widget child, ThemeProvider provider) {
  return ChangeNotifierProvider<ThemeProvider>.value(
    value: provider,
    child: child,
  );
}
