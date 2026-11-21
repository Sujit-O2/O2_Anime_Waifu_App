import 'dart:async';

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/repositories/settings_repository.dart';
import 'package:flutter/foundation.dart';

import 'companion_action.dart';

/// Persisted configuration for the avatar-triggered shortcut launcher.
///
/// Kept separate from the main `SettingsProvider` so the launcher can be
/// reused from any screen without depending on chat state. Local-only.
class CompanionQuickActionsSettings extends ChangeNotifier {
  CompanionQuickActionsSettings({SettingsRepository? repository})
    : _repository = repository ?? SettingsRepository() {
    _load();
  }

  final SettingsRepository _repository;

  bool enabled = true;
  bool showLabels = true;
  bool animationsEnabled = true;
  bool hapticsEnabled = true;
  bool autoCloseAfterAction = true;
  double animationSpeed = 1.0;
  List<String> enabledIds = CompanionActionCatalog.defaultEnabledIds;
  List<String> order = CompanionActionCatalog.allIds;
  Set<String> pinnedIds = <String>{};

  void _load() {
    enabled =
        _repository.getBool(PrefsKeys.companionQuickActionsEnabled) ?? true;
    showLabels =
        _repository.getBool(PrefsKeys.companionQuickActionLabels) ?? true;
    animationsEnabled =
        _repository.getBool(PrefsKeys.companionQuickActionAnimations) ?? true;
    hapticsEnabled =
        _repository.getBool(PrefsKeys.companionQuickActionHaptics) ?? true;
    autoCloseAfterAction =
        _repository.getBool(PrefsKeys.companionQuickActionAutoClose) ?? true;
    animationSpeed =
        (_repository.getDouble(PrefsKeys.companionQuickActionAnimationSpeed) ??
                1.0)
            .clamp(0.5, 2.0)
            .toDouble();

    final storedEnabled = _repository.getStringList(
      PrefsKeys.companionQuickActionEnabledIds,
    );
    enabledIds = storedEnabled == null
        ? CompanionActionCatalog.defaultEnabledIds
        : <String>[
            for (final id in storedEnabled)
              if (CompanionActionCatalog.find(id)?.supported == true) id,
          ];

    final storedOrder = _repository.getStringList(
      PrefsKeys.companionQuickActionOrder,
    );
    order = _mergeIds(storedOrder, CompanionActionCatalog.allIds);

    pinnedIds =
        (_repository.getStringList(PrefsKeys.companionQuickActionPinned) ??
                const <String>[])
            .where(CompanionActionRegistryLike.isKnownId)
            .toSet();
  }

  static List<String> _mergeIds(List<String>? preferred, List<String> all) {
    final known = all.toSet();
    final result = <String>[
      for (final id in preferred ?? const <String>[])
        if (known.contains(id)) id,
    ];
    for (final id in all) {
      if (!result.contains(id)) result.add(id);
    }
    return result;
  }

  bool isActionEnabled(String id) => enabled && enabledIds.contains(id);

  bool isPinned(String id) => pinnedIds.contains(id);

  /// Pinned shortcuts first, then the user's saved order.
  List<String> resolveVisibleIds(Iterable<String> availableIds) {
    final available = availableIds.toSet();
    final visible = <String>[
      for (final id in order)
        if (available.contains(id) && enabledIds.contains(id)) id,
    ];
    final pinned = <String>[
      for (final id in visible)
        if (pinnedIds.contains(id)) id,
    ];
    return <String>[
      ...pinned,
      for (final id in visible)
        if (!pinnedIds.contains(id)) id,
    ];
  }

  Duration get animationDuration =>
      Duration(milliseconds: (220 / animationSpeed).round().clamp(80, 600));

  Future<void> reload() async {
    _load();
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    if (enabled == value) return;
    enabled = value;
    notifyListeners();
    await _repository.setBool(PrefsKeys.companionQuickActionsEnabled, value);
  }

  Future<void> setShowLabels(bool value) async {
    if (showLabels == value) return;
    showLabels = value;
    notifyListeners();
    await _repository.setBool(PrefsKeys.companionQuickActionLabels, value);
  }

  Future<void> setAnimationsEnabled(bool value) async {
    if (animationsEnabled == value) return;
    animationsEnabled = value;
    notifyListeners();
    await _repository.setBool(PrefsKeys.companionQuickActionAnimations, value);
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (hapticsEnabled == value) return;
    hapticsEnabled = value;
    notifyListeners();
    await _repository.setBool(PrefsKeys.companionQuickActionHaptics, value);
  }

  Future<void> setAutoCloseAfterAction(bool value) async {
    if (autoCloseAfterAction == value) return;
    autoCloseAfterAction = value;
    notifyListeners();
    await _repository.setBool(PrefsKeys.companionQuickActionAutoClose, value);
  }

  Future<void> setAnimationSpeed(double value) async {
    final speed = value.clamp(0.5, 2.0).toDouble();
    if (animationSpeed == speed) return;
    animationSpeed = speed;
    notifyListeners();
    await _repository.setDouble(
      PrefsKeys.companionQuickActionAnimationSpeed,
      speed,
    );
  }

  Future<void> addAction(String id) async {
    if (CompanionActionCatalog.find(id)?.supported != true ||
        enabledIds.contains(id)) {
      return;
    }
    enabledIds = [...enabledIds, id];
    notifyListeners();
    await _persistEnabledIds();
  }

  Future<void> removeAction(String id) async {
    if (!enabledIds.contains(id)) return;
    enabledIds = enabledIds.where((item) => item != id).toList();
    pinnedIds.remove(id);
    notifyListeners();
    await Future.wait([
      _persistEnabledIds(),
      _repository.setStringList(
        PrefsKeys.companionQuickActionPinned,
        pinnedIds.toList(),
      ),
    ]);
  }

  Future<void> setActionEnabled(String id, bool value) {
    return value ? addAction(id) : removeAction(id);
  }

  Future<void> setOrder(List<String> newOrder) async {
    order = _mergeIds(newOrder, CompanionActionCatalog.allIds);
    notifyListeners();
    await _repository.setStringList(PrefsKeys.companionQuickActionOrder, order);
  }

  Future<void> moveAction(String id, bool up) async {
    final current = List<String>.from(order);
    final index = current.indexOf(id);
    if (index == -1) return;
    final target = index + (up ? -1 : 1);
    if (target < 0 || target >= current.length) return;
    final swapped = current[target];
    current[target] = id;
    current[index] = swapped;
    await setOrder(current);
  }

  Future<void> togglePinned(String id) async {
    if (pinnedIds.contains(id)) {
      pinnedIds.remove(id);
    } else {
      pinnedIds.add(id);
    }
    notifyListeners();
    await _repository.setStringList(
      PrefsKeys.companionQuickActionPinned,
      pinnedIds.toList(),
    );
  }

  Future<void> resetToDefaults() async {
    enabled = true;
    showLabels = true;
    animationsEnabled = true;
    hapticsEnabled = true;
    autoCloseAfterAction = true;
    animationSpeed = 1.0;
    enabledIds = CompanionActionCatalog.defaultEnabledIds;
    order = CompanionActionCatalog.allIds;
    pinnedIds = <String>{};
    notifyListeners();
    await Future.wait([
      _repository.setBool(PrefsKeys.companionQuickActionsEnabled, true),
      _repository.setBool(PrefsKeys.companionQuickActionLabels, true),
      _repository.setBool(PrefsKeys.companionQuickActionAnimations, true),
      _repository.setBool(PrefsKeys.companionQuickActionHaptics, true),
      _repository.setBool(PrefsKeys.companionQuickActionAutoClose, true),
      _repository.setDouble(PrefsKeys.companionQuickActionAnimationSpeed, 1.0),
      _persistEnabledIds(),
      _repository.setStringList(PrefsKeys.companionQuickActionOrder, order),
      _repository.setStringList(
        PrefsKeys.companionQuickActionPinned,
        const <String>[],
      ),
    ]);
  }

  Future<bool> _persistEnabledIds() {
    return _repository.setStringList(
      PrefsKeys.companionQuickActionEnabledIds,
      enabledIds,
    );
  }
}

/// Tiny helper that avoids importing the registry into persistence code just
/// to validate stored ids.
abstract final class CompanionActionRegistryLike {
  static bool isKnownId(String id) => CompanionActionCatalog.find(id) != null;
}
