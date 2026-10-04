/// C33 — Rebuild Profiling & Unnecessary Rebuild Reduction
///
/// ## Philosophy
/// Every `setState` / `notifyListeners` that rebuilds a widget that does not
/// visually change is wasted CPU. This file provides three tools to keep
/// rebuilds surgical:
///
/// 1. [SelectiveRebuildMixin] — tracks how many times a State rebuilds and
///    logs a warning when that exceeds a threshold (debug builds only).
///    Also provides a `shouldRebuild<T>` helper used with `Selector`.
///
/// 2. [RepaintBoundaryWrapper] — a drop-in wrapper that isolates a heavy
///    subtree into its own composited layer so it never triggers a repaint
///    in the surrounding widget tree.
///
/// 3. Pattern documentation — see the examples section below.
///
/// ## Selector vs Consumer
///
/// **ALWAYS** prefer `Selector` over `Consumer`:
/// ```dart
/// // ❌ BAD — rebuilds whenever any field on MyProvider changes
/// Consumer<MyProvider>(
///   builder: (_, p, __) => Text(p.username),
/// );
///
/// // ✅ GOOD — rebuilds ONLY when username changes
/// Selector<MyProvider, String>(
///   selector: (_, p) => p.username,
///   builder: (_, name, __) => Text(name),
/// );
/// ```
///
/// ## const constructors
///
/// Use `const` on every widget where the constructor allows:
/// ```dart
/// // ❌ BAD
/// Padding(padding: EdgeInsets.all(8), child: Text('hello'));
///
/// // ✅ GOOD
/// const Padding(padding: EdgeInsets.all(8), child: Text('hello'));
/// ```
///
/// ## RepaintBoundary on heavy painters
///
/// Wrap any widget that runs expensive `CustomPainter` or is animated
/// independently:
/// ```dart
/// RepaintBoundary(child: ParticleField(...))
/// ```
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SelectiveRebuildMixin
// ─────────────────────────────────────────────────────────────────────────────

/// Mixin for [State] subclasses that want to track unnecessary rebuilds.
///
/// In debug builds the mixin counts every call to [build] and logs a warning
/// when the count surpasses [rebuildWarnThreshold] within a single second.
///
/// ### Usage
/// ```dart
/// class _MyWidgetState extends State<MyWidget>
///     with SelectiveRebuildMixin<MyWidget> {
///   @override
///   Widget build(BuildContext context) {
///     trackBuild(); // call once at the top of build()
///     return ...;
///   }
/// }
/// ```
mixin SelectiveRebuildMixin<T extends StatefulWidget> on State<T> {
  /// How many rebuilds per second before a warning is logged (debug only).
  static const int rebuildWarnThreshold = 10;

  int _buildCount = 0;
  DateTime _windowStart = DateTime.now();

  /// Call at the top of [build] to track rebuild rate in debug mode.
  @protected
  void trackBuild() {
    if (!kDebugMode) return;
    final now = DateTime.now();
    if (now.difference(_windowStart) > const Duration(seconds: 1)) {
      _buildCount = 0;
      _windowStart = now;
    }
    _buildCount++;
    if (_buildCount >= rebuildWarnThreshold) {
      AppLogger.warn(
        'SelectiveRebuild',
        '${widget.runtimeType} rebuilt $_buildCount times in 1 second — '
            'consider Selector<> or memoisation.',
      );
    }
  }

  /// Returns `true` when [prev] and [next] are different (non-equal).
  ///
  /// Suitable as the `shouldRebuild` callback inside a custom [Selector]:
  /// ```dart
  /// Selector<MyProv, MyModel>(
  ///   selector: (_, p) => p.model,
  ///   shouldRebuild: shouldRebuild,  // from this mixin
  ///   builder: ...
  /// )
  /// ```
  @protected
  bool shouldRebuild<V>(V prev, V next) => prev != next;
}

// ─────────────────────────────────────────────────────────────────────────────
// RepaintBoundaryWrapper
// ─────────────────────────────────────────────────────────────────────────────

/// Wraps [child] in a [RepaintBoundary] that can be conditionally disabled.
///
/// Use this around any subtree that:
///   • Contains a `CustomPainter` (particle system, waveform, etc.)
///   • Animates independently (looping animations, pulsing avatars)
///   • Is expensive to rasterize but stable across parent rebuilds
///
/// ```dart
/// RepaintBoundaryWrapper(
///   // enabled defaults to true; set to false on low-end devices if needed
///   child: ParticleBackground(),
/// )
/// ```
class RepaintBoundaryWrapper extends StatelessWidget {
  /// The subtree to isolate.
  final Widget child;

  /// When `false` the [RepaintBoundary] is omitted (useful for low-end device
  /// bypass where the extra composited layer is more expensive than the repaint).
  final bool enabled;

  const RepaintBoundaryWrapper({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return RepaintBoundary(child: child);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RebuildDebugger (debug-mode only observer)
// ─────────────────────────────────────────────────────────────────────────────

/// Wraps [child] and prints its key + a counter to the console every time it
/// rebuilds. Only active in debug builds; in release it is a transparent
/// pass-through with zero overhead.
///
/// ```dart
/// RebuildDebugger(
///   label: 'ChatBubble',
///   child: ChatBubble(message: msg),
/// )
/// ```
class RebuildDebugger extends StatefulWidget {
  final Widget child;
  final String label;

  const RebuildDebugger({super.key, required this.child, required this.label});

  @override
  State<RebuildDebugger> createState() => _RebuildDebuggerState();
}

class _RebuildDebuggerState extends State<RebuildDebugger> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      _count++;
      AppLogger.debug('RebuildDebugger', '${widget.label} rebuilt #$_count');
    }
    return widget.child;
  }
}
