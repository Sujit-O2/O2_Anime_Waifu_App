import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Section loading state (HOME-014).
enum SectionStatus {
  loading,
  loaded,
  empty,
  stale,
  failed,
}

/// Metadata describing the origin and freshness of section data (HOME-005, HOME-011).
class SectionMetadata {
  final String sourceName;
  final DateTime lastUpdated;
  final bool isOfflineCached;

  const SectionMetadata({
    required this.sourceName,
    required this.lastUpdated,
    this.isOfflineCached = false,
  });

  /// Human-readable freshness label (HOME-005, HOME-011).
  String get freshnessLabel {
    final diff = DateTime.now().difference(lastUpdated);
    String age;
    if (diff.inSeconds < 60) {
      age = 'Just now';
    } else if (diff.inMinutes < 60) {
      age = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      age = '${diff.inHours}h ago';
    } else {
      age = '${diff.inDays}d ago';
    }

    if (isOfflineCached) {
      return 'Cached offline ($age) • $sourceName';
    }
    return 'Updated $age • $sourceName';
  }
}

/// A container for an individual dashboard section's data and state (HOME-004, HOME-014).
class DashboardSectionState<T> {
  final String sectionId;
  final SectionStatus status;
  final T? data;
  final String? errorMessage;
  final SectionMetadata? metadata;

  const DashboardSectionState({
    required this.sectionId,
    this.status = SectionStatus.loading,
    this.data,
    this.errorMessage,
    this.metadata,
  });

  bool get hasUsableData => data != null && (status == SectionStatus.loaded || status == SectionStatus.stale);
  bool get isFirstVisit => status == SectionStatus.empty;
}

/// Starter content for fresh installs before usage history exists (HOME-003).
class FirstVisitDashboardData {
  final String greetingTitle;
  final String companionIntro;
  final List<String> recommendedStarterTasks;

  const FirstVisitDashboardData({
    this.greetingTitle = 'Welcome, Darling!',
    this.companionIntro = 'I am Zero Two. Talk with me, set daily routines, and let us grow our bond.',
    this.recommendedStarterTasks = const [
      'Say hello in chat',
      'Set your morning wake-up time',
      'Pick a favorite wallpaper',
    ],
  });
}

/// HOME-003, HOME-004, HOME-005, HOME-011, HOME-014:
/// Coordinates independent loading, error isolation, freshness tracking, and first-visit states.
class DashboardSectionCoordinator {
  final Map<String, DashboardSectionState<dynamic>> _sectionStates = {};

  DashboardSectionState<dynamic> getSectionState(String sectionId) {
    return _sectionStates[sectionId] ??
        DashboardSectionState<dynamic>(
          sectionId: sectionId,
          status: SectionStatus.loading,
        );
  }

  /// HOME-004: Loads a section independently with full error boundary isolation.
  Future<void> loadSection<T>({
    required String sectionId,
    required Future<T?> Function() fetcher,
    required String sourceName,
    T? cachedFallback,
    bool isNetworkAvailable = true,
  }) async {
    _sectionStates[sectionId] = DashboardSectionState<T>(
      sectionId: sectionId,
      status: SectionStatus.loading,
      data: cachedFallback,
    );

    try {
      if (!isNetworkAvailable && cachedFallback != null) {
        // HOME-011: Offline cached display
        _sectionStates[sectionId] = DashboardSectionState<T>(
          sectionId: sectionId,
          status: SectionStatus.stale,
          data: cachedFallback,
          metadata: SectionMetadata(
            sourceName: sourceName,
            lastUpdated: DateTime.now().subtract(const Duration(hours: 1)),
            isOfflineCached: true,
          ),
        );
        return;
      }

      final result = await fetcher();

      if (result == null) {
        // HOME-003: Empty / first-visit state
        _sectionStates[sectionId] = DashboardSectionState<T>(
          sectionId: sectionId,
          status: SectionStatus.empty,
          data: null,
          metadata: SectionMetadata(
            sourceName: sourceName,
            lastUpdated: DateTime.now(),
          ),
        );
      } else {
        _sectionStates[sectionId] = DashboardSectionState<T>(
          sectionId: sectionId,
          status: SectionStatus.loaded,
          data: result,
          metadata: SectionMetadata(
            sourceName: sourceName,
            lastUpdated: DateTime.now(),
            isOfflineCached: false,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.warn('DashboardSection', 'Section $sectionId failed to load: $e', e, st);

      // Section error boundary: If cached fallback exists, keep stale data visible (HOME-014)
      if (cachedFallback != null) {
        _sectionStates[sectionId] = DashboardSectionState<T>(
          sectionId: sectionId,
          status: SectionStatus.stale,
          data: cachedFallback,
          errorMessage: e.toString(),
          metadata: SectionMetadata(
            sourceName: sourceName,
            lastUpdated: DateTime.now().subtract(const Duration(hours: 2)),
            isOfflineCached: true,
          ),
        );
      } else {
        _sectionStates[sectionId] = DashboardSectionState<T>(
          sectionId: sectionId,
          status: SectionStatus.failed,
          errorMessage: e.toString(),
        );
      }
    }
  }

  /// HOME-003: Generates default starter card for first visit.
  FirstVisitDashboardData getFirstVisitState() {
    return const FirstVisitDashboardData();
  }

  @visibleForTesting
  void reset() {
    _sectionStates.clear();
  }
}
