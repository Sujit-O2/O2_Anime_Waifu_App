// TODO(#304): Duplicate file — canonical is lib/widgets/particle_effects_engine.dart
// This lightweight ParticleEngine (services/ui) is deprecated in favor of the
// full-featured ParticleEffects widget with presets in widgets/particle_effects_engine.dart.
// Kept for backward compatibility; new code should import the widget version.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

class Particle {
  double x;
  double y;
  double dx;
  double dy;
  double radius;
  final Color color;
  double opacity;

  Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    this.opacity = 1.0,
  })  : dx = Random().nextDouble() * 2 - 1,
        dy = Random().nextDouble() * 2 - 1;

  void update() {
    x += dx;
    y += dy;
    opacity -= 0.01;
  }

  bool get isDead => opacity <= 0;
}

class ParticleEngine extends ChangeNotifier {
  final List<Particle> _particles = [];
  final Color _baseColor;

  ParticleEngine({Color? baseColor}) : _baseColor = baseColor ?? Colors.pink;

  List<Particle> get particles => List.unmodifiable(_particles);

  void emit({int count = 1, double x = 0, double y = 0}) {
    for (int i = 0; i < count; i++) {
      final radius = Random().nextDouble() * 6 + 2;
      final particle = Particle(
        x: x,
        y: y,
        radius: radius,
        color: _baseColor,
      );
      _particles.add(particle);
    }
    notifyListeners();
  }

  void update() {
    _particles.removeWhere((p) {
      p.update();
      return p.isDead;
    });
    notifyListeners();
  }

  void clear() {
    _particles.clear();
    notifyListeners();
  }

  Future<void> animateEmit({int count = 5, Duration duration = const Duration(seconds: 2)}) async {
    final step = duration ~/ count;
    for (int i = 0; i < count; i++) {
      await Future.delayed(step, () {
        emit(count: 3);
      });
    }
  }
}