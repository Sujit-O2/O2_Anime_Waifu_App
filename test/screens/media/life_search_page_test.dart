import 'dart:math' as math;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/screens/search/life_search_page.dart';
import 'package:anime_waifu/services/search/life_search_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

/// WCAG 2.1 relative luminance.
double _luminance(Color color) {
  double channel(double s) => s <= 0.04045
      ? s / 12.92
      : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color foreground, Color background) {
  final a = _luminance(foreground);
  final b = _luminance(background);
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Paints `foreground` over an opaque `background` (SRC over DST).
Color _over(Color foreground, Color background) {
  final alpha = foreground.a;
  return Color.alphaBlend(
    foreground.withValues(alpha: alpha),
    background,
  );
}

Color _textColorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!.color!;

Future<void> _pumpSearch(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(theme: theme, home: const LifeSearchPage()),
  );
  await tester.pump();
}

void main() {
  // The page resolves the service through the locator; the real singleton
  // degrades to "no index" without sqflite, which is exactly the plugin-free
  // path we want here.
  setUp(() {
    if (!di.sl.isRegistered<LifeSearchService>()) {
      di.sl.registerSingleton<LifeSearchService>(LifeSearchService.instance);
    }
  });

  testWidgets('life search renders in the light theme without overflow',
      (WidgetTester tester) async {
    final theme = AppThemes.getLightTheme(AppThemeMode.zeroTwo);
    await _pumpSearch(tester, theme);

    expect(tester.takeException(), isNull);
    expect(find.text('LIFE SEARCH'), findsOneWidget);
    expect(find.text('Find that restaurant from Sunday'), findsOneWidget);
    expect(find.text('Try "restaurant last Sunday"'), findsOneWidget);

    // Filter chips are all present.
    for (final chip in const <String>[
      'All',
      'Photos',
      'Files',
      'Calendar',
      'Contacts',
      'Notes',
    ]) {
      expect(find.text(chip), findsOneWidget, reason: 'missing chip $chip');
    }
  });

  testWidgets('S18: light theme keeps every label readable',
      (WidgetTester tester) async {
    final theme = AppThemes.getLightTheme(AppThemeMode.zeroTwo);
    await _pumpSearch(tester, theme);

    final colors = theme.colorScheme;
    final tokens = theme.extension<AppDesignTokens>()!;
    final background = theme.scaffoldBackgroundColor;

    // Title + subtitle sit directly on the scaffold background.
    expect(
      _contrast(_textColorOf(tester, 'LIFE SEARCH'), background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(_textColorOf(tester, 'Find that restaurant from Sunday'), background),
      greaterThanOrEqualTo(4.5),
    );

    // Unselected chip: label over (chip fill over the scaffold).
    final chipFill = _over(
      colors.surfaceContainerHighest.withValues(alpha: 0.6),
      background,
    );
    for (final chip in const <String>[
      'Photos',
      'Files',
      'Calendar',
      'Contacts',
      'Notes',
    ]) {
      final label = _textColorOf(tester, chip);
      expect(
        _contrast(label, chipFill),
        greaterThanOrEqualTo(4.5),
        reason: 'chip "$chip" label $label is unreadable on $chipFill',
      );
      // S18: no hardcoded white left anywhere on the page.
      expect(label, isNot(const Color(0xFFFFFFFF)));
    }

    // Selected chip: accent label over accent-tinted fill.
    await tester.tap(find.text('Photos'));
    await tester.pump();
    final selectedLabel = _textColorOf(tester, 'Photos');
    expect(selectedLabel, isNot(_textColorOf(tester, 'Files')));
    expect(
      selectedLabel,
      isNot(LauncherColors.cyan),
      reason: 'S18: the raw launcher cyan is unreadable on light surfaces',
    );
    final selectedFill = _over(selectedLabel.withValues(alpha: 0.16), background);
    expect(_contrast(selectedLabel, selectedFill), greaterThanOrEqualTo(4.5));

    // S18: nothing on the page is painted pure white in a light theme, except
    // the "Search" CTA label, which sits on the saturated accent gradient in
    // both themes (white-on-accent is legible either way).
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      if (text.data == 'Search') continue;
      final color = text.style?.color;
      if (color == null) continue;
      expect(
        color,
        isNot(const Color(0xFFFFFFFF)),
        reason: 'hardcoded white text "${text.data}" in the light theme',
      );
    }
    for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
      expect(
        icon.color != Colors.white,
        isTrue,
        reason: 'hardcoded white icon ${icon.icon} in the light theme',
      );
    }

    // Token-driven colours are the ones in use.
    expect(_textColorOf(tester, 'LIFE SEARCH'), colors.onSurface);
    expect(
      _textColorOf(tester, 'Find that restaurant from Sunday'),
      tokens.textMuted,
    );
  });

  testWidgets('dark theme keeps the untouched neon launcher accent',
      (WidgetTester tester) async {
    final theme = AppThemes.getDarkTheme(AppThemeMode.zeroTwo);
    await _pumpSearch(tester, theme);

    await tester.tap(find.text('Photos'));
    await tester.pump();

    // S18: the brand cyan is only darkened for light themes, so the neon look
    // on dark surfaces is bit-for-bit what it was before.
    expect(_textColorOf(tester, 'Photos'), LauncherColors.cyan);
    expect(_textColorOf(tester, 'LIFE SEARCH'), theme.colorScheme.onSurface);
  });

  tearDown(() async {
    if (GetIt.I.isRegistered<LifeSearchService>()) {
      await GetIt.I.unregister<LifeSearchService>();
    }
  });
}
