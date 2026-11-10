import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

class AvatarLipSyncService extends ChangeNotifier {
  AvatarLipSyncService._();
  static final AvatarLipSyncService instance = AvatarLipSyncService._();

  bool _speaking = false;
  double _open = 0.0;
  String _speechText = '';
  String? _lastViseme;
  bool _progressDriven = false;
  Timer? _timer;
  List<double> _audioAmplitudeEnvelope = const [];
  final _rnd = Random();
  final Map<String, double> _visemes = <String, double>{
    'aa': 0,
    'ih': 0,
    'ou': 0,
    'ee': 0,
    'oh': 0,
  };

  static const Map<String, String> _kanaVisemes = <String, String>{
    'あ': 'aa',
    'か': 'aa',
    'が': 'aa',
    'さ': 'aa',
    'ざ': 'aa',
    'た': 'aa',
    'だ': 'aa',
    'な': 'aa',
    'は': 'aa',
    'ば': 'aa',
    'ぱ': 'aa',
    'ま': 'aa',
    'や': 'aa',
    'ら': 'aa',
    'わ': 'aa',
    'ぁ': 'aa',
    'ゃ': 'aa',
    'ア': 'aa',
    'カ': 'aa',
    'ガ': 'aa',
    'サ': 'aa',
    'ザ': 'aa',
    'タ': 'aa',
    'ダ': 'aa',
    'ナ': 'aa',
    'ハ': 'aa',
    'バ': 'aa',
    'パ': 'aa',
    'マ': 'aa',
    'ヤ': 'aa',
    'ラ': 'aa',
    'ワ': 'aa',
    'ァ': 'aa',
    'ャ': 'aa',
    'い': 'ih',
    'き': 'ih',
    'ぎ': 'ih',
    'し': 'ih',
    'じ': 'ih',
    'ち': 'ih',
    'ぢ': 'ih',
    'に': 'ih',
    'ひ': 'ih',
    'び': 'ih',
    'ぴ': 'ih',
    'み': 'ih',
    'り': 'ih',
    'ぃ': 'ih',
    'イ': 'ih',
    'キ': 'ih',
    'ギ': 'ih',
    'シ': 'ih',
    'ジ': 'ih',
    'チ': 'ih',
    'ヂ': 'ih',
    'ニ': 'ih',
    'ヒ': 'ih',
    'ビ': 'ih',
    'ピ': 'ih',
    'ミ': 'ih',
    'リ': 'ih',
    'ィ': 'ih',
    'う': 'ou',
    'く': 'ou',
    'ぐ': 'ou',
    'す': 'ou',
    'ず': 'ou',
    'つ': 'ou',
    'づ': 'ou',
    'ぬ': 'ou',
    'ふ': 'ou',
    'ぶ': 'ou',
    'ぷ': 'ou',
    'む': 'ou',
    'ゆ': 'ou',
    'る': 'ou',
    'ぅ': 'ou',
    'ゅ': 'ou',
    'ウ': 'ou',
    'ク': 'ou',
    'グ': 'ou',
    'ス': 'ou',
    'ズ': 'ou',
    'ツ': 'ou',
    'ヅ': 'ou',
    'ヌ': 'ou',
    'フ': 'ou',
    'ブ': 'ou',
    'プ': 'ou',
    'ム': 'ou',
    'ユ': 'ou',
    'ル': 'ou',
    'ゥ': 'ou',
    'ュ': 'ou',
    'え': 'ee',
    'け': 'ee',
    'げ': 'ee',
    'せ': 'ee',
    'ぜ': 'ee',
    'て': 'ee',
    'で': 'ee',
    'ね': 'ee',
    'へ': 'ee',
    'べ': 'ee',
    'ぺ': 'ee',
    'め': 'ee',
    'れ': 'ee',
    'ぇ': 'ee',
    'エ': 'ee',
    'ケ': 'ee',
    'ゲ': 'ee',
    'セ': 'ee',
    'ゼ': 'ee',
    'テ': 'ee',
    'デ': 'ee',
    'ネ': 'ee',
    'ヘ': 'ee',
    'ベ': 'ee',
    'ペ': 'ee',
    'メ': 'ee',
    'レ': 'ee',
    'ェ': 'ee',
    'お': 'oh',
    'こ': 'oh',
    'ご': 'oh',
    'そ': 'oh',
    'ぞ': 'oh',
    'と': 'oh',
    'ど': 'oh',
    'の': 'oh',
    'ほ': 'oh',
    'ぼ': 'oh',
    'ぽ': 'oh',
    'も': 'oh',
    'よ': 'oh',
    'ろ': 'oh',
    'を': 'oh',
    'ぉ': 'oh',
    'ょ': 'oh',
    'オ': 'oh',
    'コ': 'oh',
    'ゴ': 'oh',
    'ソ': 'oh',
    'ゾ': 'oh',
    'ト': 'oh',
    'ド': 'oh',
    'ノ': 'oh',
    'ホ': 'oh',
    'ボ': 'oh',
    'ポ': 'oh',
    'モ': 'oh',
    'ヨ': 'oh',
    'ロ': 'oh',
    'ヲ': 'oh',
    'ォ': 'oh',
    'ョ': 'oh',
  };

  bool get isSpeaking => _speaking;
  double get mouthOpen => _open;
  Map<String, double> get visemeWeights => Map.unmodifiable(_visemes);

  void setSpeechText(String text) {
    _speechText = text;
    _lastViseme = null;
    _progressDriven = false;
    _audioAmplitudeEnvelope = const [];
  }

  void setAudioAmplitudeEnvelope(List<double> envelope) {
    _audioAmplitudeEnvelope = List<double>.unmodifiable(
      envelope.map((value) => value.clamp(0.0, 1.0).toDouble()),
    );
    notifyListeners();
  }

  void updateSpeechProgress(double progress) {
    if (!_speaking || _speechText.isEmpty) return;
    _progressDriven = true;

    for (final key in _visemes.keys) {
      _visemes[key] = 0;
    }

    if (progress >= 1) {
      _open = 0;
      notifyListeners();
      return;
    }

    final fraction = progress.clamp(0.0, 0.999999).toDouble();
    final audioGain = _audioGainAt(fraction);
    final runes = _speechText.toLowerCase().runes.toList(growable: false);
    final index = (fraction * runes.length).floor();
    final character = String.fromCharCode(runes[index]);
    final viseme = _visemeForCharacter(character);

    if (viseme != null) {
      _lastViseme = viseme;
      _visemes[viseme] = 0.78 * audioGain;
      _open = _visemes[viseme]!;
    } else if (character == 'ー' && _lastViseme != null) {
      _visemes[_lastViseme!] = 0.78 * audioGain;
      _open = _visemes[_lastViseme!]!;
    } else if ('bpmっッ'.contains(character)) {
      _open = 0.04 * audioGain;
    } else {
      _visemes['aa'] = 0.16 * audioGain;
      _open = _visemes['aa']!;
    }
    notifyListeners();
  }

  double _audioGainAt(double progress) {
    if (_audioAmplitudeEnvelope.isEmpty) return 1;
    final index = (progress * (_audioAmplitudeEnvelope.length - 1))
        .round()
        .clamp(0, _audioAmplitudeEnvelope.length - 1);
    return 0.15 + _audioAmplitudeEnvelope[index] * 0.85;
  }

  String? _visemeForCharacter(String character) {
    return switch (character) {
      'a' || 'á' || 'à' || 'â' || 'ä' || 'ã' || 'å' || 'ā' || 'а' || 'я' => 'aa',
      'i' || 'y' || 'í' || 'ì' || 'î' || 'ï' || 'ī' || 'и' || 'ы' => 'ih',
      'u' || 'ú' || 'ù' || 'û' || 'ü' || 'ū' || 'у' || 'ю' => 'ou',
      'e' || 'é' || 'è' || 'ê' || 'ë' || 'ē' || 'е' || 'э' => 'ee',
      'o' || 'ó' || 'ò' || 'ô' || 'ö' || 'õ' || 'ø' || 'ō' || 'о' || 'ё' => 'oh',
      _ => _kanaVisemes[character],
    };
  }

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
      if (_progressDriven) return;
      // Natural-ish flap
      _open = 0.25 + _rnd.nextDouble() * 0.6;
      for (final key in _visemes.keys) {
        _visemes[key] = 0;
      }
      _visemes['aa'] = _open;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _speaking = false;
    _timer?.cancel();
    _timer = null;
    _speechText = '';
    _lastViseme = null;
    _progressDriven = false;
    _audioAmplitudeEnvelope = const [];
    for (final key in _visemes.keys) {
      _visemes[key] = 0;
    }
    super.dispose();
  }

  void stop() {
    if (!_speaking) return;
    _speaking = false;
    _open = 0.0;
    _timer?.cancel();
    _timer = null;
    _speechText = '';
    _lastViseme = null;
    _progressDriven = false;
    _audioAmplitudeEnvelope = const [];
    for (final key in _visemes.keys) {
      _visemes[key] = 0;
    }
    notifyListeners();
  }
}
