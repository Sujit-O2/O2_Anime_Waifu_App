import 'package:anime_waifu/utils/app_logger.dart';

/// Configuration for an individual dashboard card or module.
class DashboardModuleConfig {
  final String id;
  final String title;
  final bool isVisible;
  final bool isPinned;
  final int priority;
  final bool isCompact;

  const DashboardModuleConfig({
    required this.id,
    required this.title,
    this.isVisible = true,
    this.isPinned = false,
    this.priority = 100,
    this.isCompact = false,
  });

  DashboardModuleConfig copyWith({
    bool? isVisible,
    bool? isPinned,
    int? priority,
    bool? isCompact,
  }) {
    return DashboardModuleConfig(
      id: id,
      title: title,
      isVisible: isVisible ?? this.isVisible,
      isPinned: isPinned ?? this.isPinned,
      priority: priority ?? this.priority,
      isCompact: isCompact ?? this.isCompact,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'isVisible': isVisible,
        'isPinned': isPinned,
        'priority': priority,
        'isCompact': isCompact,
      };

  factory DashboardModuleConfig.fromJson(Map<String, dynamic> json) => DashboardModuleConfig(
        id: json['id'] as String,
        title: json['title'] as String,
        isVisible: json['isVisible'] as bool? ?? true,
        isPinned: json['isPinned'] as bool? ?? false,
        priority: json['priority'] as int? ?? 100,
        isCompact: json['isCompact'] as bool? ?? false,
      );
}

/// HOME-001, HOME-002, HOME-008, HOME-013, HOME-015:
/// Coordinates dashboard layout, ordering, pinning, compact view, and layout resets.
class DashboardLayoutCoordinator {
  static const List<DashboardModuleConfig> defaultModules = [
    DashboardModuleConfig(id: 'companion_greeting', title: 'Companion Greeting', isPinned: true, priority: 10),
    DashboardModuleConfig(id: 'quick_actions', title: 'Quick Actions', isPinned: true, priority: 20),
    DashboardModuleConfig(id: 'daily_routine', title: 'Daily Routines', priority: 30),
    DashboardModuleConfig(id: 'mood_affection', title: 'Relationship & Affection', priority: 40),
    DashboardModuleConfig(id: 'recommendations', title: 'AI Suggestions', priority: 50),
    DashboardModuleConfig(id: 'weather_glance', title: 'Weather & Time', priority: 60),
    DashboardModuleConfig(id: 'quote_banner', title: 'Daily Inspiration', priority: 70),
  ];

  final Map<String, DashboardModuleConfig> _modules = {};
  bool isCompactLayout = false;

  DashboardLayoutCoordinator([List<DashboardModuleConfig>? initial]) {
    final list = initial ?? defaultModules;
    for (final mod in list) {
      _modules[mod.id] = mod;
    }
  }

  /// HOME-001: Hides or reveals a module.
  void setModuleVisibility(String id, bool visible) {
    final mod = _modules[id];
    if (mod != null) {
      _modules[id] = mod.copyWith(isVisible: visible);
    }
  }

  /// HOME-002: Pins a module so recommendations cannot displace it.
  void setModulePinned(String id, bool pinned) {
    final mod = _modules[id];
    if (mod != null) {
      _modules[id] = mod.copyWith(isPinned: pinned);
    }
  }

  /// HOME-001, HOME-008, HOME-013: Returns active modules in deterministic order.
  /// Pinned modules always come first, followed by priority ascending, then canonical ID.
  List<DashboardModuleConfig> getOrderedModules() {
    final visible = _modules.values.where((m) => m.isVisible).toList();

    visible.sort((a, b) {
      // 1. Pinned modules always stay at top (HOME-002)
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;

      // 2. Sort by priority
      if (a.priority != b.priority) {
        return a.priority.compareTo(b.priority);
      }

      // 3. Deterministic tie-breaker by canonical ID (HOME-013)
      return a.id.compareTo(b.id);
    });

    if (isCompactLayout) {
      return visible.map((m) => m.copyWith(isCompact: true)).toList();
    }
    return visible;
  }

  /// HOME-001: Reorders modules by updating their relative priorities.
  void reorderModules(List<String> orderedIds) {
    int currentPriority = 10;
    for (final id in orderedIds) {
      final mod = _modules[id];
      if (mod != null) {
        _modules[id] = mod.copyWith(priority: currentPriority);
        currentPriority += 10;
      }
    }
  }

  /// HOME-008: Toggles compact density layout for small screens.
  void setCompactLayout(bool compact) {
    isCompactLayout = compact;
  }

  /// HOME-015: Resets dashboard layout to defaults without touching unrelated user preferences.
  void resetLayoutToDefaults() {
    _modules.clear();
    for (final mod in defaultModules) {
      _modules[mod.id] = mod;
    }
    isCompactLayout = false;
    AppLogger.info('DashboardLayout', 'Dashboard layout restored to factory defaults.');
  }
}
