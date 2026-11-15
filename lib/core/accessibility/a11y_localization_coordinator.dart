import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Asynchronous accessibility announcement event types (A11Y-002).
enum AsyncA11yEventType {
  loading,
  completed,
  error,
  statusChange,
}

/// Control semantic descriptor for interactive widgets (A11Y-003).
class SemanticControlDescriptor {
  final String id;
  final String label;
  final String? hint;
  final String? value;
  final bool isButton;
  final bool isToggle;
  final bool isEnabled;
  final bool isSelected;

  const SemanticControlDescriptor({
    required this.id,
    required this.label,
    this.hint,
    this.value,
    this.isButton = true,
    this.isToggle = false,
    this.isEnabled = true,
    this.isSelected = false,
  });
}

/// Multimodal status indicator combining color, text, and glyph/shape (A11Y-005).
class MultimodalStatusIndicator {
  final String statusKey;
  final Color color;
  final String textLabel; // Text cue
  final IconData iconGlyph; // Shape/glyph cue
  final String semanticDescription;

  const MultimodalStatusIndicator({
    required this.statusKey,
    required this.color,
    required this.textLabel,
    required this.iconGlyph,
    required this.semanticDescription,
  });
}

/// Result of an accessibility and localization release audit (A11Y-014).
class A11yReleaseAuditResult {
  final bool isPassed;
  final List<String> failures;
  final List<String> warnings;
  final Map<String, dynamic> auditMetrics;

  const A11yReleaseAuditResult({
    required this.isPassed,
    required this.failures,
    required this.warnings,
    required this.auditMetrics,
  });
}

/// Production-ready accessibility and localization coordinator (A11Y-001..A11Y-015).
class A11yLocalizationCoordinator extends ChangeNotifier {
  static const String _tag = 'A11yLocalizationCoordinator';

  // Navigation order journeys (A11Y-001)
  final Map<String, List<String>> _journeyTraversalPlans = {};

  // Focus history stack for modal restoration (A11Y-007, A11Y-008)
  final List<String> _focusHistory = [];

  // Announcements log (A11Y-002)
  final List<Map<String, dynamic>> _announcementHistory = [];

  // Media & animation preferences (A11Y-006)
  bool _prefersReducedMotion = false;
  bool _prefersReducedSound = false;

  // Localization strings catalog: locale -> key -> value (A11Y-010)
  final Map<String, Map<String, String>> _localizationCatalog = {};

  // Missing translations tracking (A11Y-011)
  final Set<String> _missingTranslationsLogged = {};

  A11yLocalizationCoordinator({
    bool prefersReducedMotion = false,
    bool prefersReducedSound = false,
    Map<String, Map<String, String>>? initialCatalog,
  })  : _prefersReducedMotion = prefersReducedMotion,
        _prefersReducedSound = prefersReducedSound {
    if (initialCatalog != null) {
      _localizationCatalog.addAll(initialCatalog);
    }
  }

  bool get prefersReducedMotion => _prefersReducedMotion;
  bool get prefersReducedSound => _prefersReducedSound;
  List<Map<String, dynamic>> get announcementHistory =>
      List.unmodifiable(_announcementHistory);
  List<String> get focusHistory => List.unmodifiable(_focusHistory);
  Set<String> get missingTranslationsLogged =>
      Set.unmodifiable(_missingTranslationsLogged);

  void setReducedMotion(bool enabled) {
    _prefersReducedMotion = enabled;
    notifyListeners();
  }

  void setReducedSound(bool enabled) {
    _prefersReducedSound = enabled;
    notifyListeners();
  }

  // ===========================================================================
  // A11Y-001: Screen-reader navigation order audit in primary journeys
  // ===========================================================================
  void registerJourneyTraversal(String journeyId, List<String> nodeOrder) {
    _journeyTraversalPlans[journeyId] = List.from(nodeOrder);
  }

  List<String> auditJourneyTraversal(String journeyId) {
    final issues = <String>[];
    final plan = _journeyTraversalPlans[journeyId];
    if (plan == null || plan.isEmpty) {
      issues.add('Journey $journeyId has no defined traversal order');
      return issues;
    }

    final seen = <String>{};
    for (final node in plan) {
      if (node.trim().isEmpty) {
        issues.add('Empty node found in traversal order for $journeyId');
      }
      if (seen.contains(node)) {
        issues.add('Duplicate focus node "$node" found in journey $journeyId (potential focus trap)');
      }
      seen.add(node);
    }
    return issues;
  }

  // ===========================================================================
  // A11Y-002: Announce asynchronous loading, errors, and completion
  // ===========================================================================
  void announceAsyncState({
    required String message,
    required AsyncA11yEventType type,
    bool assertive = false,
  }) {
    AppLogger.info(_tag, 'Accessibility live announcement: "$message" [type: $type, assertive: $assertive]');
    _announcementHistory.add({
      'message': message,
      'type': type.name,
      'assertive': assertive,
      'timestamp': DateTime.now().toIso8601String(),
    });
    notifyListeners();
  }

  // ===========================================================================
  // A11Y-003: Semantic labels and values validation
  // ===========================================================================
  List<String> validateControlSemantics(SemanticControlDescriptor control) {
    final errors = <String>[];
    if (control.label.trim().isEmpty) {
      errors.add('Control ${control.id} is missing a non-empty semantic label');
    }
    if (control.isToggle && control.value == null) {
      errors.add('Toggle control ${control.id} must expose a semantic value state (e.g., "Enabled" / "Disabled")');
    }
    return errors;
  }

  // ===========================================================================
  // A11Y-004: Text scaling validation at large accessibility settings
  // ===========================================================================
  bool validateTextScaleAllowance({
    required double baseFontSize,
    required double containerHeight,
    double maxScaleFactor = 2.0,
  }) {
    // Height required when text scales without vertical clipping
    final estimatedScaledHeight = baseFontSize * maxScaleFactor * 1.35;
    return containerHeight >= estimatedScaledHeight;
  }

  // ===========================================================================
  // A11Y-005: Avoid color alone to communicate status or selection
  // ===========================================================================
  bool validateMultimodalIndicator(MultimodalStatusIndicator indicator) {
    final hasText = indicator.textLabel.trim().isNotEmpty;
    final hasDescription = indicator.semanticDescription.trim().isNotEmpty;
    // Glyph codePoint > 0 ensures an icon glyph is assigned
    final hasGlyph = indicator.iconGlyph.codePoint > 0;
    return hasText && hasDescription && hasGlyph;
  }

  // ===========================================================================
  // A11Y-006: Reduced motion & sound alternatives
  // ===========================================================================
  Duration resolveAnimationDuration(Duration normalDuration) {
    if (_prefersReducedMotion) {
      return Duration.zero;
    }
    return normalDuration;
  }

  bool shouldPlaySoundEffect({required bool isEssentialSpeech}) {
    if (isEssentialSpeech) return true;
    if (_prefersReducedSound) return false;
    return true;
  }

  // ===========================================================================
  // A11Y-007 & A11Y-008: Keyboard navigation, focus restoration & dialogs
  // ===========================================================================
  void pushFocusNode(String nodeId) {
    _focusHistory.add(nodeId);
    AppLogger.info(_tag, 'Focus pushed: $nodeId');
  }

  String? popAndRestoreFocus() {
    if (_focusHistory.isNotEmpty) {
      final restored = _focusHistory.removeLast();
      AppLogger.info(_tag, 'Focus restored to: $restored (A11Y-007, A11Y-008)');
      notifyListeners();
      return restored;
    }
    return null;
  }

  bool validateDialogDismissalBehavior({
    required bool supportsEscDismissal,
    required bool trapsFocusInside,
    required bool hasRestorationTarget,
  }) {
    return supportsEscDismissal && trapsFocusInside && hasRestorationTarget;
  }

  // ===========================================================================
  // A11Y-009: RTL layout, plural forms, and text expansion checks
  // ===========================================================================
  bool isRtlLocale(String localeCode) {
    final clean = localeCode.toLowerCase().split('_').first;
    return const {'ar', 'he', 'fa', 'ur'}.contains(clean);
  }

  String resolvePlural({
    required String locale,
    required int count,
    required Map<String, String> forms, // 'zero', 'one', 'other'
  }) {
    if (count == 0) {
      final zero = forms['zero'];
      if (zero != null) return zero;
    }
    if (count == 1) {
      final one = forms['one'];
      if (one != null) return one;
    }
    return forms['other'] ?? forms.values.firstOrNull ?? '';
  }

  /// Calculates text expansion ratio to check for potential container overflow (A11Y-009).
  double estimateTextExpansionRatio(String locale) {
    final primary = locale.toLowerCase().split('_').first;
    switch (primary) {
      case 'de':
      case 'ru':
      case 'uk':
        return 1.40; // ~40% expansion over English
      case 'fr':
      case 'es':
      case 'it':
        return 1.25; // ~25% expansion
      case 'ja':
      case 'zh':
      case 'ko':
        return 0.85; // CJK is typically more compact horizontally
      default:
        return 1.0;
    }
  }

  // ===========================================================================
  // A11Y-010 & A11Y-011: Localization catalog, extraction & fallbacks
  // ===========================================================================
  void registerTranslations(String locale, Map<String, String> strings) {
    final map = _localizationCatalog.putIfAbsent(locale, () => {});
    map.addAll(strings);
  }

  String translate(
    String key, {
    required String locale,
    String fallbackLocale = 'en',
    Map<String, dynamic>? args,
  }) {
    // 1. Exact locale match
    String? template = _localizationCatalog[locale]?[key];

    // 2. Base language fallback (e.g. es_ES -> es)
    if (template == null && locale.contains('_')) {
      final base = locale.split('_').first;
      template = _localizationCatalog[base]?[key];
    }

    // 3. Fallback locale (e.g. en)
    if (template == null) {
      template = _localizationCatalog[fallbackLocale]?[key];
      if (template != null) {
        _missingTranslationsLogged.add('$locale:$key');
      }
    }

    // 4. Missing key fallback
    if (template == null) {
      _missingTranslationsLogged.add('$locale:$key:MISSING');
      template = '[$key]';
    }

    // Replace arguments if any
    if (args != null && args.isNotEmpty) {
      args.forEach((k, v) {
        template = template!.replaceAll('{$k}', v.toString());
      });
    }

    return template!;
  }

  // ===========================================================================
  // A11Y-012: Locale formatting (dates, numbers, units)
  // ===========================================================================
  String formatDate(DateTime date, {String locale = 'en', String format = 'yMMMd'}) {
    try {
      final formatter = DateFormat(format, locale);
      return formatter.format(date);
    } catch (e) {
      return date.toIso8601String().split('T').first;
    }
  }

  String formatNumber(num value, {String locale = 'en'}) {
    try {
      final formatter = NumberFormat.decimalPattern(locale);
      return formatter.format(value);
    } catch (e) {
      return value.toString();
    }
  }

  String formatUnit(num value, String unit, {String locale = 'en'}) {
    final numStr = formatNumber(value, locale: locale);
    return '$numStr $unit';
  }

  // ===========================================================================
  // A11Y-013: Truncation limits for notifications and widgets
  // ===========================================================================
  String truncateNotificationTitle(String title, {int maxLength = 65}) {
    if (title.length <= maxLength) return title;
    return '${title.substring(0, maxLength - 1).trim()}…';
  }

  String truncateNotificationBody(String body, {int maxLength = 240}) {
    if (body.length <= maxLength) return body;
    return '${body.substring(0, maxLength - 1).trim()}…';
  }

  String truncateWidgetText(String text, {int maxLength = 32}) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - 1).trim()}…';
  }

  // ===========================================================================
  // A11Y-015: Contrast and focus visibility across themes
  // ===========================================================================
  /// Calculates WCAG 2.1 relative luminance for a color.
  static double calculateRelativeLuminance(Color color) {
    double transform(double c) {
      return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = transform(color.red / 255.0);
    final g = transform(color.green / 255.0);
    final b = transform(color.blue / 255.0);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Calculates WCAG 2.1 contrast ratio between two colors (ranges 1.0 to 21.0).
  static double calculateContrastRatio(Color foreground, Color background) {
    final l1 = calculateRelativeLuminance(foreground);
    final l2 = calculateRelativeLuminance(background);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Validates WCAG AA standard (4.5:1 for normal text, 3.0:1 for large text).
  bool meetsWcagAa(Color foreground, Color background, {bool isLargeText = false}) {
    final ratio = calculateContrastRatio(foreground, background);
    return isLargeText ? ratio >= 3.0 : ratio >= 4.5;
  }

  /// Validates focus ring visibility (minimum 3.0:1 against surface).
  bool meetsFocusRingContrast(Color focusRing, Color surface) {
    return calculateContrastRatio(focusRing, surface) >= 3.0;
  }

  // ===========================================================================
  // A11Y-014: Release acceptance criteria audit
  // ===========================================================================
  A11yReleaseAuditResult performReleaseAudit({
    required List<SemanticControlDescriptor> controls,
    required Set<String> requiredStringKeys,
    required List<String> supportedLocales,
    required List<MapEntry<Color, Color>> themeColorPairs,
  }) {
    final failures = <String>[];
    final warnings = <String>[];

    // 1. Audit control semantics
    for (final ctrl in controls) {
      final errors = validateControlSemantics(ctrl);
      failures.addAll(errors);
    }

    // 2. Audit translation coverage
    for (final locale in supportedLocales) {
      final catalog = _localizationCatalog[locale] ?? {};
      for (final key in requiredStringKeys) {
        if (!catalog.containsKey(key)) {
          if (locale == 'en') {
            failures.add('Missing critical string in base English catalog: $key');
          } else {
            warnings.add('Missing translation in $locale for key: $key');
          }
        }
      }
    }

    // 3. Audit color contrast
    for (final pair in themeColorPairs) {
      final ratio = calculateContrastRatio(pair.key, pair.value);
      if (ratio < 4.5) {
        failures.add('Color contrast failure: ratio ${ratio.toStringAsFixed(2)} is below 4.5:1');
      }
    }

    return A11yReleaseAuditResult(
      isPassed: failures.isEmpty,
      failures: failures,
      warnings: warnings,
      auditMetrics: {
        'totalControlsAudited': controls.length,
        'supportedLocalesChecked': supportedLocales.length,
        'missingTranslationWarnings': warnings.length,
        'colorPairsAudited': themeColorPairs.length,
      },
    );
  }
}
