import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

class AvatarLipSyncService extends ChangeNotifier {
  AvatarLipSyncService._();
  static final AvatarLipSyncService instance = AvatarLipSyncService._();

  bool _speaking = false;
  double _open = 0.0;
  Timer? _timer;
  final _rnd = Random();

  bool get isSpeaking => _speaking;
  double get mouthOpen => _open;

  void start() {
    if (_speaking) return;
    _speaking = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (!_speaking) {
        _open = 0.0;
        notifyListeners();
        _timer?.cancel();
        _timer = null;
        return;
      }
      // Natural-ish flap
      _open = 0.25 + _rnd.nextDouble() * 0.6;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _speaking = false;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void stop() {
    if (!_speaking) return;
    _speaking = false;
    _open = 0.0;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }
}
