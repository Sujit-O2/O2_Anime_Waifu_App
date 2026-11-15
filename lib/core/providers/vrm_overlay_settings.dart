import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Companion avatar type: 3D VRM (mature Zero Two) vs 2D Live2D (Lisette)
enum CompanionAvatarType { vrm3D, live2D }

/// Settings for the VRM Companion Overlay
class VrmOverlaySettings extends ChangeNotifier {
  static const String _twoDModePreferenceKey = 'vrm_companion_two_d_mode_v1';
  static const String _avatarTypePreferenceKey = 'companion_avatar_type_v1';
  static const String _cuteVoicePreferenceKey = 'companion_cute_voice_v1';
  static const String _live2DModelPreferenceKey = 'companion_live2d_model_v1';
  static final VrmOverlaySettings _instance = VrmOverlaySettings._();
  factory VrmOverlaySettings() => _instance;
  VrmOverlaySettings._();

  // Singhleton access
  static VrmOverlaySettings get instance => _instance;

  // ── Settings ──
  bool _enabled = true;
  bool _showOnLauncher = true;
  bool _autoExpand = false;
  double _opacity = 1.0;
  bool _useLowPerformanceMode = false;
  bool _fullScreenMode = false;
  String? _customModelPath;
  bool _animationsEnabled = true;
  bool _soundsEnabled = true;
  bool _autoLoadDefaultModel = true;
  // FEAT-3D-007 / 010: toon shading + 2D fallback preferences.
  bool _toonMode = false;
  bool _twoDMode = true;
  bool _twoDModeChangedBeforeLoad = false;
  Future<void>? _twoDModeLoadFuture;
  CompanionAvatarType _avatarType = CompanionAvatarType.live2D;
  String _live2DModelName = 'hot_nun';
  bool _cuteVoice = true;
  // FEAT-3D-005: last equipped accessory + outfit tint.
  String _accessory = 'none';
  String _outfitColor = '';

  // ── Analytics ──
  int _expandCount = 0;
  int _collapseCount = 0;
  int _errorCount = 0;
  int _loadSuccessCount = 0;
  DateTime? _lastUsed;

  // Getters
  bool get enabled => _enabled;
  bool get showOnLauncher => _showOnLauncher;
  bool get autoExpand => _autoExpand;
  double get opacity => _opacity;
  bool get useLowPerformanceMode =>
      _useLowPerformanceMode || _forceLowPerformance;
  bool get fullScreenMode => _fullScreenMode;
  String? get customModelPath => _customModelPath;
  bool get animationsEnabled => _animationsEnabled;
  bool get soundsEnabled => _soundsEnabled;
  bool get autoLoadDefaultModel => _autoLoadDefaultModel;
  bool get lowPerformanceMode => _useLowPerformanceMode || _forceLowPerformance;
  bool get enableAnimations => _animationsEnabled;
  bool get toonMode => _toonMode;
  bool get twoDMode => _twoDMode;
  CompanionAvatarType get avatarType => _avatarType;
  bool get is3DCompanion => _avatarType == CompanionAvatarType.vrm3D;
  String get live2DModelName => _live2DModelName;
  bool get cuteVoice => _cuteVoice;
  String get accessory => _accessory;
  String get outfitColor => _outfitColor;

  // Force low performance on low-end devices
  bool _forceLowPerformance = false;
  bool get forceLowPerformance => _forceLowPerformance;
  set forceLowPerformance(bool value) {
    if (_forceLowPerformance != value) {
      _forceLowPerformance = value;
      notifyListeners();
    }
  }

  // Analytics getters
  int get expandCount => _expandCount;
  int get collapseCount => _collapseCount;
  int get errorCount => _errorCount;
  int get loadSuccessCount => _loadSuccessCount;
  DateTime? get lastUsed => _lastUsed;

  // Setters
  set enabled(bool value) {
    if (_enabled != value) {
      _enabled = value;
      notifyListeners();
    }
  }

  set showOnLauncher(bool value) {
    if (_showOnLauncher != value) {
      _showOnLauncher = value;
      notifyListeners();
    }
  }

  set autoExpand(bool value) {
    if (_autoExpand != value) {
      _autoExpand = value;
      notifyListeners();
    }
  }

  set opacity(double value) {
    if (_opacity != value) {
      _opacity = value.clamp(0.1, 1.0);
      notifyListeners();
    }
  }

  set useLowPerformanceMode(bool value) {
    if (_useLowPerformanceMode != value) {
      _useLowPerformanceMode = value;
      notifyListeners();
    }
  }

  set fullScreenMode(bool value) {
    if (_fullScreenMode != value) {
      _fullScreenMode = value;
      notifyListeners();
    }
  }

  set customModelPath(String? value) {
    if (_customModelPath != value) {
      _customModelPath = value;
      notifyListeners();
    }
  }

  set animationsEnabled(bool value) {
    if (_animationsEnabled != value) {
      _animationsEnabled = value;
      notifyListeners();
    }
  }

  set soundsEnabled(bool value) {
    if (_soundsEnabled != value) {
      _soundsEnabled = value;
      notifyListeners();
    }
  }

  set autoLoadDefaultModel(bool value) {
    if (_autoLoadDefaultModel != value) {
      _autoLoadDefaultModel = value;
      notifyListeners();
    }
  }

  set enableAnimations(bool value) {
    if (_animationsEnabled != value) {
      _animationsEnabled = value;
      notifyListeners();
    }
  }

  set toonMode(bool value) {
    if (_toonMode != value) {
      _toonMode = value;
      notifyListeners();
    }
  }

  set twoDMode(bool value) {
    final newType = value
        ? CompanionAvatarType.live2D
        : CompanionAvatarType.vrm3D;
    if (_twoDMode == value && _avatarType == newType) return;
    _twoDMode = value;
    _avatarType = newType;
    _twoDModeChangedBeforeLoad = true;
    notifyListeners();
    unawaited(_persistTwoDMode(value));
    unawaited(_persistAvatarType(newType));
  }

  Future<void> loadTwoDMode() =>
      _twoDModeLoadFuture ??= _readPersistedTwoDMode();

  Future<void> _readPersistedTwoDMode() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedMode = preferences.getBool(_twoDModePreferenceKey);
      if (!_twoDModeChangedBeforeLoad &&
          savedMode != null &&
          savedMode != _twoDMode) {
        _twoDMode = savedMode;
        _avatarType = savedMode
            ? CompanionAvatarType.live2D
            : CompanionAvatarType.vrm3D;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('Unable to load 2D companion mode: $error');
    }
  }

  Future<void> _persistTwoDMode(bool value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_twoDModePreferenceKey, value);
    } catch (error) {
      debugPrint('Unable to save 2D companion mode: $error');
    }
  }

  set avatarType(CompanionAvatarType value) {
    final twoD = value == CompanionAvatarType.live2D;
    if (_avatarType == value && _twoDMode == twoD) return;
    _avatarType = value;
    _twoDMode = twoD;
    _twoDModeChangedBeforeLoad = true;
    notifyListeners();
    unawaited(_persistAvatarType(value));
    unawaited(_persistTwoDMode(twoD));
  }

  Future<void> _persistAvatarType(CompanionAvatarType value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_avatarTypePreferenceKey, value.name);
    } catch (error) {
      debugPrint('Unable to save avatar type: $error');
    }
  }

  set cuteVoice(bool value) {
    if (_cuteVoice != value) {
      _cuteVoice = value;
      notifyListeners();
      unawaited(_persistCuteVoice(value));
    }
  }

  Future<void> _persistCuteVoice(bool value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_cuteVoicePreferenceKey, value);
    } catch (error) {
      debugPrint('Unable to save cute voice: $error');
    }
  }

  set live2DModelName(String value) {
    if (_live2DModelName != value) {
      _live2DModelName = value;
      notifyListeners();
      unawaited(_persistLive2DModel(value));
    }
  }

  Future<void> _persistLive2DModel(String value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_live2DModelPreferenceKey, value);
    } catch (error) {
      debugPrint('Unable to save live2d model: $error');
    }
  }

  Future<void> loadPersistedSettings() async {
    await loadTwoDMode();
    try {
      final preferences = await SharedPreferences.getInstance();
      final typeStr = preferences.getString(_avatarTypePreferenceKey);
      if (typeStr != null) {
        _avatarType = CompanionAvatarType.values.firstWhere(
          (e) => e.name == typeStr,
          orElse: () => CompanionAvatarType.live2D,
        );
        // Keep the legacy twoDMode flag in lockstep with the avatar type.
        _twoDMode = _avatarType == CompanionAvatarType.live2D;
      }
      final cuteVal = preferences.getBool(_cuteVoicePreferenceKey);
      if (cuteVal != null) {
        _cuteVoice = cuteVal;
      }
      final modelStr = preferences.getString(_live2DModelPreferenceKey);
      if (modelStr != null && modelStr.isNotEmpty) {
        _live2DModelName = modelStr;
      }
      notifyListeners();
    } catch (error) {
      debugPrint('Unable to load companion settings: $error');
    }
  }

  set accessory(String value) {
    if (_accessory != value) {
      _accessory = value;
      notifyListeners();
    }
  }

  set outfitColor(String value) {
    if (_outfitColor != value) {
      _outfitColor = value;
      notifyListeners();
    }
  }

  set lowPerformanceMode(bool value) {
    if (_useLowPerformanceMode != value) {
      _useLowPerformanceMode = value;
      notifyListeners();
    }
  }

  // Analytics trackers
  void trackExpand() {
    _expandCount++;
    _lastUsed = DateTime.now();
    notifyListeners();
  }

  void trackCollapse() {
    _collapseCount++;
    _lastUsed = DateTime.now();
    notifyListeners();
  }

  void trackError() {
    _errorCount++;
    _lastUsed = DateTime.now();
    notifyListeners();
  }

  void trackLoadSuccess() {
    _loadSuccessCount++;
    _lastUsed = DateTime.now();
    notifyListeners();
  }

  // Reset analytics
  void resetAnalytics() {
    _expandCount = 0;
    _collapseCount = 0;
    _errorCount = 0;
    _loadSuccessCount = 0;
    notifyListeners();
  }

  // To JSON for persistence
  Map<String, dynamic> toJson() => {
    'enabled': _enabled,
    'showOnLauncher': _showOnLauncher,
    'autoExpand': _autoExpand,
    'opacity': _opacity,
    'useLowPerformanceMode': _useLowPerformanceMode,
    'fullScreenMode': _fullScreenMode,
    'customModelPath': _customModelPath,
    'animationsEnabled': _animationsEnabled,
    'soundsEnabled': _soundsEnabled,
    'autoLoadDefaultModel': _autoLoadDefaultModel,
    'toonMode': _toonMode,
    'twoDMode': _twoDMode,
    'avatarType': _avatarType.name,
    'live2DModelName': _live2DModelName,
    'cuteVoice': _cuteVoice,
    'accessory': _accessory,
    'outfitColor': _outfitColor,
    'expandCount': _expandCount,
    'collapseCount': _collapseCount,
    'errorCount': _errorCount,
    'loadSuccessCount': _loadSuccessCount,
    'lastUsed': _lastUsed?.toIso8601String(),
  };

  // From JSON
  factory VrmOverlaySettings.fromJson(Map<String, dynamic> json) {
    final settings = VrmOverlaySettings._();
    settings._enabled = json['enabled'] as bool? ?? true;
    settings._showOnLauncher = json['showOnLauncher'] as bool? ?? true;
    settings._autoExpand = json['autoExpand'] as bool? ?? false;
    settings._opacity = (json['opacity'] as num?)?.toDouble() ?? 1.0;
    settings._useLowPerformanceMode =
        json['useLowPerformanceMode'] as bool? ?? false;
    settings._fullScreenMode = json['fullScreenMode'] as bool? ?? false;
    settings._customModelPath = json['customModelPath'] as String?;
    settings._animationsEnabled = json['animationsEnabled'] as bool? ?? true;
    settings._soundsEnabled = json['soundsEnabled'] as bool? ?? true;
    settings._autoLoadDefaultModel =
        json['autoLoadDefaultModel'] as bool? ?? true;
    settings._toonMode = json['toonMode'] as bool? ?? false;
    settings._twoDMode = json['twoDMode'] as bool? ?? false;
    final avatarStr = json['avatarType'] as String?;
    if (avatarStr != null) {
      settings._avatarType = CompanionAvatarType.values.firstWhere(
        (e) => e.name == avatarStr,
        orElse: () => CompanionAvatarType.live2D,
      );
    } else {
      settings._avatarType = CompanionAvatarType.live2D;
    }
    settings._live2DModelName =
        json['live2DModelName'] as String? ?? 'hot_nun';
    settings._cuteVoice = json['cuteVoice'] as bool? ?? true;
    settings._accessory = json['accessory'] as String? ?? 'none';
    settings._outfitColor = json['outfitColor'] as String? ?? '';
    settings._expandCount = json['expandCount'] as int? ?? 0;
    settings._collapseCount = json['collapseCount'] as int? ?? 0;
    settings._errorCount = json['errorCount'] as int? ?? 0;
    settings._loadSuccessCount = json['loadSuccessCount'] as int? ?? 0;
    settings._lastUsed = json['lastUsed'] != null
        ? DateTime.parse(json['lastUsed'] as String)
        : null;
    return settings;
  }
}
