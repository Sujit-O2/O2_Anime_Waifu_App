class Live2DService {
  static final Live2DService _instance = Live2DService._();
  factory Live2DService() => _instance;
  Live2DService._();

  /// Explicit singleton accessor for #19
  static Live2DService get instance => _instance;

  bool _isInitialized = false;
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

  Future<void> init(String modelPath) async {
    _isInitialized = true;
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
