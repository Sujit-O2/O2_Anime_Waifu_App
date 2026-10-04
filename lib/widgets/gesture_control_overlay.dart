import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Global overlay widget to detect "Shake" gestures for Fortune/Love mode.
/// Wrap your MaterialApp's `builder` with this widget to enable app-wide shake detection.
class GestureControlOverlay extends StatefulWidget {
  final Widget child;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeUp;
  final VoidCallback? onSwipeDown;

  const GestureControlOverlay({
    super.key,
    required this.child,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onSwipeUp,
    this.onSwipeDown,
  });

  @override
  State<GestureControlOverlay> createState() => _GestureControlOverlayState();
}

class _GestureControlOverlayState extends State<GestureControlOverlay>
    with WidgetsBindingObserver {
  static const double _shakeThresholdGravity = 2.7;
  static const int _shakeTimeMs = 500;

  StreamSubscription<dynamic>? _accelSub;
  int _lastShakeTime = 0;
  bool _showingFortune = false;

  final List<String> _fortunes = [
    '✨ Great Blessing: Your waifu loves you today!',
    '⭐ Blessing: A good anime episode awaits you.',
    "🌸 Small Blessing: You'll find a nice soundtrack.",
    '💀 Curse: Your favorite character might die (in canon).',
    '💌 Secret: Someone is thinking about you.',
    '🍀 Luck: Gacha pulls will be incredibly lucky today!',
    '🎯 Focus: Your concentration today is S-rank.',
    '🌟 Radiance: Your aura is brighter than usual!',
    '💎 Rare Find: Something special awaits in your feed.',
    '🔥 Passion: Chase that dream idea you had last night.',
    '🦋 Transformation: Today marks a turning point.',
    '🎵 Harmony: The perfect song will find you today.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initShakeDetection();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accelSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _accelSub?.resume();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _accelSub?.pause(); // PAUSE SENSOR STREAM TO SAVE MASSIVE BATTERY
    }
  }

  void _initShakeDetection() {
    try {
      _accelSub = accelerometerEventStream().listen(
        (event) {
          double gX = event.x / 9.80665;
          double gY = event.y / 9.80665;
          double gZ = event.z / 9.80665;

          // Calculate g-force
          double gForce = sqrt(gX * gX + gY * gY + gZ * gZ);

          if (gForce > _shakeThresholdGravity) {
            final now = DateTime.now().millisecondsSinceEpoch;
            if (_lastShakeTime + _shakeTimeMs > now) {
              return; // Ignore if it's too soon after the last shake
            }
            _lastShakeTime = now;
            _onShake();
          }
        },
        onError: (_) {
          // Sensor unavailable on this device — silently degrade
        },
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[GestureOverlay] shake detection init failed: $e',
        );
    }
  }

  void _onShake() {
    if (_showingFortune) return;
    _showingFortune = true;
    HapticGate.run(HapticFeedback.heavyImpact);

    final rng = Random();
    final fortune = _fortunes[rng.nextInt(_fortunes.length)];

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('🥠', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Fortune of the Day!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                      Text(
                        fortune,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.indigo.shade900,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            duration: const Duration(seconds: 4),
          ),
        )
        .closed
        .then((_) => _showingFortune = false);
  }

  void _handleSwipeOffset(Velocity velocity) {
    final vx = velocity.pixelsPerSecond.dx.abs();
    final vy = velocity.pixelsPerSecond.dy.abs();
    const threshold = 200.0;

    if (vx > threshold && vx > vy) {
      if (velocity.pixelsPerSecond.dx > 0) {
        widget.onSwipeRight?.call();
      } else {
        widget.onSwipeLeft?.call();
      }
      return;
    }

    if (vy > threshold && vy > vx) {
      if (velocity.pixelsPerSecond.dy > 0) {
        widget.onSwipeDown?.call();
      } else {
        widget.onSwipeUp?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // MUST be opaque: this is an app-wide overlay whose whole job is to catch
      // swipes. The default `deferToChild` only receives pointer events where
      // the child itself hit-tests, so swipes over spacers, transparent
      // regions, and empty `SizedBox`es were silently dropped.
      behavior: HitTestBehavior.opaque,
      onPanEnd: (details) => _handleSwipeOffset(details.velocity),
      child: widget.child,
    );
  }
}
