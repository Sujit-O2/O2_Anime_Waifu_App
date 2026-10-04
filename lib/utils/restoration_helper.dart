/// AM12 — State restoration helpers.
///
/// Root [MaterialApp] sets `restorationScopeId: 'o2_app'` (see main.dart),
/// which enables the restoration framework. Individual screens mix in
/// [RestorableSearchState] (or plain `RestorationMixin`) and register their
/// controllers / selected filters so back-stack kills and process death
/// restore search text instead of losing it.
library;

import 'package:flutter/material.dart';

/// Reusable restoration IDs shared across major screens.
abstract final class RestorationIds {
  static const String lifeSearchText = 'life_search_text';
  static const String lifeSearchFilter = 'life_search_filter';
  static const String watchlistQuery = 'watchlist_query';
  static const String chatDraftPrefix = 'chat_draft_';
}

/// Mixin for search-style screens: restorable query + filter index.
mixin RestorableSearchState<T extends StatefulWidget> on State<T> {
  late final RestorableString searchQuery;
  late final RestorableInt searchFilter;

  String get restorationQueryId;
  String get restorationFilterId;

  void initRestorableSearch({String initialQuery = '', int initialFilter = 0}) {
    searchQuery = RestorableString(initialQuery);
    searchFilter = RestorableInt(initialFilter);
  }

  @override
  void dispose() {
    searchQuery.dispose();
    searchFilter.dispose();
    super.dispose();
  }
}
