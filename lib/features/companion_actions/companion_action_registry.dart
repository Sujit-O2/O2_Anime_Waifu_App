import 'package:flutter/material.dart';

import 'companion_action.dart';

/// Everything an action handler may need from the launcher that invoked it.
@immutable
class CompanionActionInvocation {
  const CompanionActionInvocation({
    required this.context,
    required this.setCategoryFilter,
    required this.showAllActions,
    required this.close,
  });

  final BuildContext context;
  final void Function(CompanionActionCategory? category) setCategoryFilter;
  final VoidCallback showAllActions;
  final VoidCallback close;
}

/// A registered, executable shortcut.
@immutable
class CompanionAction {
  const CompanionAction({
    required this.definition,
    required this.execute,
    this.enabled = true,
  });

  final CompanionActionDefinition definition;
  final Future<void> Function(CompanionActionInvocation invocation) execute;
  final bool enabled;

  String get id => definition.id;
  String get label => definition.label;
  IconData get icon => definition.icon;
  CompanionActionCategory get category => definition.category;
  CompanionActionFeedback get feedback => definition.feedback;
  bool get supported => definition.supported;
  String? get pendingNote => definition.pendingNote;
}

/// Central action registry. Feature owners register handlers here; the chat
/// composer and launcher only read from it, so new shortcuts can be added
/// without touching the message input widget.
class CompanionActionRegistry {
  CompanionActionRegistry._();

  static final CompanionActionRegistry instance = CompanionActionRegistry._();

  final Map<String, CompanionAction> _actions = <String, CompanionAction>{};

  List<CompanionAction> get registered => List.unmodifiable(_actions.values);

  bool contains(String id) => _actions.containsKey(id);

  CompanionAction? operator [](String id) => _actions[id];

  void register(CompanionAction action) {
    if (!action.definition.supported) return;
    _actions[action.id] = action;
  }

  void registerAll(Iterable<CompanionAction> actions) {
    for (final action in actions) {
      register(action);
    }
  }

  void unregister(String id) => _actions.remove(id);

  void unregisterAll(Iterable<String> ids) {
    for (final id in ids) {
      unregister(id);
    }
  }

  /// Metadata for everything that can be shown, including pending features.
  List<CompanionActionDefinition> get catalog =>
      CompanionActionCatalog.definitions;

  Future<void> execute(String id, CompanionActionInvocation invocation) async {
    final action = _actions[id];
    if (action == null || !action.enabled) return;
    await action.execute(invocation);
  }
}
