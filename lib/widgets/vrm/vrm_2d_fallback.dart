import 'dart:async';
import 'dart:math' as math;

import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

enum Vrm2DExpression {
  neutral,
  happy,
  thinking,
  excited,
  surprised,
  relaxed,
  sleepy,
  sad,
}

/// FEAT-3D-010: 2D fallback companion view.
///
/// Shown when WebGL is unavailable or the user forces 2D mode. It renders the
/// current waifu's `avatar.webp` with:
///  * idle physics sway — a damped spring on the rotation angle, kicked at
///    random intervals and by horizontal drags,
///  * periodic blinking — a quick scaleY squash on a 2.2–4.8s timer,
///  * a lip-sync mouth driven by the TTS speaking flag (the overlay reuses its
///    `_onSpeakStarted` / `_onSpeakStopped` hooks to feed [speaking]).
class Vrm2DFallback extends StatefulWidget {
  const Vrm2DFallback({
    super.key,
    required this.avatarAsset,
    this.speaking = false,
    this.expression = Vrm2DExpression.neutral,
    this.lipSyncService,
  });

  /// Asset path of the waifu avatar (e.g. `assets/img/zero_two/avatar.webp`).
  final String avatarAsset;

  /// Whether TTS is currently speaking (drives the mouth overlay).
  final bool speaking;
  final Vrm2DExpression expression;

  /// Optional lip-sync service instance (defaults to [AvatarLipSyncService.instance]).
  final AvatarLipSyncService? lipSyncService;

  @override
  State<Vrm2DFallback> createState() => _Vrm2DFallbackState();
}

class _Vrm2DFallbackState extends State<Vrm2DFallback>
    with SingleTickerProviderStateMixin {
  static const double _swayLimit = 0.12;
  static const Duration _swayKickPeriod = Duration(milliseconds: 2600);
  static const Duration _blinkDuration = Duration(milliseconds: 130);
  static const Duration _mouthTick = Duration(milliseconds: 90);

  late final AnimationController _sway;
  Timer? _swayTimer;
  Timer? _blinkTimer;
  Timer? _mouthTimer;
  bool _blink = false;
  double _mouthOpen = 0;
  Map<String, double> _currentVisemes = <String, double>{};
  final math.Random _rng = math.Random();

  AvatarLipSyncService get _effectiveLipSync =>
      widget.lipSyncService ?? AvatarLipSyncService.instance;

  @override
  void initState() {
    super.initState();
    _sway = AnimationController(
      vsync: this,
      lowerBound: -_swayLimit,
      upperBound: _swayLimit,
    );
    _sway.value = 0;
    _kickSway(0);
    _swayTimer = Timer.periodic(_swayKickPeriod, (_) {
      _kickSway((_rng.nextDouble() - 0.5) * _swayLimit);
    });
    _scheduleBlink();
    _effectiveLipSync.addListener(_onLipSyncChanged);
    if (widget.speaking || _effectiveLipSync.isSpeaking) {
      _syncLipSyncState();
      _startMouth();
    }
  }

  void _onLipSyncChanged() {
    if (!mounted) return;
    _syncLipSyncState();
  }

  void _syncLipSyncState() {
    final isSpeaking = widget.speaking || _effectiveLipSync.isSpeaking;
    if (isSpeaking) {
      final open = _effectiveLipSync.mouthOpen;
      setState(() {
        if (open > 0) {
          _mouthOpen = open;
          _currentVisemes = Map<String, double>.from(
            _effectiveLipSync.visemeWeights,
          );
        } else if (_mouthOpen == 0) {
          _mouthOpen = 0.45;
        }
      });
    } else if (_mouthOpen > 0) {
      setState(() {
        _mouthOpen = 0;
        _currentVisemes.clear();
      });
    }
  }

  @override
  void didUpdateWidget(Vrm2DFallback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lipSyncService != oldWidget.lipSyncService) {
      (oldWidget.lipSyncService ?? AvatarLipSyncService.instance)
          .removeListener(_onLipSyncChanged);
      _effectiveLipSync.addListener(_onLipSyncChanged);
    }
    if (widget.speaking != oldWidget.speaking) {
      if (widget.speaking) {
        _startMouth();
      } else {
        _stopMouth();
      }
    }
  }

  @override
  void dispose() {
    _effectiveLipSync.removeListener(_onLipSyncChanged);
    _swayTimer?.cancel();
    _swayTimer = null;
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _mouthTimer?.cancel();
    _mouthTimer = null;
    _sway.dispose();
    super.dispose();
  }

  /// Starts a damped spring toward [target] (radians of rotation).
  void _kickSway(double target) {
    final simulation = SpringSimulation(
      const SpringDescription(mass: 1.0, stiffness: 32, damping: 5.5),
      _sway.value,
      target.clamp(-_swayLimit, _swayLimit),
      0,
    );
    unawaited(_sway.animateWith(simulation));
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: 2200 + _rng.nextInt(2600)), () {
      if (!mounted) return;
      setState(() => _blink = true);
      Timer(_blinkDuration, () {
        if (mounted) setState(() => _blink = false);
      });
      _scheduleBlink();
    });
  }

  void _startMouth() {
    _mouthTimer?.cancel();
    _mouthTimer = Timer.periodic(_mouthTick, (_) {
      if (!mounted) return;
      final open = _effectiveLipSync.mouthOpen;
      if (open > 0) {
        setState(() {
          _mouthOpen = open;
          _currentVisemes = Map<String, double>.from(
            _effectiveLipSync.visemeWeights,
          );
        });
      } else if (_effectiveLipSync.isSpeaking || widget.speaking) {
        // Speaking but no amplitude data yet (e.g. FlutterTts without progress
        // callbacks). Keep mouth at a neutral open level instead of snapping
        // to random values — avoids wild flapping during TTS pauses.
        setState(() => _mouthOpen = 0.45);
      } else {
        // Not speaking at all — close the mouth.
        setState(() {
          _mouthOpen = 0;
          _currentVisemes.clear();
        });
      }
    });
  }

  void _stopMouth() {
    _mouthTimer?.cancel();
    _mouthTimer = null;
    if (mounted) {
      setState(() {
        _mouthOpen = 0;
        _currentVisemes.clear();
      });
    }
  }

  double _calculateMouthWidth() {
    final aa = _currentVisemes['aa'] ?? 0.0;
    final oh = _currentVisemes['oh'] ?? 0.0;
    final ee = _currentVisemes['ee'] ?? 0.0;
    final ih = _currentVisemes['ih'] ?? 0.0;
    final ou = _currentVisemes['ou'] ?? 0.0;
    return (26.0 + (aa * 3.0) - (oh * 8.0) - (ou * 10.0) + (ee * 10.0) + (ih * 8.0))
        .clamp(14.0, 38.0);
  }

  double _calculateMouthHeight() {
    final aa = _currentVisemes['aa'] ?? 0.0;
    final oh = _currentVisemes['oh'] ?? 0.0;
    final ee = _currentVisemes['ee'] ?? 0.0;
    final ih = _currentVisemes['ih'] ?? 0.0;
    final ou = _currentVisemes['ou'] ?? 0.0;
    final baseH = 4.0 + 12.0 * _mouthOpen;
    return (baseH + (aa * 6.0) + (oh * 4.0) - (ee * 3.0) - (ih * 3.0) + (ou * 2.0))
        .clamp(3.0, 24.0);
  }

  BorderRadius _calculateMouthBorderRadius() {
    final oh = _currentVisemes['oh'] ?? 0.0;
    final ou = _currentVisemes['ou'] ?? 0.0;
    final ee = _currentVisemes['ee'] ?? 0.0;
    if (oh > 0.3 || ou > 0.3) {
      return BorderRadius.circular(16);
    }
    if (ee > 0.3) {
      return BorderRadius.circular(4);
    }
    return BorderRadius.circular(14);
  }

  IconData _expressionIcon() => switch (widget.expression) {
    Vrm2DExpression.neutral => Icons.favorite_rounded,
    Vrm2DExpression.happy => Icons.sentiment_satisfied_alt_rounded,
    Vrm2DExpression.thinking => Icons.psychology_alt_rounded,
    Vrm2DExpression.excited => Icons.auto_awesome_rounded,
    Vrm2DExpression.surprised => Icons.sentiment_very_satisfied_rounded,
    Vrm2DExpression.relaxed => Icons.self_improvement_rounded,
    Vrm2DExpression.sleepy => Icons.bedtime_rounded,
    Vrm2DExpression.sad => Icons.sentiment_dissatisfied_rounded,
  };

  Color _expressionColor() => switch (widget.expression) {
    Vrm2DExpression.neutral => Colors.pinkAccent,
    Vrm2DExpression.happy => Colors.amberAccent,
    Vrm2DExpression.thinking => Colors.cyanAccent,
    Vrm2DExpression.excited => Colors.greenAccent,
    Vrm2DExpression.surprised => Colors.orangeAccent,
    Vrm2DExpression.relaxed => Colors.lightBlueAccent,
    Vrm2DExpression.sleepy => Colors.indigoAccent,
    Vrm2DExpression.sad => Colors.blueGrey,
  };

  String _expressionLabel() => switch (widget.expression) {
    Vrm2DExpression.neutral => 'neutral',
    Vrm2DExpression.happy => 'happy',
    Vrm2DExpression.thinking => 'thinking',
    Vrm2DExpression.excited => 'excited',
    Vrm2DExpression.surprised => 'surprised',
    Vrm2DExpression.relaxed => 'relaxed',
    Vrm2DExpression.sleepy => 'sleepy',
    Vrm2DExpression.sad => 'sad',
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '2D companion fallback',
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) =>
                _kickSway(_sway.value + details.delta.dx * 0.004),
            onHorizontalDragEnd: (_) => _kickSway(0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Transform.rotate(
                    angle: _sway.value,
                    alignment: Alignment.bottomCenter,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 1.0,
                        end: _blink ? 0.05 : 1.0,
                      ),
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOut,
                      builder: (context, scaleY, child) =>
                          Transform.scale(scaleY: scaleY, child: child),
                      child: Image.asset(
                        widget.avatarAsset,
                        key: const Key('vrm2d-avatar'),
                        fit: BoxFit.contain,
                        width: constraints.maxWidth,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: const Alignment(0, 0.24),
                    child: AnimatedOpacity(
                      opacity: _mouthOpen > 0 ? 1 : 0,
                      duration: const Duration(milliseconds: 80),
                      child: AnimatedContainer(
                        key: const Key('vrm2d-mouth'),
                        duration: const Duration(milliseconds: 80),
                        width: _calculateMouthWidth(),
                        height: _calculateMouthHeight(),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: _calculateMouthBorderRadius(),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.expression != Vrm2DExpression.neutral)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Semantics(
                      container: true,
                      label: 'Companion ${_expressionLabel()} expression',
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Container(
                          key: ValueKey(widget.expression),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.52),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _expressionColor().withValues(alpha: 0.8),
                            ),
                          ),
                          child: Icon(
                            _expressionIcon(),
                            key: ValueKey(
                              'vrm2d-expression-${_expressionLabel()}',
                            ),
                            color: _expressionColor(),
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
