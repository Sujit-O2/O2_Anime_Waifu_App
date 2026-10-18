import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// =============================================================================
// UI-001: Spacing and Alignment (4dp/8dp Grid System)
// =============================================================================

/// Standard 4dp/8dp spacing tokens and grid alignment validator.
abstract final class UiSpacing {
  static const double gridUnit = 4.0;
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  /// Checks if [value] falls exactly on the 4dp grid.
  static bool validateGridAlignment(double value) => (value % gridUnit) == 0;

  /// Checks if all edge insets conform to the 4dp grid.
  static bool validateInsets(EdgeInsets insets) =>
      (insets.left % gridUnit == 0) &&
      (insets.right % gridUnit == 0) &&
      (insets.top % gridUnit == 0) &&
      (insets.bottom % gridUnit == 0);

  static EdgeInsets insetsAll(double value) => EdgeInsets.all(value);

  static EdgeInsets insetsSymmetric({
    double horizontal = 0.0,
    double vertical = 0.0,
  }) =>
      EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);

  static EdgeInsets insetsOnly({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) =>
      EdgeInsets.only(left: left, top: top, right: right, bottom: bottom);
}

// =============================================================================
// UI-002: Typography Scale and Text Hierarchy
// =============================================================================

/// Semantic text roles across the design hierarchy.
enum UiTextRole {
  display,
  headline,
  title,
  bodyLarge,
  bodyMedium,
  bodySmall,
  label,
}

/// Normalized typography scale with strict hierarchical sizing.
class UiTypographyScale {
  const UiTypographyScale();

  /// Returns normalized [TextStyle] for the specified [role].
  TextStyle getStyle(
    UiTextRole role, {
    Color? color,
    FontWeight? fontWeight,
  }) {
    switch (role) {
      case UiTextRole.display:
        return TextStyle(
          fontSize: 32.0,
          fontWeight: fontWeight ?? FontWeight.w700,
          height: 1.25,
          color: color,
        );
      case UiTextRole.headline:
        return TextStyle(
          fontSize: 24.0,
          fontWeight: fontWeight ?? FontWeight.w600,
          height: 1.3,
          color: color,
        );
      case UiTextRole.title:
        return TextStyle(
          fontSize: 20.0,
          fontWeight: fontWeight ?? FontWeight.w600,
          height: 1.35,
          color: color,
        );
      case UiTextRole.bodyLarge:
        return TextStyle(
          fontSize: 16.0,
          fontWeight: fontWeight ?? FontWeight.w400,
          height: 1.5,
          color: color,
        );
      case UiTextRole.bodyMedium:
        return TextStyle(
          fontSize: 14.0,
          fontWeight: fontWeight ?? FontWeight.w400,
          height: 1.45,
          color: color,
        );
      case UiTextRole.bodySmall:
        return TextStyle(
          fontSize: 12.0,
          fontWeight: fontWeight ?? FontWeight.w400,
          height: 1.4,
          color: color,
        );
      case UiTextRole.label:
        return TextStyle(
          fontSize: 11.0,
          fontWeight: fontWeight ?? FontWeight.w500,
          height: 1.3,
          color: color,
        );
    }
  }

  /// Verifies that typography sizes decrease monotonically down the hierarchy.
  bool validateHierarchyScale() {
    final d = getStyle(UiTextRole.display).fontSize!;
    final h = getStyle(UiTextRole.headline).fontSize!;
    final t = getStyle(UiTextRole.title).fontSize!;
    final bl = getStyle(UiTextRole.bodyLarge).fontSize!;
    final bm = getStyle(UiTextRole.bodyMedium).fontSize!;
    final bs = getStyle(UiTextRole.bodySmall).fontSize!;
    final l = getStyle(UiTextRole.label).fontSize!;
    return (d > h) && (h > t) && (t > bl) && (bl > bm) && (bm > bs) && (bs > l);
  }
}

// =============================================================================
// UI-003: Button States, Disabled States, Feedback & Focus Indicators
// =============================================================================

/// Interactive states of a button component.
enum UiButtonState {
  idle,
  hovered,
  focused,
  pressed,
  disabled,
  loading,
}

/// Visual properties resolved for a given button state.
class UiButtonVisualSpec {
  final double opacity;
  final double elevation;
  final BorderSide? border;
  final bool showLoadingIndicator;
  final bool isInteractive;
  final Color backgroundColor;
  final Color foregroundColor;

  const UiButtonVisualSpec({
    required this.opacity,
    required this.elevation,
    this.border,
    required this.showLoadingIndicator,
    required this.isInteractive,
    required this.backgroundColor,
    required this.foregroundColor,
  });
}

// =============================================================================
// UI-004: Empty States Across All Feature Screens
// =============================================================================

/// Actionable empty state specification.
class UiEmptyStateSpec {
  final String title;
  final String description;
  final IconData? icon;
  final String? illustrationAsset;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  const UiEmptyStateSpec({
    required this.title,
    required this.description,
    this.icon,
    this.illustrationAsset,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  /// Validates that the empty state is actionable and non-trivial.
  bool isValid() {
    if (title.trim().isEmpty) return false;
    if (description.trim().length < 8) return false;
    if (actionLabel != null && actionLabel!.trim().isEmpty) return false;
    return true;
  }
}

// =============================================================================
// UI-005: Card Styles and Glass/Overlay Surfaces
// =============================================================================

/// Card style and glass/overlay surface specification.
class UiCardStyleSpec {
  final double radius;
  final double elevation;
  final double blurSigma;
  final double glassAlpha;
  final double borderWidth;

  const UiCardStyleSpec({
    this.radius = 16.0,
    this.elevation = 2.0,
    this.blurSigma = 16.0,
    this.glassAlpha = 0.16,
    this.borderWidth = 1.0,
  });

  /// Validates uniform radii and standard elevation boundaries.
  bool isValid() {
    return (radius % 4.0 == 0) &&
        (elevation >= 0.0 && elevation <= 16.0) &&
        (blurSigma >= 0.0) &&
        (glassAlpha >= 0.0 && glassAlpha <= 1.0);
  }
}

// =============================================================================
// UI-006: Responsive Layouts on Tablets, Foldables & Varied Screen Sizes
// =============================================================================

/// Responsive layout breakpoint categories.
enum UiBreakpoint {
  compact, // < 600dp (Phones)
  medium, // 600..839dp (Small tablets, foldables unfolded)
  expanded, // >= 840dp (Large tablets, desktop)
}

// =============================================================================
// UI-007: Tap Targets Accessibility (min 48x48dp)
// =============================================================================

/// Accessibility minimum target size standards.
abstract final class UiTapTargetStandards {
  static const double minDimension = 48.0;

  static bool validateTapTargetSize(Size size) {
    return size.width >= minDimension && size.height >= minDimension;
  }
}

// =============================================================================
// UI-008: Scroll Inertia and List Smoothness
// =============================================================================

/// Cache for measured item extents to eliminate jank during rapid scrolling.
class UiItemExtentCache {
  final Map<String, double> _cache = {};

  void cacheExtent(String itemId, double extent) {
    _cache[itemId] = extent;
  }

  double? getExtent(String itemId) => _cache[itemId];

  void remove(String itemId) => _cache.remove(itemId);

  void clear() => _cache.clear();

  int get cachedCount => _cache.length;
}

// =============================================================================
// UI-009: Eliminate Screen Jumps (Skeleton Loaders & Reserved Heights)
// =============================================================================

/// Specification for skeleton placeholders with stable reserved heights.
class UiSkeletonSpec {
  final double reservedHeight;
  final double reservedWidth;
  final double borderRadius;
  final Color baseColor;
  final Color highlightColor;

  const UiSkeletonSpec({
    required this.reservedHeight,
    this.reservedWidth = double.infinity,
    this.borderRadius = 8.0,
    this.baseColor = const Color(0x1FFFFFFF),
    this.highlightColor = const Color(0x33FFFFFF),
  });

  /// Validates that placeholder reserved height prevents layout shift.
  static bool validateReservedHeight({
    required double placeholderHeight,
    required double loadedHeight,
    double tolerance = 8.0,
  }) {
    return (placeholderHeight - loadedHeight).abs() <= tolerance;
  }
}

// =============================================================================
// UI-010: State and Page Transition Contracts
// =============================================================================

/// Canonical transition types.
enum UiTransitionType {
  fadeThrough,
  sharedAxisHorizontal,
  sharedAxisVertical,
  fadeScale,
}

/// Transition contract specification.
class UiTransitionContract {
  final UiTransitionType type;
  final Duration forwardDuration;
  final Duration reverseDuration;
  final Curve enterCurve;
  final Curve exitCurve;

  const UiTransitionContract({
    required this.type,
    this.forwardDuration = const Duration(milliseconds: 250),
    this.reverseDuration = const Duration(milliseconds: 200),
    this.enterCurve = Curves.easeOutCubic,
    this.exitCurve = Curves.easeInCubic,
  });
}

// =============================================================================
// UI-011: Launcher Panels & Home Widget Visual Consistency
// =============================================================================

/// Specification for launcher widgets and home panels.
class UiLauncherPanelSpec {
  final double cornerRadius;
  final EdgeInsets padding;
  final double titleFontSize;
  final Color accentColor;
  final Color backgroundColor;

  const UiLauncherPanelSpec({
    this.cornerRadius = 20.0,
    this.padding = const EdgeInsets.all(16.0),
    this.titleFontSize = 16.0,
    this.accentColor = const Color(0xFF6750A4),
    this.backgroundColor = const Color(0xFF1E1A22),
  });

  bool isValid() {
    return (cornerRadius % 4.0 == 0) &&
        UiSpacing.validateInsets(padding) &&
        titleFontSize >= 14.0;
  }
}

// =============================================================================
// UI-012: Text Clipping & Truncated Labels Prevention
// =============================================================================

/// Policies for rendering dynamic text safely without clipping.
class UiTextClippingPolicy {
  final int maxLines;
  final TextOverflow overflow;
  final bool softWrap;
  final bool enableTooltip;

  const UiTextClippingPolicy({
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.softWrap = true,
    this.enableTooltip = true,
  });

  /// Evaluates whether text of given length in standard body font risks overflow.
  static bool mayOverflow({
    required String text,
    required double availableWidth,
    double avgCharWidth = 8.5,
  }) {
    final estimatedWidth = text.length * avgCharWidth;
    return estimatedWidth > availableWidth;
  }
}

// =============================================================================
// UI-013: Padding Standards for Icons, Headers, and Action Rows
// =============================================================================

/// Consistent edge insets standards across common UI component tiers.
abstract final class UiComponentPadding {
  static const EdgeInsets icon = EdgeInsets.all(8.0);
  static const EdgeInsets header = EdgeInsets.symmetric(
    horizontal: 16.0,
    vertical: 12.0,
  );
  static const EdgeInsets actionRow = EdgeInsets.symmetric(
    horizontal: 16.0,
    vertical: 8.0,
  );
  static const EdgeInsets cardBody = EdgeInsets.all(16.0);
  static const EdgeInsets modalSheet = EdgeInsets.symmetric(
    horizontal: 24.0,
    vertical: 16.0,
  );

  /// Validates component padding against the 4dp grid.
  static bool validatePadding(EdgeInsets padding) =>
      UiSpacing.validateInsets(padding);
}

// =============================================================================
// UI-014: Declarative ViewStateAnimator
// =============================================================================

/// Unified state enumeration for view state transitions.
enum UiViewState {
  initial,
  loading,
  error,
  empty,
  success,
}

/// Declarative widget to transition smoothly between view states.
class ViewStateAnimator extends StatelessWidget {
  final UiViewState state;
  final Widget Function(BuildContext) onLoading;
  final Widget Function(BuildContext) onError;
  final Widget Function(BuildContext) onEmpty;
  final Widget Function(BuildContext) onSuccess;
  final Duration duration;

  const ViewStateAnimator({
    super.key,
    required this.state,
    required this.onLoading,
    required this.onError,
    required this.onEmpty,
    required this.onSuccess,
    this.duration = const Duration(milliseconds: 250),
  });

  @override
  Widget build(BuildContext context) {
    Widget child;
    switch (state) {
      case UiViewState.initial:
      case UiViewState.loading:
        child = KeyedSubtree(
          key: const ValueKey('view_state_loading'),
          child: onLoading(context),
        );
        break;
      case UiViewState.error:
        child = KeyedSubtree(
          key: const ValueKey('view_state_error'),
          child: onError(context),
        );
        break;
      case UiViewState.empty:
        child = KeyedSubtree(
          key: const ValueKey('view_state_empty'),
          child: onEmpty(context),
        );
        break;
      case UiViewState.success:
        child = KeyedSubtree(
          key: const ValueKey('view_state_success'),
          child: onSuccess(context),
        );
        break;
    }

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: child,
    );
  }
}

// =============================================================================
// UI-015: Graceful Fallback UI for Missing Media & Unavailable Data
// =============================================================================

/// Fallback presentation specification for missing media assets.
class UiMediaFallbackSpec {
  final double aspectRatio;
  final IconData placeholderIcon;
  final String message;
  final VoidCallback? onRetry;
  final Color backgroundColor;
  final Color iconColor;

  const UiMediaFallbackSpec({
    this.aspectRatio = 16 / 9,
    this.placeholderIcon = Icons.broken_image_rounded,
    this.message = 'Media unavailable',
    this.onRetry,
    this.backgroundColor = const Color(0x1F888888),
    this.iconColor = const Color(0x8AFFFFFF),
  });
}

// =============================================================================
// UI-017: Feedback for Unavailable Features
// =============================================================================

/// Descriptor for communicating unavailable features transparently.
class UiUnavailableFeatureFeedback {
  final String featureKey;
  final String featureTitle;
  final String reason;
  final String? estimatedRelease;
  final String badgeLabel;

  const UiUnavailableFeatureFeedback({
    required this.featureKey,
    required this.featureTitle,
    required this.reason,
    this.estimatedRelease,
    this.badgeLabel = 'Coming Soon',
  });
}

// =============================================================================
// UI-018: Standardize Modal Behavior & Dismiss Interactions
// =============================================================================

/// Standards for modal dialogs and bottom sheets.
class UiModalInteractionConfig {
  final bool hasDragHandle;
  final bool dismissOnBackdropTap;
  final bool dismissOnEscKey;
  final double cornerRadius;
  final Size dragHandleSize;

  const UiModalInteractionConfig({
    this.hasDragHandle = true,
    this.dismissOnBackdropTap = true,
    this.dismissOnEscKey = true,
    this.cornerRadius = 24.0,
    this.dragHandleSize = const Size(36.0, 4.0),
  });

  bool isValid() =>
      (cornerRadius % 4.0 == 0) &&
      dragHandleSize.width >= 24.0 &&
      dragHandleSize.height >= 3.0;
}

// =============================================================================
// UI-019: Menu and Navigation Clarity
// =============================================================================

/// Standard navigation destination descriptor.
class UiNavigationItem {
  final String id;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final String route;
  final int badgeCount;

  const UiNavigationItem({
    required this.id,
    required this.label,
    required this.icon,
    this.selectedIcon,
    required this.route,
    this.badgeCount = 0,
  });
}

/// Navigation breadcrumb node.
class UiBreadcrumbItem {
  final String id;
  final String label;
  final String? route;

  const UiBreadcrumbItem({
    required this.id,
    required this.label,
    this.route,
  });
}

// =============================================================================
// UI-020: Reactive Label Resolvers
// =============================================================================

/// Dynamic label resolver for settings, analytics, and dashboard metrics.
class UiReactiveLabelResolver {
  final Map<String, String Function()> _resolvers = {};

  void registerResolver(String key, String Function() resolver) {
    _resolvers[key] = resolver;
  }

  String resolveLabel(String key, {String fallback = ''}) {
    final resolver = _resolvers[key];
    if (resolver == null) return fallback;
    try {
      return resolver();
    } catch (e) {
      return fallback;
    }
  }

  void unregisterResolver(String key) => _resolvers.remove(key);

  void clear() => _resolvers.clear();

  int get registeredCount => _resolvers.length;
}

// =============================================================================
// UI-021: Motion Overload Reduction & Transient Animation Debouncing
// =============================================================================

/// Motion coordinator preventing animation fatigue and respecting system settings.
class UiMotionCoordinator {
  bool prefersReducedMotion;
  final Map<String, DateTime> _lastTransientTriggers = {};

  UiMotionCoordinator({this.prefersReducedMotion = false});

  /// Returns Duration.zero if reduced motion is requested, else [duration].
  Duration resolveDuration(Duration duration) {
    if (prefersReducedMotion) return Duration.zero;
    return duration;
  }

  /// Debounces transient animations (pulse, shake, confetti) to avoid spam.
  bool canTriggerTransientAnimation(
    String animationKey, {
    Duration debounceDuration = const Duration(milliseconds: 350),
    DateTime? now,
  }) {
    if (prefersReducedMotion) return false;
    final currentTime = now ?? DateTime.now();
    final lastTrigger = _lastTransientTriggers[animationKey];
    if (lastTrigger != null &&
        currentTime.difference(lastTrigger) < debounceDuration) {
      return false;
    }
    _lastTransientTriggers[animationKey] = currentTime;
    return true;
  }

  void resetDebounce(String animationKey) =>
      _lastTransientTriggers.remove(animationKey);

  void clearAllDebounces() => _lastTransientTriggers.clear();
}

// =============================================================================
// UI-022: Optical Weight Correction for Oversized/Too-Light Text
// =============================================================================

/// Adjusts optical weight to ensure crisp contrast on diverse surfaces.
abstract final class UiOpticalWeightCorrection {
  /// Corrects font weight if text is small or rendered on deep/vibrant backgrounds.
  static FontWeight correctWeight({
    required FontWeight requestedWeight,
    required double fontSize,
    required bool isDarkBackground,
  }) {
    // If small text (< 14) is set to light weights (w100..w300), elevate to w400/w500.
    if (fontSize < 14.0 && requestedWeight.index < FontWeight.w400.index) {
      return FontWeight.w400;
    }
    // High contrast glow on dark backgrounds washes out w200; clamp to minimum w300.
    if (isDarkBackground && requestedWeight.index < FontWeight.w300.index) {
      return FontWeight.w300;
    }
    return requestedWeight;
  }
}

// =============================================================================
// UI-023: Deep-Link and Route Navigation Feedback
// =============================================================================

/// Tracks active route navigation and deep link resolution state.
class UiRouteNavigationFeedback {
  String? _activeTargetRoute;
  bool _isNavigating = false;
  bool _isDeepLink = false;

  bool get isNavigating => _isNavigating;
  bool get isDeepLink => _isDeepLink;
  String? get activeTargetRoute => _activeTargetRoute;

  void beginNavigation(String targetRoute, {bool isDeepLink = false}) {
    _activeTargetRoute = targetRoute;
    _isNavigating = true;
    _isDeepLink = isDeepLink;
  }

  void completeNavigation() {
    _activeTargetRoute = null;
    _isNavigating = false;
    _isDeepLink = false;
  }
}

// =============================================================================
// UI-024: Long-Running Background Actions Context & ETA
// =============================================================================

/// Status descriptor for long-running operations.
class UiBackgroundActionState {
  final String actionId;
  final String taskName;
  final double? progress; // 0.0 to 1.0, or null for indeterminate
  final int? estimatedSecondsRemaining;
  final String statusMessage;
  final bool canCancel;

  const UiBackgroundActionState({
    required this.actionId,
    required this.taskName,
    this.progress,
    this.estimatedSecondsRemaining,
    required this.statusMessage,
    this.canCancel = false,
  });

  /// Formats human-readable ETA.
  String formatEta() {
    if (estimatedSecondsRemaining == null || estimatedSecondsRemaining! <= 0) {
      return 'Processing...';
    }
    final sec = estimatedSecondsRemaining!;
    if (sec < 60) {
      return 'About $sec seconds remaining';
    }
    final mins = (sec / 60).ceil();
    return 'About $mins minute${mins > 1 ? 's' : ''} remaining';
  }
}

// =============================================================================
// UI-025: Human-Readable Error Presentation
// =============================================================================

/// User-friendly error descriptor with technical diagnostic separation.
class UiHumanReadableError {
  final String userTitle;
  final String userMessage;
  final String actionableAdvice;
  final String? technicalDiagnostic;
  final String errorCode;

  const UiHumanReadableError({
    required this.userTitle,
    required this.userMessage,
    required this.actionableAdvice,
    this.technicalDiagnostic,
    required this.errorCode,
  });

  /// Maps low-level exceptions into human-friendly explanations.
  factory UiHumanReadableError.fromException(Object error, [String? code]) {
    final rawString = error.toString().toLowerCase();

    if (rawString.contains('socket') ||
        rawString.contains('network') ||
        rawString.contains('connection')) {
      return UiHumanReadableError(
        userTitle: 'Connection Problem',
        userMessage: 'Unable to reach the server. Please check your internet connection.',
        actionableAdvice: 'Check your Wi-Fi or cellular connection and tap retry.',
        technicalDiagnostic: error.toString(),
        errorCode: code ?? 'ERR_NET_DISCONNECT',
      );
    }

    if (rawString.contains('timeout')) {
      return UiHumanReadableError(
        userTitle: 'Request Timed Out',
        userMessage: 'The server took too long to respond.',
        actionableAdvice: 'Please wait a moment and try again.',
        technicalDiagnostic: error.toString(),
        errorCode: code ?? 'ERR_TIMEOUT',
      );
    }

    if (rawString.contains('format') || rawString.contains('parse')) {
      return UiHumanReadableError(
        userTitle: 'Invalid Data Format',
        userMessage: 'The received information could not be processed correctly.',
        actionableAdvice: 'Try refreshing the screen to receive updated data.',
        technicalDiagnostic: error.toString(),
        errorCode: code ?? 'ERR_PARSE_FAILURE',
      );
    }

    return UiHumanReadableError(
      userTitle: 'Something Went Wrong',
      userMessage: 'An unexpected error occurred while processing your request.',
      actionableAdvice: 'Please try again or contact support if the issue persists.',
      technicalDiagnostic: error.toString(),
      errorCode: code ?? 'ERR_UNKNOWN',
    );
  }
}

// =============================================================================
// UI-026: Form Validation and Save States
// =============================================================================

/// Status of form save operations.
enum UiFormSaveStatus {
  saved,
  dirty,
  saving,
  error,
}

/// Reactive form state manager with dirty tracking and field error validation.
class UiFormStateManager {
  final Map<String, dynamic> _initialValues = {};
  final Map<String, dynamic> _currentValues = {};
  final Map<String, String> _fieldErrors = {};
  UiFormSaveStatus _saveStatus = UiFormSaveStatus.saved;

  UiFormSaveStatus get saveStatus => _saveStatus;
  Map<String, String> get fieldErrors => Map.unmodifiable(_fieldErrors);

  void initializeField(String fieldKey, dynamic initialValue) {
    _initialValues[fieldKey] = initialValue;
    _currentValues[fieldKey] = initialValue;
  }

  void updateField(String fieldKey, dynamic newValue) {
    _currentValues[fieldKey] = newValue;
    _fieldErrors.remove(fieldKey);
    _saveStatus = isDirty ? UiFormSaveStatus.dirty : UiFormSaveStatus.saved;
  }

  void setFieldError(String fieldKey, String errorMessage) {
    _fieldErrors[fieldKey] = errorMessage;
    _saveStatus = UiFormSaveStatus.error;
  }

  void clearFieldError(String fieldKey) {
    _fieldErrors.remove(fieldKey);
  }

  dynamic getFieldValue(String fieldKey) => _currentValues[fieldKey];

  bool get isDirty {
    if (_initialValues.length != _currentValues.length) return true;
    for (final entry in _initialValues.entries) {
      if (_currentValues[entry.key] != entry.value) return true;
    }
    return false;
  }

  bool get hasErrors => _fieldErrors.isNotEmpty;

  void markSaving() => _saveStatus = UiFormSaveStatus.saving;

  void markSaved() {
    _initialValues.clear();
    _initialValues.addAll(_currentValues);
    _fieldErrors.clear();
    _saveStatus = UiFormSaveStatus.saved;
  }

  void reset() {
    _currentValues.clear();
    _currentValues.addAll(_initialValues);
    _fieldErrors.clear();
    _saveStatus = UiFormSaveStatus.saved;
  }
}

// =============================================================================
// UI-027: App Color Contrast Assurance (WCAG AA 4.5:1)
// =============================================================================

/// WCAG 2.1 AA text and UI contrast validator and adjuster.
abstract final class UiContrastAssurance {
  static const double minNormalTextRatio = 4.5;
  static const double minLargeTextRatio = 3.0;

  static double calculateLuminance(Color color) {
    double transformChannel(double c) {
      c /= 255.0;
      return c <= 0.03928
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = transformChannel(color.r * 255.0);
    final g = transformChannel(color.g * 255.0);
    final b = transformChannel(color.b * 255.0);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double calculateContrastRatio(Color a, Color b) {
    final l1 = calculateLuminance(a);
    final l2 = calculateLuminance(b);
    final brightest = math.max(l1, l2);
    final darkest = math.min(l1, l2);
    return (brightest + 0.05) / (darkest + 0.05);
  }

  static bool meetsWcagAa(
    Color foreground,
    Color background, {
    bool isLargeText = false,
  }) {
    final requiredRatio = isLargeText ? minLargeTextRatio : minNormalTextRatio;
    return calculateContrastRatio(foreground, background) >= requiredRatio;
  }

  /// Selects black or white foreground to guarantee maximum contrast on [background].
  static Color ensureAccessibleForeground(Color background) {
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    final whiteRatio = calculateContrastRatio(white, background);
    final blackRatio = calculateContrastRatio(black, background);
    return whiteRatio >= blackRatio ? white : black;
  }
}

// =============================================================================
// UI-028: Dark-Mode and Light-Mode Consistency for All Widgets
// =============================================================================

/// Dynamic surface tokens for consistent light and dark elevation layers.
class UiSurfaceTokens {
  final bool isDark;

  const UiSurfaceTokens({required this.isDark});

  Color get surfaceBase =>
      isDark ? const Color(0xFF141218) : const Color(0xFFFEF7FF);

  Color get surfaceElevatedLow =>
      isDark ? const Color(0xFF211F26) : const Color(0xFFF7F2FA);

  Color get surfaceElevatedHigh =>
      isDark ? const Color(0xFF2B2930) : const Color(0xFFECE6F0);

  Color get outline =>
      isDark ? const Color(0xFF938F99) : const Color(0xFF79747E);

  Color get textPrimary =>
      isDark ? const Color(0xFFE6E1E5) : const Color(0xFF1D1B20);

  Color get textMuted =>
      isDark ? const Color(0xFFC4C7C5) : const Color(0xFF49454F);
}

// =============================================================================
// UI-029: Standardize Iconography and Status Semantics
// =============================================================================

/// Status categories for semantic iconography.
enum UiSemanticStatus {
  success,
  warning,
  error,
  info,
  premium,
  neutral,
}

/// Central registry mapping status semantics to canonical icons and colors.
abstract final class UiIconRegistry {
  static IconData getIcon(UiSemanticStatus status) {
    switch (status) {
      case UiSemanticStatus.success:
        return Icons.check_circle_rounded;
      case UiSemanticStatus.warning:
        return Icons.warning_amber_rounded;
      case UiSemanticStatus.error:
        return Icons.error_outline_rounded;
      case UiSemanticStatus.info:
        return Icons.info_outline_rounded;
      case UiSemanticStatus.premium:
        return Icons.workspace_premium_rounded;
      case UiSemanticStatus.neutral:
        return Icons.help_outline_rounded;
    }
  }

  static Color getColor(UiSemanticStatus status) {
    switch (status) {
      case UiSemanticStatus.success:
        return const Color(0xFF4CAF50);
      case UiSemanticStatus.warning:
        return const Color(0xFFFF9800);
      case UiSemanticStatus.error:
        return const Color(0xFFF44336);
      case UiSemanticStatus.info:
        return const Color(0xFF2196F3);
      case UiSemanticStatus.premium:
        return const Color(0xFFFFB300);
      case UiSemanticStatus.neutral:
        return const Color(0xFF9E9E9E);
    }
  }
}

// =============================================================================
// UI-030: Contextual Action Disambiguation
// =============================================================================

/// Resolves generic labels ('Save', 'Delete') into contextually clear actions.
abstract final class UiActionDisambiguator {
  static String disambiguate({
    required String genericAction,
    required String targetContext,
  }) {
    final cleanVerb = genericAction.trim();
    final cleanContext = targetContext.trim();

    final verbLower = cleanVerb.toLowerCase();
    if (verbLower == 'save') return 'Save $cleanContext';
    if (verbLower == 'delete' || verbLower == 'remove') {
      return 'Delete $cleanContext';
    }
    if (verbLower == 'clear') return 'Clear $cleanContext';
    if (verbLower == 'discard') return 'Discard $cleanContext';
    if (verbLower == 'create' || verbLower == 'add') {
      return 'Create $cleanContext';
    }
    return '$cleanVerb $cleanContext';
  }

  /// Validates that an action list contains no duplicate ambiguous labels.
  static bool validateDistinctLabels(List<String> labels) {
    final seen = <String>{};
    for (final label in labels) {
      final normalized = label.trim().toLowerCase();
      if (seen.contains(normalized)) return false;
      seen.add(normalized);
    }
    return true;
  }
}

// =============================================================================
// UI-031: Dynamic Card Ordering and Sorting Consistency
// =============================================================================

/// Deterministic multi-criteria card sorter avoiding layout reorder jitter.
abstract final class UiCardSorter {
  static List<T> sort<T>({
    required List<T> items,
    required Comparable<dynamic> Function(T) primaryKey,
    required Comparable<dynamic> Function(T) tieBreaker,
    bool ascending = true,
  }) {
    final sorted = List<T>.from(items);
    sorted.sort((a, b) {
      final cmpPrimary = primaryKey(a).compareTo(primaryKey(b));
      if (cmpPrimary != 0) {
        return ascending ? cmpPrimary : -cmpPrimary;
      }
      final cmpTie = tieBreaker(a).compareTo(tieBreaker(b));
      return ascending ? cmpTie : -cmpTie;
    });
    return sorted;
  }
}

// =============================================================================
// UI-032: Safe Text Strings Layout & Overlap Prevention
// =============================================================================

/// Layout helper ensuring long text strings wrap cleanly without RenderFlex overflows.
abstract final class UiSafeTextRenderer {
  /// Builds a [Flexible] text widget with guaranteed soft wrapping.
  static Widget buildFlexibleText({
    required String text,
    TextStyle? style,
    int? maxLines,
    TextOverflow overflow = TextOverflow.ellipsis,
  }) {
    return Flexible(
      child: Text(
        text,
        style: style,
        softWrap: true,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

// =============================================================================
// UI-033: Error Toast/Snackbar Placement and Readability
// =============================================================================

/// Specifications for floating, non-obtrusive snackbars.
abstract final class UiSnackbarConfig {
  static const double floatingBottomMargin = 80.0;
  static const double maxWidth = 480.0;
  static const double cornerRadius = 12.0;

  static SnackBar buildFloatingSnackBar({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Color backgroundColor = const Color(0xFF322F35),
    Color textColor = const Color(0xFFF5EFF7),
  }) {
    return SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, floatingBottomMargin),
      backgroundColor: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cornerRadius),
      ),
      content: Text(
        message,
        style: TextStyle(color: textColor, fontSize: 14.0),
      ),
      action: actionLabel != null
          ? SnackBarAction(
              label: actionLabel,
              onPressed: onAction ?? () {},
              textColor: const Color(0xFFD0BCFF),
            )
          : null,
    );
  }
}

// =============================================================================
// UI-034: Confirm/Cancel Actions Visual Distinction
// =============================================================================

/// Action pair visual specification ensuring clear primary vs secondary hierarchy.
class UiActionPairSpec {
  final String confirmLabel;
  final VoidCallback onConfirm;
  final String cancelLabel;
  final VoidCallback onCancel;
  final bool isDestructive;

  const UiActionPairSpec({
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.isDestructive = false,
  });

  /// Validates that confirm and cancel actions have distinct labels.
  bool isValid() => confirmLabel.trim() != cancelLabel.trim();
}

// =============================================================================
// UI-035: Accessibility Scale Limits & Non-Clipping Text Bounds
// =============================================================================

/// Clamps text scaling within safe boundaries to prevent visual truncation.
abstract final class UiAccessibilityScalePolicy {
  static const double minScaleFactor = 1.0;
  static const double maxScaleFactor = 1.8;

  static double clampScale(double userScale) {
    return userScale.clamp(minScaleFactor, maxScaleFactor);
  }

  /// Calculates container height needed to prevent vertical clipping at large scale.
  static double estimateContainerHeight({
    required double baseFontSize,
    required double scaleFactor,
    double lineHeightMultiplier = 1.4,
  }) {
    final clamped = clampScale(scaleFactor);
    return baseFontSize * clamped * lineHeightMultiplier;
  }
}

// =============================================================================
// UI-036: Ambient Status Pulses & Idle Feedback
// =============================================================================

/// Configuration for subtle ambient pulse feedback during idle/background tasks.
class UiAmbientStatusPulse {
  final Duration period;
  final double minOpacity;
  final double maxOpacity;

  const UiAmbientStatusPulse({
    this.period = const Duration(milliseconds: 2000),
    this.minOpacity = 0.4,
    this.maxOpacity = 0.85,
  });

  /// Evaluates current opacity from a linear animation value (0.0..1.0).
  double computeOpacity(double animationValue, {bool reducedMotion = false}) {
    if (reducedMotion) return maxOpacity;
    // Sinusoidal wave between minOpacity and maxOpacity
    final sinVal = (math.sin(animationValue * 2 * math.pi) + 1.0) / 2.0;
    return minOpacity + (maxOpacity - minOpacity) * sinVal;
  }
}

// =============================================================================
// UI-037: Feature Unlocks and Premium Entitlements Context
// =============================================================================

/// Pill badge and preview sheet context for premium features.
class UiEntitlementContext {
  final String featureKey;
  final String requiredTier; // 'PRO', 'VIP', 'FREE'
  final bool isUnlocked;
  final String upgradeMessage;

  const UiEntitlementContext({
    required this.featureKey,
    required this.requiredTier,
    required this.isUnlocked,
    required this.upgradeMessage,
  });

  Color getBadgeColor() {
    switch (requiredTier.toUpperCase()) {
      case 'VIP':
        return const Color(0xFFFFB300);
      case 'PRO':
        return const Color(0xFF7C4DFF);
      default:
        return const Color(0xFF757575);
    }
  }
}

// =============================================================================
// UI-038: Interactive Feedback in Launcher Widgets & Quick Actions
// =============================================================================

/// Interactive feedback handler with haptic pulses and scale transforms.
abstract final class UiInteractiveFeedback {
  /// Emits a subtle selection click haptic tick.
  static Future<void> triggerHapticTick() async {
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {
      // Haptic may not be supported on desktop/web; silently ignore.
    }
  }

  /// Calculates visual press scale factor.
  static double getPressScale(bool isPressed) => isPressed ? 0.97 : 1.0;
}

// =============================================================================
// UI-039: Unified Style Guide Glossary & Term Normalization
// =============================================================================

/// Canonical dictionary of terminology across app flows.
class UiTerminologyGlossary {
  final Map<String, String> _dictionary = {
    'ai character': 'Waifu Companion',
    'persona': 'Waifu Companion',
    'secret note': 'Memory Vault',
    'notes pad': 'Memory Vault',
    'tokens': 'Credits',
    'energy': 'Credits',
  };

  /// Normalizes terminology in a given phrase.
  String normalizeText(String input) {
    String output = input;
    _dictionary.forEach((deprecatedTerm, canonicalTerm) {
      final pattern = RegExp(RegExp.escape(deprecatedTerm), caseSensitive: false);
      output = output.replaceAll(pattern, canonicalTerm);
    });
    return output;
  }

  /// Checks if a string contains deprecated terminology.
  List<String> lintCopy(String copy) {
    final violations = <String>[];
    for (final deprecatedTerm in _dictionary.keys) {
      if (copy.toLowerCase().contains(deprecatedTerm.toLowerCase())) {
        violations.add(
          'Found deprecated term "$deprecatedTerm", use "${_dictionary[deprecatedTerm]}"',
        );
      }
    }
    return violations;
  }
}

// =============================================================================
// UI-040: Debug UI Gating & Placeholder Validation
// =============================================================================

/// Validates screen completeness and gates debug banners and placeholder copy.
abstract final class UiDebugGating {
  static const List<String> _placeholderPhrases = [
    'todo',
    'lorem ipsum',
    'placeholder',
    'test 123',
    'temp content',
    'dummy text',
  ];

  /// Detects whether text contains unfinished placeholder content.
  static bool containsPlaceholderText(String text) {
    final lower = text.toLowerCase();
    for (final phrase in _placeholderPhrases) {
      if (lower.contains(phrase)) return true;
    }
    return false;
  }

  /// Determines if debug elements should be visible in the current environment.
  static bool isDebugUiVisible({bool isDebugBuild = false, bool forceEnable = false}) {
    return isDebugBuild || forceEnable;
  }
}

// =============================================================================
// UiUxDesignSystemCoordinator (Central Design System Orchestrator)
// =============================================================================

/// Production-ready design system coordinator integrating UI-001 through UI-040.
class UiUxDesignSystemCoordinator extends ChangeNotifier {
  static const String _tag = 'UiUxDesignSystemCoordinator';

  // Subsystem instances
  final UiTypographyScale _typography = const UiTypographyScale();
  final UiItemExtentCache _itemExtentCache = UiItemExtentCache();
  final UiReactiveLabelResolver _labelResolver = UiReactiveLabelResolver();
  final UiMotionCoordinator _motionCoordinator;
  final UiRouteNavigationFeedback _routeFeedback = UiRouteNavigationFeedback();
  final UiTerminologyGlossary _glossary = UiTerminologyGlossary();

  // Active background actions
  final Map<String, UiBackgroundActionState> _backgroundActions = {};

  // Form state managers
  final Map<String, UiFormStateManager> _formManagers = {};

  UiUxDesignSystemCoordinator({
    bool prefersReducedMotion = false,
  }) : _motionCoordinator =
            UiMotionCoordinator(prefersReducedMotion: prefersReducedMotion);

  // Getters for subsystems
  UiTypographyScale get typography => _typography;
  UiItemExtentCache get itemExtentCache => _itemExtentCache;
  UiReactiveLabelResolver get labelResolver => _labelResolver;
  UiMotionCoordinator get motionCoordinator => _motionCoordinator;
  UiRouteNavigationFeedback get routeFeedback => _routeFeedback;
  UiTerminologyGlossary get glossary => _glossary;
  Map<String, UiBackgroundActionState> get backgroundActions =>
      Map.unmodifiable(_backgroundActions);

  // ── UI-001: Spacing and Grid Alignment ─────────────────────────────────────
  bool validateSpacing(double value) => UiSpacing.validateGridAlignment(value);
  bool validateInsets(EdgeInsets insets) => UiSpacing.validateInsets(insets);

  // ── UI-002: Typography Scale & Hierarchy ───────────────────────────────────
  TextStyle getTextStyle(UiTextRole role, {Color? color, FontWeight? weight}) =>
      _typography.getStyle(role, color: color, fontWeight: weight);

  bool validateTypographyHierarchy() => _typography.validateHierarchyScale();

  // ── UI-003: Button Visual Resolution ───────────────────────────────────────
  UiButtonVisualSpec resolveButtonVisuals(
    UiButtonState state, {
    required Color primaryColor,
    required Color onPrimaryColor,
  }) {
    switch (state) {
      case UiButtonState.idle:
        return UiButtonVisualSpec(
          opacity: 1.0,
          elevation: 0.0,
          showLoadingIndicator: false,
          isInteractive: true,
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
        );
      case UiButtonState.hovered:
        return UiButtonVisualSpec(
          opacity: 0.92,
          elevation: 2.0,
          showLoadingIndicator: false,
          isInteractive: true,
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
        );
      case UiButtonState.focused:
        return UiButtonVisualSpec(
          opacity: 1.0,
          elevation: 2.0,
          border: const BorderSide(color: Color(0xFFD0BCFF), width: 2.0),
          showLoadingIndicator: false,
          isInteractive: true,
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
        );
      case UiButtonState.pressed:
        return UiButtonVisualSpec(
          opacity: 0.85,
          elevation: 0.0,
          showLoadingIndicator: false,
          isInteractive: true,
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
        );
      case UiButtonState.disabled:
        return UiButtonVisualSpec(
          opacity: 0.38,
          elevation: 0.0,
          showLoadingIndicator: false,
          isInteractive: false,
          backgroundColor: primaryColor.withValues(alpha: 0.38),
          foregroundColor: onPrimaryColor.withValues(alpha: 0.38),
        );
      case UiButtonState.loading:
        return UiButtonVisualSpec(
          opacity: 0.70,
          elevation: 0.0,
          showLoadingIndicator: true,
          isInteractive: false,
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
        );
    }
  }

  // ── UI-004: Empty States ───────────────────────────────────────────────────
  bool validateEmptyState(UiEmptyStateSpec spec) => spec.isValid();

  // ── UI-005: Card Styles & Glass Surfaces ───────────────────────────────────
  BoxDecoration resolveCardDecoration({
    required bool isGlass,
    required Color surfaceColor,
    required Color outlineColor,
    double radius = 16.0,
    double elevation = 2.0,
    double glassAlpha = 0.16,
  }) {
    if (isGlass) {
      return BoxDecoration(
        color: surfaceColor.withValues(alpha: glassAlpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: outlineColor.withValues(alpha: 0.2), width: 1.0),
      );
    }
    return BoxDecoration(
      color: surfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: outlineColor, width: 1.0),
      boxShadow: elevation > 0
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: elevation * 2,
                offset: Offset(0, elevation),
              ),
            ]
          : null,
    );
  }

  // ── UI-006: Responsive Layout Breakpoints ─────────────────────────────────
  UiBreakpoint resolveBreakpoint(double width) {
    if (width < 600.0) return UiBreakpoint.compact;
    if (width < 840.0) return UiBreakpoint.medium;
    return UiBreakpoint.expanded;
  }

  int getAdaptiveColumnCount(double width) {
    final bp = resolveBreakpoint(width);
    switch (bp) {
      case UiBreakpoint.compact:
        return 1;
      case UiBreakpoint.medium:
        return 2;
      case UiBreakpoint.expanded:
        return width >= 1200.0 ? 4 : 3;
    }
  }

  double getMaxContentWidth(UiBreakpoint bp) {
    switch (bp) {
      case UiBreakpoint.compact:
        return 600.0;
      case UiBreakpoint.medium:
        return 840.0;
      case UiBreakpoint.expanded:
        return 1200.0;
    }
  }

  double getResponsiveGutter(UiBreakpoint bp) {
    switch (bp) {
      case UiBreakpoint.compact:
        return 16.0;
      case UiBreakpoint.medium:
        return 24.0;
      case UiBreakpoint.expanded:
        return 32.0;
    }
  }

  // ── UI-007: Tap Target Sizing ─────────────────────────────────────────────
  bool validateTapTarget(Size size) =>
      UiTapTargetStandards.validateTapTargetSize(size);

  Widget wrapWithMinTapTarget(
    Widget child, {
    double minWidth = UiTapTargetStandards.minDimension,
    double minHeight = UiTapTargetStandards.minDimension,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        minHeight: minHeight,
      ),
      child: Center(child: child),
    );
  }

  // ── UI-008: Scroll Optimization ───────────────────────────────────────────
  ScrollPhysics getOptimalScrollPhysics({bool isIos = false}) {
    return isIos
        ? const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          )
        : const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          );
  }

  // ── UI-009: Skeleton Reserved Height ──────────────────────────────────────
  bool validateReservedHeight({
    required double placeholderHeight,
    required double loadedHeight,
    double tolerance = 8.0,
  }) =>
      UiSkeletonSpec.validateReservedHeight(
        placeholderHeight: placeholderHeight,
        loadedHeight: loadedHeight,
        tolerance: tolerance,
      );

  // ── UI-010: Transition Contracts ──────────────────────────────────────────
  UiTransitionContract getTransitionContract(UiTransitionType type) =>
      UiTransitionContract(type: type);

  // ── UI-011: Launcher Panels ───────────────────────────────────────────────
  bool validateLauncherPanel(UiLauncherPanelSpec spec) => spec.isValid();

  // ── UI-012: Safe Dynamic Text Clipping ────────────────────────────────────
  bool checkMayOverflow({
    required String text,
    required double availableWidth,
  }) =>
      UiTextClippingPolicy.mayOverflow(
        text: text,
        availableWidth: availableWidth,
      );

  // ── UI-013: Component Padding ─────────────────────────────────────────────
  bool validateComponentPadding(EdgeInsets padding) =>
      UiComponentPadding.validatePadding(padding);

  // ── UI-015: Missing Media Fallback ────────────────────────────────────────
  Widget buildMediaFallback(UiMediaFallbackSpec spec) {
    return AspectRatio(
      aspectRatio: spec.aspectRatio,
      child: Container(
        color: spec.backgroundColor,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(spec.placeholderIcon, size: 36.0, color: spec.iconColor),
            const SizedBox(height: 8.0),
            Text(
              spec.message,
              style: TextStyle(color: spec.iconColor, fontSize: 13.0),
              textAlign: TextAlign.center,
            ),
            if (spec.onRetry != null) ...[
              const SizedBox(height: 8.0),
              TextButton(
                onPressed: spec.onRetry,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── UI-017: Unavailable Feature Feedback ──────────────────────────────────
  Widget buildUnavailableFeatureBadge(
    String label, {
    Color color = const Color(0xFFFF9800),
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.0),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.0,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── UI-018: Modal Bottom Sheet Container ──────────────────────────────────
  Widget buildModalSheetContainer({
    required Widget child,
    UiModalInteractionConfig config = const UiModalInteractionConfig(),
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A22),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(config.cornerRadius),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (config.hasDragHandle) ...[
            const SizedBox(height: 12.0),
            Container(
              width: config.dragHandleSize.width,
              height: config.dragHandleSize.height,
              decoration: BoxDecoration(
                color: const Color(0x66FFFFFF),
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
            const SizedBox(height: 12.0),
          ],
          Flexible(child: child),
        ],
      ),
    );
  }

  // ── UI-019: Breadcrumb Navigation ─────────────────────────────────────────
  Widget buildBreadcrumbBar({
    required List<UiBreadcrumbItem> items,
    required ValueChanged<UiBreadcrumbItem> onSelected,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            InkWell(
              onTap: () => onSelected(items[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
                child: Text(
                  items[i].label,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: i == items.length - 1
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: i == items.length - 1
                        ? const Color(0xFFD0BCFF)
                        : const Color(0xFFCAC4D0),
                  ),
                ),
              ),
            ),
            if (i < items.length - 1)
              const Icon(Icons.chevron_right, size: 16.0, color: Color(0xFF79747E)),
          ],
        ],
      ),
    );
  }

  // ── UI-020: Dynamic Label Resolution ──────────────────────────────────────
  String resolveDynamicLabel(String key, {String fallback = ''}) =>
      _labelResolver.resolveLabel(key, fallback: fallback);

  // ── UI-021: Reduced Motion Preference ─────────────────────────────────────
  void setReducedMotion(bool enabled) {
    _motionCoordinator.prefersReducedMotion = enabled;
    AppLogger.info(_tag, 'Reduced motion set to: $enabled (UI-021)');
    notifyListeners();
  }

  Duration resolveAnimationDuration(Duration normalDuration) =>
      _motionCoordinator.resolveDuration(normalDuration);

  // ── UI-022: Optical Weight Correction ─────────────────────────────────────
  FontWeight correctTextWeight({
    required FontWeight requestedWeight,
    required double fontSize,
    required bool isDarkBackground,
  }) =>
      UiOpticalWeightCorrection.correctWeight(
        requestedWeight: requestedWeight,
        fontSize: fontSize,
        isDarkBackground: isDarkBackground,
      );

  // ── UI-023: Deep Link & Route Navigation Feedback ─────────────────────────
  void notifyNavigationStart(String targetRoute, {bool isDeepLink = false}) {
    _routeFeedback.beginNavigation(targetRoute, isDeepLink: isDeepLink);
    notifyListeners();
  }

  void notifyNavigationEnd() {
    _routeFeedback.completeNavigation();
    notifyListeners();
  }

  // ── UI-024: Long-Running Background Actions ───────────────────────────────
  void updateBackgroundAction(UiBackgroundActionState action) {
    _backgroundActions[action.actionId] = action;
    notifyListeners();
  }

  void removeBackgroundAction(String actionId) {
    _backgroundActions.remove(actionId);
    notifyListeners();
  }

  // ── UI-025: Human-Readable Errors ─────────────────────────────────────────
  UiHumanReadableError formatError(Object error, [String? code]) =>
      UiHumanReadableError.fromException(error, code);

  // ── UI-026: Form State Tracking ───────────────────────────────────────────
  UiFormStateManager getOrCreateFormManager(String formKey) {
    return _formManagers.putIfAbsent(formKey, () => UiFormStateManager());
  }

  void removeFormManager(String formKey) {
    _formManagers.remove(formKey);
  }

  // ── UI-027: Contrast Assurance ────────────────────────────────────────────
  bool verifyContrast(
    Color foreground,
    Color background, {
    bool isLargeText = false,
  }) =>
      UiContrastAssurance.meetsWcagAa(
        foreground,
        background,
        isLargeText: isLargeText,
      );

  Color getAccessibleForeground(Color background) =>
      UiContrastAssurance.ensureAccessibleForeground(background);

  // ── UI-028: Surface Tokens ────────────────────────────────────────────────
  UiSurfaceTokens getSurfaceTokens({required bool isDark}) =>
      UiSurfaceTokens(isDark: isDark);

  // ── UI-029: Icon Semantics ────────────────────────────────────────────────
  IconData getSemanticIcon(UiSemanticStatus status) =>
      UiIconRegistry.getIcon(status);

  Color getSemanticColor(UiSemanticStatus status) =>
      UiIconRegistry.getColor(status);

  // ── UI-030: Action Disambiguation ─────────────────────────────────────────
  String disambiguateAction({
    required String genericAction,
    required String contextDomain,
  }) =>
      UiActionDisambiguator.disambiguate(
        genericAction: genericAction,
        targetContext: contextDomain,
      );

  // ── UI-031: Deterministic Card Ordering ───────────────────────────────────
  List<T> sortCards<T>({
    required List<T> items,
    required Comparable<dynamic> Function(T) primaryKey,
    required Comparable<dynamic> Function(T) tieBreaker,
    bool ascending = true,
  }) =>
      UiCardSorter.sort<T>(
        items: items,
        primaryKey: primaryKey,
        tieBreaker: tieBreaker,
        ascending: ascending,
      );

  // ── UI-033: Snackbar Configuration ────────────────────────────────────────
  SnackBar createFloatingSnackBar({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) =>
      UiSnackbarConfig.buildFloatingSnackBar(
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );

  // ── UI-034: Confirm/Cancel Distinction ────────────────────────────────────
  bool validateActionPair(UiActionPairSpec spec) => spec.isValid();

  // ── UI-035: Accessibility Scale Limits ────────────────────────────────────
  double clampTextScale(double scale) =>
      UiAccessibilityScalePolicy.clampScale(scale);

  // ── UI-036: Ambient Status Pulses ─────────────────────────────────────────
  double computeAmbientPulseOpacity(
    double animationValue, {
    UiAmbientStatusPulse pulse = const UiAmbientStatusPulse(),
  }) =>
      pulse.computeOpacity(
        animationValue,
        reducedMotion: _motionCoordinator.prefersReducedMotion,
      );

  // ── UI-037: Feature Entitlements Context ───────────────────────────────────
  Color getEntitlementColor(String tier) {
    final ctx = UiEntitlementContext(
      featureKey: '',
      requiredTier: tier,
      isUnlocked: false,
      upgradeMessage: '',
    );
    return ctx.getBadgeColor();
  }

  // ── UI-038: Interactive Feedback ──────────────────────────────────────────
  Future<void> triggerInteractiveHaptic() =>
      UiInteractiveFeedback.triggerHapticTick();

  // ── UI-039: Terminology Glossary & Copy Linting ────────────────────────────
  String normalizeCopy(String copy) => _glossary.normalizeText(copy);
  List<String> lintCopy(String copy) => _glossary.lintCopy(copy);

  // ── UI-040: Debug UI Gating & Placeholder Detection ───────────────────────
  bool containsPlaceholders(String text) =>
      UiDebugGating.containsPlaceholderText(text);

  bool isDebugVisible({bool isDebugBuild = false, bool forceEnable = false}) =>
      UiDebugGating.isDebugUiVisible(
        isDebugBuild: isDebugBuild,
        forceEnable: forceEnable,
      );
}
