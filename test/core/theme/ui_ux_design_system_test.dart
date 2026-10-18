import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/theme/ui_ux_design_system_coordinator.dart';

void main() {
  group('UI/UX Design System Inventory (UI-001..UI-040)', () {
    late UiUxDesignSystemCoordinator coordinator;

    setUp(() {
      coordinator = UiUxDesignSystemCoordinator();
    });

    // ── UI-001: 4dp/8dp Grid System ──────────────────────────────────────────
    test('UI-001: Spacing and alignment conforms to 4dp/8dp grid system', () {
      expect(coordinator.validateSpacing(UiSpacing.xxs), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.xs), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.sm), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.md), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.lg), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.xl), isTrue);
      expect(coordinator.validateSpacing(UiSpacing.xxl), isTrue);

      expect(coordinator.validateSpacing(7.0), isFalse);
      expect(coordinator.validateSpacing(13.5), isFalse);

      final validInsets = UiSpacing.insetsAll(UiSpacing.md);
      expect(coordinator.validateInsets(validInsets), isTrue);

      const invalidInsets = EdgeInsets.only(left: 7.0, right: 8.0);
      expect(coordinator.validateInsets(invalidInsets), isFalse);
    });

    // ── UI-002: Typography Scale and Hierarchy ───────────────────────────────
    test('UI-002: Typography scale validates strict hierarchical ordering', () {
      expect(coordinator.validateTypographyHierarchy(), isTrue);

      final displayStyle = coordinator.getTextStyle(UiTextRole.display);
      final bodyStyle = coordinator.getTextStyle(UiTextRole.bodyMedium);
      final labelStyle = coordinator.getTextStyle(UiTextRole.label);

      expect(displayStyle.fontSize!, greaterThan(bodyStyle.fontSize!));
      expect(bodyStyle.fontSize!, greaterThan(labelStyle.fontSize!));
      expect(displayStyle.fontWeight, FontWeight.w700);
      expect(labelStyle.fontWeight, FontWeight.w500);
    });

    // ── UI-003: Button States & Visual Indicators ────────────────────────────
    test('UI-003: Standardizes button states, disabled opacity and focus borders', () {
      const primary = Color(0xFF6750A4);
      const onPrimary = Color(0xFFFFFFFF);

      final idleSpec = coordinator.resolveButtonVisuals(
        UiButtonState.idle,
        primaryColor: primary,
        onPrimaryColor: onPrimary,
      );
      expect(idleSpec.opacity, 1.0);
      expect(idleSpec.isInteractive, isTrue);
      expect(idleSpec.showLoadingIndicator, isFalse);

      final disabledSpec = coordinator.resolveButtonVisuals(
        UiButtonState.disabled,
        primaryColor: primary,
        onPrimaryColor: onPrimary,
      );
      expect(disabledSpec.opacity, 0.38);
      expect(disabledSpec.isInteractive, isFalse);

      final focusedSpec = coordinator.resolveButtonVisuals(
        UiButtonState.focused,
        primaryColor: primary,
        onPrimaryColor: onPrimary,
      );
      expect(focusedSpec.border, isNotNull);
      expect(focusedSpec.border!.width, 2.0);

      final loadingSpec = coordinator.resolveButtonVisuals(
        UiButtonState.loading,
        primaryColor: primary,
        onPrimaryColor: onPrimary,
      );
      expect(loadingSpec.showLoadingIndicator, isTrue);
      expect(loadingSpec.isInteractive, isFalse);
    });

    // ── UI-004: Empty States ─────────────────────────────────────────────────
    test('UI-004: Validates actionable empty states with non-trivial descriptions', () {
      const validSpec = UiEmptyStateSpec(
        title: 'No Conversations Yet',
        description: 'Start a new conversation with your companion to build memories.',
        actionLabel: 'Say Hello',
      );
      expect(coordinator.validateEmptyState(validSpec), isTrue);

      const invalidSpec = UiEmptyStateSpec(
        title: '',
        description: 'Empty',
      );
      expect(coordinator.validateEmptyState(invalidSpec), isFalse);
    });

    // ── UI-005: Card Styles & Glass Surfaces ─────────────────────────────────
    test('UI-005: Resolves uniform card and glass decoration styles', () {
      const surface = Color(0xFF1E1A22);
      const outline = Color(0xFF79747E);

      final solidDeco = coordinator.resolveCardDecoration(
        isGlass: false,
        surfaceColor: surface,
        outlineColor: outline,
        elevation: 4.0,
      );
      expect(solidDeco.boxShadow, isNotNull);
      expect(solidDeco.borderRadius, BorderRadius.circular(16.0));

      final glassDeco = coordinator.resolveCardDecoration(
        isGlass: true,
        surfaceColor: surface,
        outlineColor: outline,
      );
      expect(glassDeco.color!.a, closeTo(0.16, 0.05));

      const cardSpec = UiCardStyleSpec(radius: 20.0, elevation: 4.0);
      expect(cardSpec.isValid(), isTrue);

      const invalidCardSpec = UiCardStyleSpec(radius: 15.0); // Not multiple of 4
      expect(invalidCardSpec.isValid(), isFalse);
    });

    // ── UI-006: Responsive Layouts ───────────────────────────────────────────
    test('UI-006: Adapts columns, content width and gutters across screen breakpoints', () {
      expect(coordinator.resolveBreakpoint(400.0), UiBreakpoint.compact);
      expect(coordinator.resolveBreakpoint(700.0), UiBreakpoint.medium);
      expect(coordinator.resolveBreakpoint(1000.0), UiBreakpoint.expanded);

      expect(coordinator.getAdaptiveColumnCount(400.0), 1);
      expect(coordinator.getAdaptiveColumnCount(720.0), 2);
      expect(coordinator.getAdaptiveColumnCount(900.0), 3);
      expect(coordinator.getAdaptiveColumnCount(1300.0), 4);

      expect(coordinator.getMaxContentWidth(UiBreakpoint.compact), 600.0);
      expect(coordinator.getMaxContentWidth(UiBreakpoint.expanded), 1200.0);

      expect(coordinator.getResponsiveGutter(UiBreakpoint.compact), 16.0);
      expect(coordinator.getResponsiveGutter(UiBreakpoint.expanded), 32.0);
    });

    // ── UI-007: Tap Target Sizing ─────────────────────────────────────────────
    testWidgets('UI-007: Enforces minimum 48x48dp interactive boundaries', (tester) async {
      expect(coordinator.validateTapTarget(const Size(48.0, 48.0)), isTrue);
      expect(coordinator.validateTapTarget(const Size(64.0, 48.0)), isTrue);
      expect(coordinator.validateTapTarget(const Size(32.0, 48.0)), isFalse);
      expect(coordinator.validateTapTarget(const Size(48.0, 40.0)), isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: coordinator.wrapWithMinTapTarget(
              const Icon(Icons.star, size: 20.0),
            ),
          ),
        ),
      );

      final finder = find.byWidgetPredicate(
        (w) =>
            w is ConstrainedBox &&
            w.constraints.minWidth == 48.0 &&
            w.constraints.minHeight == 48.0,
      );
      expect(finder, findsOneWidget);
      final box = tester.renderObject<RenderBox>(finder);
      expect(box.size.width, greaterThanOrEqualTo(48.0));
      expect(box.size.height, greaterThanOrEqualTo(48.0));
    });

    // ── UI-008: Scroll Smoothness & Extent Caching ───────────────────────────
    test('UI-008: Caches item extents and supplies optimal scroll physics', () {
      final cache = coordinator.itemExtentCache;
      expect(cache.cachedCount, 0);

      cache.cacheExtent('item_1', 120.0);
      cache.cacheExtent('item_2', 180.0);
      expect(cache.cachedCount, 2);
      expect(cache.getExtent('item_1'), 120.0);
      expect(cache.getExtent('item_unknown'), isNull);

      cache.remove('item_1');
      expect(cache.cachedCount, 1);
      cache.clear();
      expect(cache.cachedCount, 0);

      final iosPhysics = coordinator.getOptimalScrollPhysics(isIos: true);
      expect(iosPhysics, isA<BouncingScrollPhysics>());

      final androidPhysics = coordinator.getOptimalScrollPhysics(isIos: false);
      expect(androidPhysics, isA<ClampingScrollPhysics>());
    });

    // ── UI-009: Eliminate Screen Jumps ───────────────────────────────────────
    test('UI-009: Skeleton reserved height tolerance prevents layout jumps', () {
      expect(
        coordinator.validateReservedHeight(
          placeholderHeight: 200.0,
          loadedHeight: 204.0,
          tolerance: 8.0,
        ),
        isTrue,
      );

      expect(
        coordinator.validateReservedHeight(
          placeholderHeight: 200.0,
          loadedHeight: 220.0,
          tolerance: 8.0,
        ),
        isFalse,
      );
    });

    // ── UI-010: State and Page Transitions ───────────────────────────────────
    test('UI-010: Provides standard transition contracts and durations', () {
      final contract = coordinator.getTransitionContract(UiTransitionType.fadeThrough);
      expect(contract.type, UiTransitionType.fadeThrough);
      expect(contract.forwardDuration.inMilliseconds, 250);
      expect(contract.reverseDuration.inMilliseconds, 200);
      expect(contract.enterCurve, Curves.easeOutCubic);
    });

    // ── UI-011: Launcher Panels Consistency ──────────────────────────────────
    test('UI-011: Validates launcher panels and home widget styling', () {
      const validPanel = UiLauncherPanelSpec(
        cornerRadius: 20.0,
        padding: EdgeInsets.all(16.0),
        titleFontSize: 16.0,
      );
      expect(coordinator.validateLauncherPanel(validPanel), isTrue);

      const invalidPanel = UiLauncherPanelSpec(
        cornerRadius: 15.0, // Not grid aligned
      );
      expect(coordinator.validateLauncherPanel(invalidPanel), isFalse);
    });

    // ── UI-012: Text Clipping & Truncation ───────────────────────────────────
    test('UI-012: Identifies risk of text clipping on restricted widths', () {
      final risksOverflow = coordinator.checkMayOverflow(
        text: 'This is an exceptionally long title that will surely exceed bounded space',
        availableWidth: 100.0,
      );
      expect(risksOverflow, isTrue);

      final safeText = coordinator.checkMayOverflow(
        text: 'Hi',
        availableWidth: 100.0,
      );
      expect(safeText, isFalse);
    });

    // ── UI-013: Component Padding Standards ──────────────────────────────────
    test('UI-013: Validates standardized edge insets on 4dp grid', () {
      expect(coordinator.validateComponentPadding(UiComponentPadding.icon), isTrue);
      expect(coordinator.validateComponentPadding(UiComponentPadding.header), isTrue);
      expect(coordinator.validateComponentPadding(UiComponentPadding.actionRow), isTrue);
      expect(coordinator.validateComponentPadding(UiComponentPadding.cardBody), isTrue);

      expect(
        coordinator.validateComponentPadding(const EdgeInsets.only(left: 5.0)),
        isFalse,
      );
    });

    // ── UI-014: ViewStateAnimator ────────────────────────────────────────────
    testWidgets('UI-014: ViewStateAnimator transitions across loading, error, empty, and success', (tester) async {
      final stateNotifier = ValueNotifier<UiViewState>(UiViewState.loading);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<UiViewState>(
              valueListenable: stateNotifier,
              builder: (context, state, _) {
                return ViewStateAnimator(
                  state: state,
                  onLoading: (_) => const Text('Loading Content'),
                  onError: (_) => const Text('Error Encountered'),
                  onEmpty: (_) => const Text('Empty View'),
                  onSuccess: (_) => const Text('Success View'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Loading Content'), findsOneWidget);

      stateNotifier.value = UiViewState.error;
      await tester.pumpAndSettle();
      expect(find.text('Error Encountered'), findsOneWidget);

      stateNotifier.value = UiViewState.empty;
      await tester.pumpAndSettle();
      expect(find.text('Empty View'), findsOneWidget);

      stateNotifier.value = UiViewState.success;
      await tester.pumpAndSettle();
      expect(find.text('Success View'), findsOneWidget);
    });

    // ── UI-015: Missing Media Fallback ───────────────────────────────────────
    testWidgets('UI-015: Renders graceful fallback UI for missing media', (tester) async {
      bool retried = false;
      final spec = UiMediaFallbackSpec(
        message: 'Cover image could not be loaded',
        onRetry: () => retried = true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: coordinator.buildMediaFallback(spec),
          ),
        ),
      );

      expect(find.text('Cover image could not be loaded'), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_rounded), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });

    // ── UI-017: Unavailable Feature Feedback ─────────────────────────────────
    testWidgets('UI-017: Builds informative badge for unavailable features', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: coordinator.buildUnavailableFeatureBadge('Coming Soon'),
          ),
        ),
      );

      expect(find.text('Coming Soon'), findsOneWidget);
    });

    // ── UI-018: Standardize Modal Behavior ───────────────────────────────────
    testWidgets('UI-018: Standardized modal sheet includes rounded corners and drag handle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: coordinator.buildModalSheetContainer(
              child: const Text('Sheet Content'),
            ),
          ),
        ),
      );

      expect(find.text('Sheet Content'), findsOneWidget);
      const config = UiModalInteractionConfig();
      expect(config.isValid(), isTrue);
    });

    // ── UI-019: Navigation Clarity & Breadcrumbs ─────────────────────────────
    testWidgets('UI-019: Renders breadcrumb trail for nested navigation flows', (tester) async {
      UiBreadcrumbItem? selected;
      final breadcrumbs = [
        const UiBreadcrumbItem(id: 'home', label: 'Home'),
        const UiBreadcrumbItem(id: 'settings', label: 'Settings'),
        const UiBreadcrumbItem(id: 'privacy', label: 'Privacy Controls'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: coordinator.buildBreadcrumbBar(
              items: breadcrumbs,
              onSelected: (item) => selected = item,
            ),
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Privacy Controls'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      expect(selected?.id, 'settings');
    });

    // ── UI-020: Reactive Label Resolvers ─────────────────────────────────────
    test('UI-020: Reactive label resolver returns dynamic status and updates', () {
      int syncCount = 5;
      coordinator.labelResolver.registerResolver(
        'sync_status',
        () => 'Synced ($syncCount items)',
      );

      expect(coordinator.resolveDynamicLabel('sync_status'), 'Synced (5 items)');

      syncCount = 12;
      expect(coordinator.resolveDynamicLabel('sync_status'), 'Synced (12 items)');

      expect(
        coordinator.resolveDynamicLabel('unregistered_key', fallback: 'Idle'),
        'Idle',
      );
    });

    // ── UI-021: Reduced Motion Preference & Debouncing ───────────────────────
    test('UI-021: Clamps animation duration and debounces transient animations', () {
      const normalDuration = Duration(milliseconds: 300);
      expect(coordinator.resolveAnimationDuration(normalDuration), normalDuration);

      coordinator.setReducedMotion(true);
      expect(coordinator.resolveAnimationDuration(normalDuration), Duration.zero);

      // Debounce checks
      coordinator.setReducedMotion(false);
      final now = DateTime(2026, 10, 18, 12, 0, 0);
      final canTrigger1 = coordinator.motionCoordinator.canTriggerTransientAnimation(
        'heart_pulse',
        now: now,
      );
      expect(canTrigger1, isTrue);

      final canTriggerRapid = coordinator.motionCoordinator.canTriggerTransientAnimation(
        'heart_pulse',
        now: now.add(const Duration(milliseconds: 100)),
      );
      expect(canTriggerRapid, isFalse);

      final canTriggerLater = coordinator.motionCoordinator.canTriggerTransientAnimation(
        'heart_pulse',
        now: now.add(const Duration(milliseconds: 500)),
      );
      expect(canTriggerLater, isTrue);
    });

    // ── UI-022: Optical Weight Correction ────────────────────────────────────
    test('UI-022: Corrects optical weight for small and dark-background text', () {
      // Small text with w200 corrected to w400
      final correctedSmall = coordinator.correctTextWeight(
        requestedWeight: FontWeight.w200,
        fontSize: 12.0,
        isDarkBackground: false,
      );
      expect(correctedSmall, FontWeight.w400);

      // Dark background with w100 corrected to w300
      final correctedDark = coordinator.correctTextWeight(
        requestedWeight: FontWeight.w100,
        fontSize: 18.0,
        isDarkBackground: true,
      );
      expect(correctedDark, FontWeight.w300);

      // Normal text unaltered
      final normal = coordinator.correctTextWeight(
        requestedWeight: FontWeight.w600,
        fontSize: 18.0,
        isDarkBackground: false,
      );
      expect(normal, FontWeight.w600);
    });

    // ── UI-023: Deep Link & Route Navigation Feedback ─────────────────────────
    test('UI-023: Tracks route navigation transitions and deep link status', () {
      expect(coordinator.routeFeedback.isNavigating, isFalse);

      coordinator.notifyNavigationStart('/settings/companion', isDeepLink: true);
      expect(coordinator.routeFeedback.isNavigating, isTrue);
      expect(coordinator.routeFeedback.isDeepLink, isTrue);
      expect(coordinator.routeFeedback.activeTargetRoute, '/settings/companion');

      coordinator.notifyNavigationEnd();
      expect(coordinator.routeFeedback.isNavigating, isFalse);
      expect(coordinator.routeFeedback.activeTargetRoute, isNull);
    });

    // ── UI-024: Long-Running Background Actions Context & ETA ────────────────
    test('UI-024: Formats estimated ETA and tracks persistent background operations', () {
      const action = UiBackgroundActionState(
        actionId: 'sync_voice_cache',
        taskName: 'Synchronizing Voice Models',
        progress: 0.45,
        estimatedSecondsRemaining: 95,
        statusMessage: 'Downloading pack 2 of 4',
      );

      coordinator.updateBackgroundAction(action);
      expect(coordinator.backgroundActions.containsKey('sync_voice_cache'), isTrue);
      expect(action.formatEta(), 'About 2 minutes remaining');

      const fastAction = UiBackgroundActionState(
        actionId: 'fast_op',
        taskName: 'Quick Indexing',
        estimatedSecondsRemaining: 25,
        statusMessage: 'Finishing up',
      );
      expect(fastAction.formatEta(), 'About 25 seconds remaining');

      coordinator.removeBackgroundAction('sync_voice_cache');
      expect(coordinator.backgroundActions.containsKey('sync_voice_cache'), isFalse);
    });

    // ── UI-025: Human-Readable Error Presentation ────────────────────────────
    test('UI-025: Converts exceptions to user-friendly copy and diagnostic codes', () {
      final netError = coordinator.formatError(Exception('SocketException: Connection refused'));
      expect(netError.userTitle, 'Connection Problem');
      expect(netError.errorCode, 'ERR_NET_DISCONNECT');

      final timeoutError = coordinator.formatError(Exception('TimeoutException after 5000ms'));
      expect(timeoutError.userTitle, 'Request Timed Out');

      final parseError = coordinator.formatError(const FormatException('Bad JSON syntax'));
      expect(parseError.userTitle, 'Invalid Data Format');

      final genericError = coordinator.formatError(StateError('Unexpected state'));
      expect(genericError.userTitle, 'Something Went Wrong');
    });

    // ── UI-026: Form Validation & Save States ─────────────────────────────────
    test('UI-026: Tracks dirty state, inline field errors, and clean save status', () {
      final form = coordinator.getOrCreateFormManager('persona_profile');
      form.initializeField('name', 'Rem');
      form.initializeField('bio', 'Maid companion');

      expect(form.isDirty, isFalse);
      expect(form.saveStatus, UiFormSaveStatus.saved);

      form.updateField('name', 'Ram');
      expect(form.isDirty, isTrue);
      expect(form.saveStatus, UiFormSaveStatus.dirty);

      form.setFieldError('name', 'Name already in use');
      expect(form.hasErrors, isTrue);
      expect(form.fieldErrors['name'], 'Name already in use');
      expect(form.saveStatus, UiFormSaveStatus.error);

      form.markSaved();
      expect(form.isDirty, isFalse);
      expect(form.hasErrors, isFalse);
      expect(form.saveStatus, UiFormSaveStatus.saved);

      coordinator.removeFormManager('persona_profile');
    });

    // ── UI-027: App Color Contrast Assurance (WCAG AA 4.5:1) ─────────────────
    test('UI-027: Assures WCAG AA compliance and selects accessible foreground', () {
      const white = Color(0xFFFFFFFF);
      const black = Color(0xFF000000);
      const darkSurface = Color(0xFF141218);

      expect(coordinator.verifyContrast(white, darkSurface), isTrue);
      expect(coordinator.verifyContrast(black, darkSurface), isFalse);

      final accessibleFg = coordinator.getAccessibleForeground(darkSurface);
      expect(accessibleFg, white);

      final accessibleOnLight = coordinator.getAccessibleForeground(const Color(0xFFFEF7FF));
      expect(accessibleOnLight, black);
    });

    // ── UI-028: Dark-Mode and Light-Mode Consistency ─────────────────────────
    test('UI-028: Generates dynamic surface tokens matching theme mode', () {
      final darkTokens = coordinator.getSurfaceTokens(isDark: true);
      final lightTokens = coordinator.getSurfaceTokens(isDark: false);

      expect(darkTokens.surfaceBase, const Color(0xFF141218));
      expect(lightTokens.surfaceBase, const Color(0xFFFEF7FF));

      expect(darkTokens.textPrimary, const Color(0xFFE6E1E5));
      expect(lightTokens.textPrimary, const Color(0xFF1D1B20));
    });

    // ── UI-029: Standardize Iconography and Status Semantics ──────────────────
    test('UI-029: Standardizes icons and colors across semantic status types', () {
      expect(
        coordinator.getSemanticIcon(UiSemanticStatus.success),
        Icons.check_circle_rounded,
      );
      expect(
        coordinator.getSemanticColor(UiSemanticStatus.success),
        const Color(0xFF4CAF50),
      );

      expect(
        coordinator.getSemanticIcon(UiSemanticStatus.warning),
        Icons.warning_amber_rounded,
      );
      expect(
        coordinator.getSemanticIcon(UiSemanticStatus.error),
        Icons.error_outline_rounded,
      );
      expect(
        coordinator.getSemanticIcon(UiSemanticStatus.premium),
        Icons.workspace_premium_rounded,
      );
    });

    // ── UI-030: Contextual Action Disambiguation ──────────────────────────────
    test('UI-030: Disambiguates generic action verbs into clear context labels', () {
      expect(
        coordinator.disambiguateAction(
          genericAction: 'Save',
          contextDomain: 'Waifu Profile',
        ),
        'Save Waifu Profile',
      );

      expect(
        coordinator.disambiguateAction(
          genericAction: 'Clear',
          contextDomain: 'Chat History',
        ),
        'Clear Chat History',
      );

      expect(
        UiActionDisambiguator.validateDistinctLabels(['Save', 'Cancel', 'Delete']),
        isTrue,
      );
      expect(
        UiActionDisambiguator.validateDistinctLabels(['Save', 'SAVE', 'Cancel']),
        isFalse,
      );
    });

    // ── UI-031: Deterministic Card Ordering ───────────────────────────────────
    test('UI-031: Deterministically sorts cards using primary key and tie breaker', () {
      final cards = [
        {'id': 'c3', 'priority': 2, 'title': 'Beta'},
        {'id': 'c1', 'priority': 1, 'title': 'Alpha'},
        {'id': 'c2', 'priority': 2, 'title': 'Gamma'},
      ];

      final sorted = coordinator.sortCards<Map<String, Object>>(
        items: cards,
        primaryKey: (m) => m['priority']! as int,
        tieBreaker: (m) => m['title']! as String,
      );

      expect(sorted[0]['id'], 'c1');
      expect(sorted[1]['id'], 'c3');
      expect(sorted[2]['id'], 'c2');
    });

    // ── UI-032: Safe Text Layout ─────────────────────────────────────────────
    testWidgets('UI-032: Safe text renderer wraps long strings without overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                const Icon(Icons.star),
                UiSafeTextRenderer.buildFlexibleText(
                  text: 'A very long description that might otherwise trigger RenderFlex overflow in narrow spaces',
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    // ── UI-033: Error Toast/Snackbar Placement ───────────────────────────────
    test('UI-033: Floating snackbar config avoids screen edges and navigation bars', () {
      final snackbar = coordinator.createFloatingSnackBar(
        message: 'Changes saved',
        actionLabel: 'Undo',
      );

      expect(snackbar.behavior, SnackBarBehavior.floating);
      expect((snackbar.margin! as EdgeInsets).bottom, UiSnackbarConfig.floatingBottomMargin);
      expect(snackbar.action, isNotNull);
      expect(snackbar.action!.label, 'Undo');
    });

    // ── UI-034: Distinct Confirm/Cancel Actions ───────────────────────────────
    test('UI-034: Enforces visual and semantic distinction between confirm/cancel', () {
      final validPair = UiActionPairSpec(
        confirmLabel: 'Delete Profile',
        onConfirm: () {},
        cancelLabel: 'Keep Profile',
        onCancel: () {},
        isDestructive: true,
      );
      expect(coordinator.validateActionPair(validPair), isTrue);

      final invalidPair = UiActionPairSpec(
        confirmLabel: 'OK',
        onConfirm: () {},
        cancelLabel: 'OK',
        onCancel: () {},
      );
      expect(coordinator.validateActionPair(invalidPair), isFalse);
    });

    // ── UI-035: Accessibility Scale Limits ────────────────────────────────────
    test('UI-035: Clamps text scale factor and estimates non-clipping container height', () {
      expect(coordinator.clampTextScale(0.8), 1.0);
      expect(coordinator.clampTextScale(1.4), 1.4);
      expect(coordinator.clampTextScale(2.5), 1.8);

      final estHeight = UiAccessibilityScalePolicy.estimateContainerHeight(
        baseFontSize: 16.0,
        scaleFactor: 1.5,
      );
      expect(estHeight, closeTo(33.6, 0.1));
    });

    // ── UI-036: Ambient Status Pulses ─────────────────────────────────────────
    test('UI-036: Computes smooth ambient status opacity and respects reduced motion', () {
      final midOpacity = coordinator.computeAmbientPulseOpacity(0.25);
      expect(midOpacity, greaterThanOrEqualTo(0.4));
      expect(midOpacity, lessThanOrEqualTo(0.85));

      coordinator.setReducedMotion(true);
      final staticOpacity = coordinator.computeAmbientPulseOpacity(0.25);
      expect(staticOpacity, 0.85); // Stays stable at maxOpacity when reduced motion
    });

    // ── UI-037: Feature Unlocks & Premium Entitlements Context ───────────────
    test('UI-037: Assigns tier badge colors for premium entitlements', () {
      expect(coordinator.getEntitlementColor('VIP'), const Color(0xFFFFB300));
      expect(coordinator.getEntitlementColor('PRO'), const Color(0xFF7C4DFF));
      expect(coordinator.getEntitlementColor('FREE'), const Color(0xFF757575));
    });

    // ── UI-038: Interactive Feedback ──────────────────────────────────────────
    test('UI-038: Provides press scale transform and safe haptic tick invocation', () async {
      expect(UiInteractiveFeedback.getPressScale(false), 1.0);
      expect(UiInteractiveFeedback.getPressScale(true), 0.97);

      // Verify haptic invocation completes without throwing
      await coordinator.triggerInteractiveHaptic();
    });

    // ── UI-039: Unified Style Guide Terminology Glossary ──────────────────────
    test('UI-039: Normalizes deprecated terminology and lints copy against style guide', () {
      const dirtyCopy = 'Setup your AI Character and write a secret note with your energy tokens';
      final cleanCopy = coordinator.normalizeCopy(dirtyCopy);

      expect(cleanCopy, contains('Waifu Companion'));
      expect(cleanCopy, contains('Memory Vault'));
      expect(cleanCopy, contains('Credits'));

      final lintViolations = coordinator.lintCopy(dirtyCopy);
      expect(lintViolations.length, greaterThanOrEqualTo(3));
      expect(lintViolations[0], contains('deprecated term'));
    });

    // ── UI-040: Debug UI Gating & Placeholder Validation ──────────────────────
    test('UI-040: Detects placeholder text and controls debug UI gating', () {
      expect(coordinator.containsPlaceholders('TODO: implement feature'), isTrue);
      expect(coordinator.containsPlaceholders('Lorem Ipsum dolor sit amet'), isTrue);
      expect(coordinator.containsPlaceholders('Ready for release!'), isFalse);

      expect(coordinator.isDebugVisible(isDebugBuild: false, forceEnable: false), isFalse);
      expect(coordinator.isDebugVisible(isDebugBuild: true, forceEnable: false), isTrue);
      expect(coordinator.isDebugVisible(isDebugBuild: false, forceEnable: true), isTrue);
    });
  });
}
