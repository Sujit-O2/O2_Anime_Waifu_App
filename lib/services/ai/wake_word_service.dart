import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

class WakeWordService {
  static final WakeWordService _instance = WakeWordService._();
  factory WakeWordService() => _instance;
  WakeWordService._();

  static const List<String> _wakePhrases = [
    'zero two',
    'zerotwo', 
    'baby girl',
    'darling',
    'o2',
  ];

  final StreamController<String> _detectionController = StreamController<String>.broadcast();
  Stream<String> get onDetected => _detectionController.stream;
  
  bool _isListening = false;
  Timer? _listenTimer;
  final List<String> _recentInputs = [];

  Future<void> init() async {
    // Initialize wake word service
  }

  Future<void> startListening() async {
    if (_isListening) return;
    _isListening = true;
    
    _listenTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _checkRecentInputs();
    });
    
    AppLogger.info('WakeWord', 'Started listening for wake words');
  }

  void stopListening() {
    _isListening = false;
    _listenTimer?.cancel();
    _listenTimer = null;
    AppLogger.info('WakeWord', 'Stopped listening');
  }

  void processInput(String text) {
    _recentInputs.add(text.toLowerCase());
    if (_recentInputs.length > 10) {
      _recentInputs.removeAt(0);
    }
    _checkRecentInputs();
  }

  void _checkRecentInputs() {
    final combined = _recentInputs.join(' ').toLowerCase();
    for (final phrase in _wakePhrases) {
      if (combined.contains(phrase)) {
        _detectionController.add(phrase);
        _recentInputs.clear();
        break;
      }
    }
  }

  /// Async dispose is intentional here: we must await the broadcast
  /// StreamController close before releasing resources. Callers that
  /// implement SingletonCloseable or similar may call this without
  /// awaiting — that is acceptable since the stream will drain
  /// regardless.
  Future<void> dispose() async {
    await _detectionController.close();
    stopListening();
  }
}