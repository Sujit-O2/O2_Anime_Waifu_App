import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animation types for VRM models
enum VrmAnimationType {
  idle,
  wave,
  nod,
  shake,
  dance,
  custom,
}

/// VRM Animation Service - Controls 3D model animations
class VrmAnimationService extends ChangeNotifier {
  VrmAnimationService._();
  static final VrmAnimationService _instance = VrmAnimationService._();
  factory VrmAnimationService() => _instance;
  static VrmAnimationService get instance => _instance;

  // Current state
  VrmAnimationType _currentAnimation = VrmAnimationType.idle;
  bool _isAnimating = false;
  String? _currentAnimationId;
  int _animationLoopCount = 0;

  // Available animations
  final Map<VrmAnimationType, String> _animationScripts = {
    VrmAnimationType.idle: '''// Idle animation - subtle breathing
if (vrm) {
  const time = Date.now() * 0.001;
  vrm.humanoid.bones.spine.chest.rotation.x = Math.sin(time * 0.5) * 0.05;
}''',
    VrmAnimationType.wave: '''// Wave animation
if (vrm) {
  const time = Date.now() * 0.001;
  vrm.humanoid.bones.rightShoulder.rotation.z = Math.sin(time * 2) * 0.8;
  vrm.humanoid.bones.rightElbow.rotation.z = Math.sin(time * 2) * 0.5;
}''',
    VrmAnimationType.nod: '''// Nod animation
if (vrm) {
  const time = Date.now() * 0.001;
  vrm.humanoid.bones.neck.rotation.x = Math.sin(time * 1.5) * 0.15;
}''',
    VrmAnimationType.shake: '''// Shake head animation
if (vrm) {
  const time = Date.now() * 0.001;
  vrm.humanoid.bones.neck.rotation.y = Math.sin(time * 3) * 0.2;
}''',
    VrmAnimationType.dance: '''// Simple dance animation
if (vrm) {
  const time = Date.now() * 0.001;
  vrm.humanoid.bones.spine.chest.rotation.x = Math.sin(time * 2) * 0.1;
  vrm.humanoid.bones.spine.chest.rotation.y = Math.sin(time * 1.5) * 0.1;
  vrm.humanoid.bones.rightShoulder.rotation.z = Math.sin(time * 2) * 0.5;
  vrm.humanoid.bones.leftShoulder.rotation.z = Math.sin(time * 2 + Math.PI) * 0.5;
}''',
  };

  // Getters
  VrmAnimationType get currentAnimation => _currentAnimation;
  bool get isAnimating => _isAnimating;
  String? get currentAnimationId => _currentAnimationId;
  int get animationLoopCount => _animationLoopCount;

  // Play animation
  Future<void> play(VrmAnimationType type, {bool loop = true}) async {
    _currentAnimation = type;
    _isAnimating = true;
    _animationLoopCount = 0;
    _currentAnimationId = _generateId();
    notifyListeners();
    
    if (loop) {
      _startLoop();
    }
  }

  // Play custom animation script
  Future<void> playCustom(String script, {bool loop = true}) async {
    _currentAnimation = VrmAnimationType.custom;
    _isAnimating = true;
    _animationLoopCount = 0;
    _currentAnimationId = _generateId();
    notifyListeners();
    
    if (loop) {
      _customScript = script;
      _startLoop();
    }
  }

  // Stop animation
  Future<void> stop() async {
    _isAnimating = false;
    _currentAnimationId = null;
    notifyListeners();
    _stopLoop();
  }

  // Stop loop
  void _stopLoop() {
    _loopTimer?.cancel();
    _loopTimer = null;
  }

  // Start loop
  Timer? _loopTimer;
  String? _customScript;
  
  void _startLoop() {
    _stopLoop();
    _loopTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _animationLoopCount++;
      notifyListeners();
    });
  }

  // Get animation script for current animation
  String getAnimationScript() {
    if (_customScript != null) {
      return _customScript!;
    }
    return _animationScripts[_currentAnimation] ?? '';
  }

  // Trigger one-time animation
  Future<void> trigger(VrmAnimationType type, {Duration? duration}) async {
    final prevAnimation = _currentAnimation;
    await play(type, loop: false);
    
    if (duration != null) {
      await Future.delayed(duration);
      await play(prevAnimation);
    }
  }

  // React to user interaction
  Future<void> reactToTap() async {
    await trigger(VrmAnimationType.wave, duration: const Duration(seconds: 1));
  }

  Future<void> reactToVoice() async {
    await trigger(VrmAnimationType.nod, duration: const Duration(seconds: 1));
  }

  Future<void> reactToError() async {
    await trigger(VrmAnimationType.shake, duration: const Duration(seconds: 1));
  }

  Future<void> reactToSuccess() async {
    await trigger(VrmAnimationType.dance, duration: const Duration(seconds: 2));
  }

  // Generate unique ID
  String _generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(10000)}';
  }

  @override
  void dispose() {
    _stopLoop();
    super.dispose();
  }
}
