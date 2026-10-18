import 'package:anime_waifu/core/observability/feature_event_bus.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';

// ---------------------------------------------------------------------------
// C57 — AI State Coordination & UI Feedback
// AiStateCoordinator is a ChangeNotifier that enforces a strict state machine
// for the AI pipeline and broadcasts state transitions to the FeatureEventBus.
// ---------------------------------------------------------------------------

const _kTag = 'AiStateCoordinator';

/// The possible states of the AI voice + response pipeline.
enum AiState {
  idle,
  listening,
  processing,
  responding,
  error,
}

/// C57 — Singleton ChangeNotifier that owns the AI pipeline state machine.
///
/// Valid transitions:
///   idle       → listening
///   listening  → processing
///   processing → responding
///   responding → idle
///   any        → error
///   error      → idle
class AiStateCoordinator extends ChangeNotifier {
  AiStateCoordinator._();
  static final AiStateCoordinator instance = AiStateCoordinator._();

  AiState _state = AiState.idle;
  String? _errorMessage;

  // ── Getters ─────────────────────────────────────────────────────────────────

  /// The current pipeline state.
  AiState get currentState => _state;

  /// Non-null only when [currentState] is [AiState.error].
  String? get errorMessage => _errorMessage;

  // ── State transitions ────────────────────────────────────────────────────────

  /// Attempts to transition to [newState].
  ///
  /// Returns `true` on success.  Returns `false` (and logs a warning) when
  /// the transition is not permitted by the state machine.
  bool transition(AiState newState, {String? error}) {
    if (!_isValidTransition(_state, newState)) {
      AppLogger.warn(
        _kTag,
        'Invalid transition ${_state.name} → ${newState.name} — ignored',
      );
      return false;
    }

    final previous = _state;
    _state = newState;

    if (newState == AiState.error) {
      _errorMessage = error ?? 'Unknown AI error';
    } else {
      _errorMessage = null;
    }

    AppLogger.debug(_kTag, 'State: ${previous.name} → ${newState.name}');

    // Broadcast to event bus.
    FeatureEventBus.instance.emit(
      PerformanceEvent(
        metric: 'ai_state_transition',
        value: newState.index.toDouble(),
        unit: 'state',
        metadata: {
          'from': previous.name,
          'to': newState.name,
          if (_errorMessage != null) 'error': _errorMessage!,
        },
      ),
    );

    notifyListeners();
    return true;
  }

  // ── Convenience helpers ──────────────────────────────────────────────────────

  /// Convenience: transition to [AiState.error] with [message].
  void setError(String message) => transition(AiState.error, error: message);

  /// Convenience: reset from [AiState.error] back to [AiState.idle].
  void clearError() {
    if (_state == AiState.error) {
      transition(AiState.idle);
    }
  }

  // ── State machine rules ──────────────────────────────────────────────────────

  static bool _isValidTransition(AiState from, AiState to) {
    // Any state → error, error → idle are always allowed.
    if (to == AiState.error) return true;
    if (from == AiState.error && to == AiState.idle) return true;

    switch (from) {
      case AiState.idle:
        return to == AiState.listening;
      case AiState.listening:
        return to == AiState.processing;
      case AiState.processing:
        return to == AiState.responding;
      case AiState.responding:
        return to == AiState.idle;
      case AiState.error:
        return to == AiState.idle;
    }
  }
}
