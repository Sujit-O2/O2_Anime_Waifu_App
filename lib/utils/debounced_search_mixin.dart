/// AM1 — Debounced async search mixin.
///
/// Rapid typing previously fired parallel `LifeSearchService.search` calls
/// with no cancellation: slower earlier queries could overwrite newer results
/// (race) and leak timers. This mixin debounces input, assigns a monotonic
/// token per execution, and drops stale results.
library;

import 'dart:async';

import 'package:anime_waifu/utils/app_ui_constants.dart';
import 'package:anime_waifu/utils/o2_async_utils.dart';
import 'package:flutter/widgets.dart';

/// Mixin for State classes performing debounced async search.
mixin DebouncedSearchMixin<T extends StatefulWidget> on State<T> {
  late final Debouncer _searchDebouncer = Debouncer(
    delay: AppDurations.searchDebounce,
  );
  int _searchToken = 0;
  bool _searchDisposed = false;

  /// Call from `onChanged` / chip taps. Only [query]s with
  /// length >= [AppDurations.searchMinQueryLength] (or empty-clear) run.
  @protected
  void debouncedSearch(
    String query,
    Future<void> Function(String q, int token) run,
  ) {
    _searchDebouncer.run(() {
      if (_searchDisposed || !mounted) return;
      final token = ++_searchToken;
      unawaited(run(query, token));
    });
  }

  /// Returns true when [token] is still the latest issued search.
  @protected
  bool searchTokenIsCurrent(int token) => token == _searchToken;

  /// Invalidate in-flight searches (e.g. on filter change).
  @protected
  void invalidateSearch() => _searchToken++;

  @override
  void dispose() {
    _searchDisposed = true;
    _searchDebouncer.dispose();
    super.dispose();
  }
}
