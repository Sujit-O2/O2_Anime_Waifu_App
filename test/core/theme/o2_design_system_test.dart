import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/theme/o2_theme_facade.dart';
import 'package:anime_waifu/core/theme/app_contrast.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/common/async_button.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

void main() {
  group('T09 — O2Colors Semantic Contract', () {
    test('textPrimary on background meets WCAG AA text contrast (>= 4.5:1)', () {
      final ratio = AppContrast.ratio(O2Colors.textPrimary, O2Colors.background);
      expect(ratio, greaterThanOrEqualTo(AppContrast.aaText));
    });

    test('textPrimary on surface meets WCAG AA text contrast (>= 4.5:1)', () {
      final ratio = AppContrast.ratio(O2Colors.textPrimary, O2Colors.surface);
      expect(ratio, greaterThanOrEqualTo(AppContrast.aaText));
    });

    test('textPrimary on surfaceElevated meets WCAG AA text contrast (>= 4.5:1)', () {
      final ratio = AppContrast.ratio(O2Colors.textPrimary, O2Colors.surfaceElevated);
      expect(ratio, greaterThanOrEqualTo(AppContrast.aaText));
    });

    test('textSecondary on background meets WCAG AA graphic contrast (>= 3.0:1)', () {
      final ratio = AppContrast.ratio(O2Colors.textSecondary, O2Colors.background);
      expect(ratio, greaterThanOrEqualTo(AppContrast.aaLarge));
    });

    test('alpha semantic text colors meet AA after compositing', () {
      for (final Color text in <Color>[
        O2Colors.textSecondary,
        O2Colors.textMuted,
      ]) {
        expect(
          AppContrast.effectiveRatio(text, O2Colors.surface),
          greaterThanOrEqualTo(AppContrast.aaText),
        );
      }
    });

    test('all required semantic color tokens exist', () {
      final required = <Color>[
        O2Colors.background,
        O2Colors.surface,
        O2Colors.surfaceElevated,
        O2Colors.primaryAccent,
        O2Colors.secondaryAccent,
        O2Colors.success,
        O2Colors.warning,
        O2Colors.error,
        O2Colors.textPrimary,
        O2Colors.textSecondary,
        O2Colors.textMuted,
        O2Colors.outline,
        O2Colors.outlineStrong,
        O2Colors.textDisabled,
        O2Colors.disabledSurface,
        O2Colors.disabledOutline,
        O2Colors.disabledAccent,
      ];
      for (final color in required) {
        expect(color, isNotNull);
      }
      expect(O2Colors.disabledAccent, isNot(O2Colors.primaryAccent));
      expect(O2Colors.textDisabled, isNot(O2Colors.textPrimary));
    });
  });

  group('T10 — O2Spacing & O2Radii Scales', () {
    test('all spacing tokens are multiples of 4dp grid unit', () {
      const tokens = [
        O2Spacing.xxs,
        O2Spacing.xs,
        O2Spacing.sm,
        O2Spacing.md,
        O2Spacing.lg,
        O2Spacing.xl,
        O2Spacing.xxl,
        O2Spacing.xxxl,
      ];
      for (final t in tokens) {
        expect(t % 4.0, equals(0.0), reason: '$t must be a multiple of 4');
      }
    });

    test('radii scale is strictly increasing', () {
      expect(O2Radii.xs, lessThan(O2Radii.sm));
      expect(O2Radii.sm, lessThan(O2Radii.md));
      expect(O2Radii.md, lessThan(O2Radii.lg));
      expect(O2Radii.lg, lessThan(O2Radii.xl));
      expect(O2Radii.xl, lessThan(O2Radii.xxl));
      expect(O2Radii.xxl, lessThan(O2Radii.pill));
    });
  });

  group('T11 — O2Typography Scale', () {
    test('typography styles return non-null styles with Outfit font family', () {
      final display = O2Typography.display();
      final headline = O2Typography.headline();
      final title = O2Typography.title();
      final section = O2Typography.section();
      final body = O2Typography.body();
      final caption = O2Typography.caption();
      final overline = O2Typography.overline();

      expect(display.fontSize, equals(32.0));
      expect(headline.fontSize, equals(24.0));
      expect(title.fontSize, equals(20.0));
      expect(section.fontSize, equals(16.0));
      expect(body.fontSize, equals(14.0));
      expect(caption.fontSize, equals(12.0));
      expect(overline.fontSize, equals(10.0));

      expect(display.fontFamily, contains('Outfit'));
      expect(title.fontFamily, contains('Outfit'));
      expect(body.fontFamily, contains('Outfit'));
    });
  });

  group('T12 — O2Dimensions Constraints', () {
    test('minimum touch target meets accessibility standard (>= 48dp)', () {
      expect(O2Dimensions.minTouchTarget, greaterThanOrEqualTo(48.0));
    });

    test('button heights are structured (sm < md < lg)', () {
      expect(O2Dimensions.buttonHeightSm, lessThan(O2Dimensions.buttonHeightMd));
      expect(O2Dimensions.buttonHeightMd, lessThan(O2Dimensions.buttonHeightLg));
    });

    test('all button heights meet the 48dp minimum touch target', () {
      final heights = <double>[
        O2Dimensions.buttonHeightSm,
        O2Dimensions.buttonHeightMd,
        O2Dimensions.buttonHeightLg,
      ];
      for (final height in heights) {
        expect(
          height,
          greaterThanOrEqualTo(O2Dimensions.minTouchTarget),
          reason: '$height must be at least 48dp',
        );
      }
    });

    test('icon sizes are structured (sm < md < lg < xl)', () {
      expect(O2Dimensions.iconSm, lessThan(O2Dimensions.iconMd));
      expect(O2Dimensions.iconMd, lessThan(O2Dimensions.iconLg));
      expect(O2Dimensions.iconLg, lessThan(O2Dimensions.iconXl));
    });
  });

  group('T13, T15 — Elevation and Motion', () {
    test('elevation presets produce non-empty shadows with proper opacity', () {
      final subtle = O2Elevation.subtle(Colors.black);
      final raised = O2Elevation.raised(Colors.black);
      final overlay = O2Elevation.overlay(Colors.black);
      final glow = O2Elevation.activeGlow(O2Colors.primaryAccent);

      expect(subtle, isNotEmpty);
      expect(raised, isNotEmpty);
      expect(overlay, isNotEmpty);
      expect(glow, isNotEmpty);
    });

    test('motion durations are strictly ordered (fast < normal < slow)', () {
      expect(O2Motion.fast, lessThan(O2Motion.normal));
      expect(O2Motion.normal, lessThan(O2Motion.slow));
    });

    test('entrance duration and curve presets are canonical', () {
      expect(O2Motion.entrance, greaterThan(O2Motion.fast));
      expect(O2Motion.entrance, lessThan(O2Motion.slow));
      expect(O2Motion.standard, same(Curves.easeOutCubic));
      expect(O2Motion.emphasis, same(Curves.easeInOutCubic));
      expect(O2Motion.decelerate, same(Curves.decelerate));
      expect(O2Motion.spring, same(Curves.elasticOut));
    });
  });

  group('T14 — O2Facade Context Integration', () {
    testWidgets('context.o2 provides theme tokens cleanly', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.getTheme(AppThemeMode.zeroTwo),
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final o2 = capturedContext.o2;
      expect(o2.surface, isNotNull);
      expect(o2.primaryAccent, isNotNull);
      expect(o2.textPrimary, isNotNull);
      expect(o2.outline, isNotNull);
      expect(o2.disabledSurface, equals(O2Colors.disabledSurface));
      expect(o2.disabledOutline, equals(O2Colors.disabledOutline));
      expect(o2.disabledAccent, equals(O2Colors.disabledAccent));
      expect(o2.isDark, isTrue);
      expect(o2.radiusCard, equals(20.0));
    });

    testWidgets('context.o2 exposes scaffold background and O2Motion tokens', (tester) async {
      late BuildContext capturedContext;
      final theme = AppThemes.getTheme(AppThemeMode.zeroTwo);

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final o2 = capturedContext.o2;
      expect(o2.background, equals(theme.scaffoldBackgroundColor));
      expect(o2.background, isNot(theme.colorScheme.surface));
      expect(o2.animFast, equals(O2Motion.fast));
      expect(o2.animNormal, equals(O2Motion.normal));
      expect(o2.animSlow, equals(O2Motion.slow));
      expect(o2.motionFast, equals(O2Motion.fast));
      expect(o2.motionNormal, equals(O2Motion.normal));
      expect(o2.motionSlow, equals(O2Motion.slow));
      expect(o2.motionEntrance, equals(O2Motion.entrance));
      expect(o2.curveStandard, same(O2Motion.standard));
      expect(o2.curveEmphasis, same(O2Motion.emphasis));
      expect(o2.curveDecelerate, same(O2Motion.decelerate));
      expect(o2.curveSpring, same(O2Motion.spring));
    });

    testWidgets('context.o2 falls back safely without a MaterialApp', (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(
        Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      );

      final o2 = capturedContext.o2;
      expect(o2.surface, equals(AppDesignTokens.fallback().panel));
      expect(o2.background, isNotNull);
      expect(o2.motionFast, equals(O2Motion.fast));
    });
  });

  group('T16 — Design System Contract', () {
    test('button variants meet minimum touch target', () {
      final scheme = AppThemes.getTheme(AppThemeMode.zeroTwo).colorScheme;
      final styles = [
        O2Buttons.primary(scheme),
        O2Buttons.secondary(scheme),
        O2Buttons.text(scheme),
      ];
      for (final style in styles) {
        expect(
          style.minimumSize?.resolve(<WidgetState>{})?.height ?? 0,
          greaterThanOrEqualTo(O2Dimensions.minTouchTarget),
        );
      }
    });

    test('text button minimum width stays finite for Row and Wrap layouts', () {
      final scheme = AppThemes.getTheme(AppThemeMode.zeroTwo).colorScheme;
      final size = O2Buttons.text(
        scheme,
      ).minimumSize?.resolve(<WidgetState>{});
      expect(size, isNotNull);
      expect(size!.width.isFinite, isTrue);
    });

    test('card and divider rules use calm defaults', () {
      final scheme = AppThemes.getTheme(AppThemeMode.zeroTwo).colorScheme;
      final calm = O2CardRules.calm(
        surface: O2Colors.surface,
        outline: O2Colors.outline,
      );
      expect(calm.borderRadius, equals(O2Radii.cardRadius));
      expect(calm.boxShadow, equals(O2Elevation.subtle(Colors.black)));

      final divider = O2CardRules.horizontal(scheme);
      expect(divider.height, equals(1));
      expect(divider.thickness, equals(1));
    });

    test('horizontal divider does not double-apply outline alpha', () {
      final scheme = AppThemes.getTheme(AppThemeMode.zeroTwo).colorScheme;
      final divider = O2CardRules.horizontal(scheme);

      expect(scheme.outline.alpha, lessThan(255));
      expect(divider.color, equals(scheme.outline));
    });

    testWidgets('shared buttons use O2 spacing and tap targets', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.getTheme(AppThemeMode.zeroTwo),
          home: Scaffold(
            body: Center(
              child: AsyncButton(onPressed: () async {}, label: 'Save'),
            ),
          ),
        ),
      );

      final asyncContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AsyncButton),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        asyncContainer.padding,
        const EdgeInsets.symmetric(
          horizontal: O2Spacing.md,
          vertical: O2Spacing.xs,
        ),
      );
      expect(
        tester.getSize(find.byType(AsyncButton)).height,
        greaterThanOrEqualTo(O2Dimensions.minTouchTarget),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.getTheme(AppThemeMode.zeroTwo),
          home: Scaffold(
            body: Center(
              child: PremiumButton(text: 'Save', onPressed: () {}),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(PremiumButton)).height,
        greaterThanOrEqualTo(O2Dimensions.minTouchTarget),
      );
    });
  });
}
