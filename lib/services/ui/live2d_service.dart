import 'package:flutter/services.dart';

class Live2DService {
  /// Path of the bundled Live2D model, or `null` when no model ships.
  ///
  /// No model is committed today. To add one, drop it under `assets/live2d/`,
  /// declare the directory in pubspec.yaml, and point this at it — nothing
  /// else needs to change, and [init] will start reporting success.
  static const String? bundledModelPath = null;

  static final Live2DService _instance = Live2DService._();
  factory Live2DService() => _instance;
  Live2DService._();

  /// Explicit singleton accessor for #19
  static Live2DService get instance => _instance;

  bool _isInitialized = false;
  String? _modelPath;
  double _expression = 0.0;
  String _currentMotion = 'idle';

  final Map<String, String> _expressions = {
    'happy': 'joy',
    'sad': 'sad',
    'excited': 'excited',
    'confused': 'confused',
    'angry': 'angry',
    'kiss': 'kiss',
    'wink': 'wink',
  };

  /// Path of the last model passed to [init], whether or not it was bundled.
  String? get modelPath => _modelPath;

  /// `true` only when the requested model is actually present in the bundle.
  ///
  /// With no model bundled this stays `false` and callers must not assume a
  /// live model — reporting success for a model that cannot load would hide
  /// the gap instead of surfacing it.
  Future<bool> init([String? modelPath = bundledModelPath]) async {
    _modelPath = modelPath;
    _isInitialized = modelPath != null && await _isBundled(modelPath);
    return _isInitialized;
  }

  Future<bool> _isBundled(String modelPath) async {
    try {
      await rootBundle.load(modelPath);
      return true;
    } catch (e) {
      return false;
    }
  }

  void setExpression(String mood) {
    final expression = _expressions[mood] ?? 'joy';
    _currentMotion = expression;
    _expression = _getExpressionValue(expression);
  }

  double _getExpressionValue(String expression) {
    switch (expression) {
      case 'joy':
        return 1.0;
      case 'sad':
        return -0.5;
      case 'excited':
        return 1.5;
      case 'confused':
        return 0.2;
      case 'angry':
        return -0.8;
      case 'kiss':
        return 0.8;
      case 'wink':
        return 0.3;
      default:
        return 0.5;
    }
  }

  void triggerMotion(String motion) {
    _currentMotion = motion;
  }

  String get currentMotion => _currentMotion;
  double get expression => _expression;
  bool get isInitialized => _isInitialized;
}
