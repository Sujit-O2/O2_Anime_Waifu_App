import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/services/vrm/vrm_companion_service.dart';
import 'package:anime_waifu/services/vrm/vrm_model_service.dart';
import 'package:anime_waifu/services/vrm/vrm_animation_service.dart';
import 'package:anime_waifu/core/providers/vrm_overlay_settings.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/vrm/vrm_2d_fallback.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:anime_waifu/utils/tts.dart';

class VrmCompanionOverlay extends StatefulWidget {
  const VrmCompanionOverlay({super.key});

  /// Closes the full-page companion if open. Returns true when consumed.
  static bool handleBack() {
    final state = _activeState;
    if (state == null || !state.mounted) return false;
    return state._handleBack();
  }

  static _VrmCompanionOverlayState? _activeState;

  @override
  State<VrmCompanionOverlay> createState() => _VrmCompanionOverlayState();
}

class _VrmCompanionOverlayState extends State<VrmCompanionOverlay>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  Offset _pos = const Offset(20, 100);
  bool _expanded = false;
  bool _fullScreen = false;
  bool _loading = false;
  String? _uri;
  String? _error;
  bool _initializedPosition = false;
  int _retryCount = 0;
  static const int _maxRetries = 3;
  int _vrmLoadGeneration = 0;
  bool _modelReady = false;

  /// Once the full page has been opened, the WebView stays mounted (Offstage)
  /// so collapse does not tear down three.js + the 8MB model.
  bool _pageMounted = false;
  bool _use2DFallback = false;
  String? _sceneHtmlCache;
  String? _sceneHtmlCacheKey;

  late final AnimationController _pageSlide;
  late final Animation<Offset> _pageOffset;

  InAppWebViewController? _webViewController;
  bool _isLowEndDevice = false;
  VoidCallback? _lipSyncListener;
  VoidCallback? _companionStateListener;
  VoidCallback? _overlaySettingsListener;
  CompanionMode? _lastCompanionMode;
  CompanionAffect? _lastCompanionAffect;
  DateTime? _lastInteractionRewardAt;
  bool _lastLipSyncSpeaking = false;
  bool _wasTwoDMode = false;
  bool _isListening = false;
  bool _isProcessingAi = false;
  String _userSpeech = '';
  String _waifuReply = '';

  @override
  void initState() {
    super.initState();
    VrmCompanionOverlay._activeState = this;
    WidgetsBinding.instance.addObserver(this);
    _pageSlide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _pageOffset = Tween<Offset>(
      begin: const Offset(1.05, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _pageSlide, curve: Curves.easeOutCubic));
    _wasTwoDMode = VrmOverlaySettings.instance.twoDMode;
    _lastLipSyncSpeaking = AvatarLipSyncService.instance.isSpeaking;
    _lipSyncListener = _onLipSyncChanged;
    AvatarLipSyncService.instance.addListener(_lipSyncListener!);
    _companionStateListener = _onCompanionStateChanged;
    AutonomousCompanionEngine.instance.addListener(_companionStateListener!);
    _overlaySettingsListener = _onOverlaySettingsChanged;
    VrmOverlaySettings.instance.addListener(_overlaySettingsListener!);
    unawaited(_initializeServices());
  }

  Future<void> _initializeServices() async {
    try {
      await VrmOverlaySettings.instance.loadTwoDMode();
      if (!mounted || VrmOverlaySettings.instance.twoDMode) return;
      await VrmModelService.instance.initialize();
      if (!mounted || VrmOverlaySettings.instance.twoDMode) return;
      await VrmAnimationService.instance.play(VrmAnimationType.idle);
      if (!mounted || VrmOverlaySettings.instance.twoDMode) return;
      await _ensureLoaded();
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Failed to initialize services', e, st);
    }
  }

  void _onOverlaySettingsChanged() {
    if (!mounted) return;
    final twoDMode = VrmOverlaySettings.instance.twoDMode;
    if (twoDMode != _wasTwoDMode) {
      _wasTwoDMode = twoDMode;
      _webViewController = null;
      if (twoDMode) {
        VrmAnimationService.instance.stop();
      } else {
        unawaited(_initializeServices());
      }
    }
    setState(() {});
  }

  void _onLipSyncChanged() {
    if (VrmOverlaySettings.instance.twoDMode) {
      final speaking = AvatarLipSyncService.instance.isSpeaking;
      if (_lastLipSyncSpeaking != speaking) {
        _lastLipSyncSpeaking = speaking;
        if (mounted) setState(() {});
      }
      return;
    }
    unawaited(_pushLipSyncToWebView());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (VrmCompanionOverlay._activeState == this) {
      VrmCompanionOverlay._activeState = null;
    }
    if (_lipSyncListener != null) {
      AvatarLipSyncService.instance.removeListener(_lipSyncListener!);
    }
    if (_companionStateListener != null) {
      AutonomousCompanionEngine.instance.removeListener(
        _companionStateListener!,
      );
    }
    if (_overlaySettingsListener != null) {
      VrmOverlaySettings.instance.removeListener(_overlaySettingsListener!);
    }
    _webViewController?.dispose();
    _webViewController = null;
    _retryCount = 0;
    _vrmLoadGeneration++;
    _pageSlide.dispose();
    VrmAnimationService.instance.stop();
    super.dispose();
  }

  bool _handleBack() {
    if (_expanded || _fullScreen || _pageSlide.value > 0) {
      _closePage();
      return true;
    }
    return false;
  }

  void _closePage() {
    if (_fullScreen) {
      _toggleFullScreen();
      return;
    }
    if (_expanded) {
      _toggleExpanded();
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (mounted) {
      setState(() {});
    }
  }

  void _detectDevicePerformance() {
    final size = MediaQuery.maybeOf(context)?.size;
    if (size == null) {
      _isLowEndDevice = false;
      return;
    }
    final totalPixels = size.width * size.height;
    final pixelRatio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
    final logicalPixels = totalPixels * pixelRatio;
    _isLowEndDevice = logicalPixels < 2.5e6;
  }

  Future<void> _ensureLoaded() async {
    if (_uri != null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uri = await VrmCompanionService.instance.getVrmFileUri();
      if (!mounted) return;
      if (uri == null) {
        setState(() {
          _loading = false;
          _error =
              'No 3D VRM model installed.\nTap "Import VRM" or switch to 2D companion.';
        });
        return;
      }
      setState(() {
        _uri = uri;
        _loading = false;
        _retryCount = 0;
      });
    } catch (e) {
      if (!mounted) return;
      _retryCount++;
      if (_retryCount >= _maxRetries) {
        setState(() {
          _loading = false;
          _error = 'Failed to load VRM model. Please try again.';
        });
      } else {
        setState(() {
          _loading = true;
          _error = null;
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) unawaited(_ensureLoaded());
      }
    }
  }

  void _retryLoad() {
    setState(() {
      _uri = null;
      _error = null;
      _loading = false;
      _retryCount = 0;
      _modelReady = false;
    });
    if (_expanded) {
      _ensureLoaded();
    }
  }

  /// Polls the WebView until the async VRM load resolves.
  ///
  /// `onLoadStop` only means the HTML shell finished loading — the 8MB `.vrm`
  /// is fetched and parsed afterwards, so a one-shot check at that point always
  /// races the loader and falsely reports failure on slow devices.
  Future<void> _awaitVrmLoadResult(InAppWebViewController controller) async {
    final generation = ++_vrmLoadGeneration;
    _modelReady = false;
    final deadline = DateTime.now().add(const Duration(seconds: 45));

    while (mounted &&
        generation == _vrmLoadGeneration &&
        DateTime.now().isBefore(deadline)) {
      int? code;
      try {
        final result = await controller.evaluateJavascript(
          source: 'window.vrmReady ? 1 : (window.vrmError ? 2 : 0)',
        );
        if (result is num) {
          code = result.toInt();
        } else if (result is String) {
          code = int.tryParse(result);
        }
      } catch (_) {
        // WebView was disposed or navigated away mid-poll.
        return;
      }

      if (code == 1) {
        if (mounted && generation == _vrmLoadGeneration) {
          setState(() {
            _modelReady = true;
            _loading = false;
            _error = null;
          });
          _lastCompanionMode = null;
          _lastCompanionAffect = null;
          _onCompanionStateChanged();
          unawaited(_pushLipSyncToWebView());
        }
        VrmOverlaySettings.instance.trackLoadSuccess();
        return;
      }
      if (code == 2) {
        var message = 'Model failed to load';
        try {
          final err = await controller.evaluateJavascript(
            source: 'String(window.vrmError || "")',
          );
          final text = err is String ? err.trim() : '';
          if (text.isNotEmpty) message = text;
        } catch (_) {
          /* error detail unavailable; keep generic message */
        }
        if (mounted && generation == _vrmLoadGeneration) {
          final lower = message.toLowerCase();
          final isWebGL = lower.contains('webgl');
          setState(() {
            _loading = false;
            _error = message;
            if (isWebGL) _use2DFallback = true;
          });
        }
        VrmOverlaySettings.instance.trackError();
        return;
      }
      await Future.delayed(const Duration(milliseconds: 250));
    }

    if (mounted && generation == _vrmLoadGeneration && !_modelReady) {
      setState(() {
        _loading = false;
        _error = 'Model failed to load';
      });
      VrmOverlaySettings.instance.trackError();
    }
  }

  void _toggleExpanded() {
    VrmOverlaySettings.instance.trackExpand();
    if (!_expanded) {
      setState(() {
        _expanded = true;
        _pageMounted = true;
        _fullScreen = false;
      });
      _pageSlide.forward();
      if (_uri == null && !_loading && _error == null && !_use2DFallback) {
        _ensureLoaded();
      }
    } else {
      _pageSlide.reverse();
      setState(() => _expanded = false);
      VrmOverlaySettings.instance.fullScreenMode = false;
      VrmAnimationService.instance.play(VrmAnimationType.idle);
    }
  }

  void _toggleFullScreen() {
    setState(() {
      _fullScreen = !_fullScreen;
      if (_fullScreen) {
        _expanded = true;
        _pageMounted = true;
        _pageSlide.value = 1;
      }
    });
    VrmOverlaySettings.instance.fullScreenMode = _fullScreen;
    if (!_fullScreen && _expanded) {
      // Stay on the expanded page (not chip) when exiting pure full-screen.
      setState(() {});
    }
  }

  final GlobalKey _twoDViewKey = GlobalKey();

  Future<void> _takeScreenshot() async {
    try {
      final Uint8List bytes;
      if (VrmOverlaySettings.instance.twoDMode) {
        final boundary =
            _twoDViewKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        if (boundary == null) {
          throw StateError('2D companion view not ready for capture');
        }
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) {
          throw StateError('Failed to encode 2D companion to PNG');
        }
        bytes = byteData.buffer.asUint8List();
      } else {
        final controller = _webViewController;
        if (controller == null) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('WebView not ready')));
          }
          return;
        }
        final result = await controller.evaluateJavascript(
          source: 'window.captureVrmFrame ? window.captureVrmFrame() : null',
        );
        if (result is! String || !result.startsWith('data:image/png;base64,')) {
          throw StateError('VRM canvas did not return a PNG image');
        }
        bytes = base64Decode(result.substring(result.indexOf(',') + 1));
      }

      if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
        throw StateError('Companion screenshot is empty or too large');
      }

      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/o2_companion_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);

      // Save to persistent stickers collection in app documents
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final stickersDir = Directory('${docsDir.path}/stickers');
        if (!await stickersDir.exists()) {
          await stickersDir.create(recursive: true);
        }
        final stickerFile = File(
          '${stickersDir.path}/sticker_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await stickerFile.writeAsBytes(bytes, flush: true);
      } catch (_) {
        /* sticker cache write is best-effort */
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          title: 'O2 Companion sticker',
          text: 'O2 Companion snapshot',
        ),
      );
      VrmOverlaySettings.instance.trackLoadSuccess();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Companion sticker ready and saved')),
        );
      }
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Failed to take screenshot', e, st);
      VrmOverlaySettings.instance.trackError();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to export companion sticker')),
        );
      }
    }
  }

  Future<void> _loadCustomModel() async {
    try {
      final models = await VrmModelService.instance.getAvailableModels();
      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        builder: (context) => _ModelSelectionSheet(
          models: models,
          onSelected: (model) => _loadModel(model.path),
          onPickCustom: _pickAndLoadVrmFromStorage,
        ),
      );
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Failed to load custom model', e, st);
    }
  }

  Future<void> _pickAndLoadVrmFromStorage() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['vrm'],
      );
      if (files.isEmpty || files.single.path == null) return;
      final pickedPath = files.single.path!;
      final cachedPath = await VrmModelService.instance.getCustomModelPath(
        pickedPath,
      );
      if (cachedPath != null) {
        await _loadModel(cachedPath);
      }
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Failed to pick custom VRM', e, st);
    }
  }

  Future<void> _loadModel(String modelPath) async {
    setState(() {
      _loading = true;
      _error = null;
      _uri = null;
      _retryCount = 0;
    });

    try {
      final uri = 'file://$modelPath';
      setState(() {
        _uri = uri;
        _loading = false;
      });
      VrmOverlaySettings.instance.trackLoadSuccess();
      await VrmAnimationService.instance.reactToSuccess();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to load model: $e';
      });
      VrmOverlaySettings.instance.trackError();
      await VrmAnimationService.instance.reactToError();
    }
  }

  Future<void> _showSettings() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _VrmSettingsSheet(),
    );
  }

  Future<void> _pushLipSyncToWebView() async {
    final ctrl = _webViewController;
    if (ctrl == null) return;
    final visemes = AvatarLipSyncService.instance.visemeWeights;
    try {
      await ctrl.evaluateJavascript(
        source:
            '''
        if (window.vrmReady && window.currentVrm &&
            window.currentVrm.expressionManager) {
          const em = window.currentVrm.expressionManager;
          em.setValue('aa', ${visemes['aa'] ?? 0});
          em.setValue('ih', ${visemes['ih'] ?? 0});
          em.setValue('ou', ${visemes['ou'] ?? 0});
          em.setValue('ee', ${visemes['ee'] ?? 0});
          em.setValue('oh', ${visemes['oh'] ?? 0});
        }
      ''',
      );
    } catch (_) {
      /* optional morph may not exist */
    }
  }

  Future<void> _pushWeatherLighting(InAppWebViewController controller) async {
    final profile = await WeatherService.getCompanionLightingProfile();
    if (profile == null || !mounted || _webViewController != controller) {
      return;
    }
    try {
      await controller.evaluateJavascript(
        source:
            'if (typeof window.applyWeatherLighting === "function") '
            'window.applyWeatherLighting(${jsonEncode(profile)});',
      );
    } catch (_) {
      /* non-fatal; keep previous state */
    }
  }

  void _onCompanionStateChanged() {
    final state = AutonomousCompanionEngine.instance.state;
    if (_lastCompanionMode == state.mode &&
        _lastCompanionAffect == state.affect) {
      return;
    }
    _lastCompanionMode = state.mode;
    _lastCompanionAffect = state.affect;
    if (VrmOverlaySettings.instance.twoDMode) {
      if (mounted) setState(() {});
      return;
    }
    unawaited(
      _pushCompanionExpression(state.affect, state.mode, state.affectIntensity),
    );
  }

  Future<void> _pushCompanionExpression(
    CompanionAffect affect,
    CompanionMode mode, [
    double intensity = 1.0,
  ]) async {
    final String expression;
    final double baseWeight;

    if (affect != CompanionAffect.neutral) {
      expression = switch (affect) {
        CompanionAffect.happy => 'happy',
        CompanionAffect.excited => 'happy',
        CompanionAffect.sleepy => 'relaxed',
        CompanionAffect.focused => 'relaxed',
        CompanionAffect.surprised => 'surprised',
        CompanionAffect.relaxed => 'relaxed',
        CompanionAffect.sad => 'sad',
        CompanionAffect.neutral => 'neutral',
      };
      baseWeight = switch (affect) {
        CompanionAffect.happy => 0.7,
        CompanionAffect.excited => 1.0,
        CompanionAffect.sleepy => 0.8,
        CompanionAffect.focused => 0.35,
        CompanionAffect.surprised => 0.85,
        CompanionAffect.relaxed => 0.6,
        CompanionAffect.sad => 0.75,
        CompanionAffect.neutral => 0.0,
      };
    } else {
      expression = switch (mode) {
        CompanionMode.idle => 'neutral',
        CompanionMode.planning => 'relaxed',
        CompanionMode.executing => 'happy',
        CompanionMode.awaitingApproval => 'surprised',
        CompanionMode.paused => 'relaxed',
        CompanionMode.error => 'sad',
      };
      baseWeight = switch (mode) {
        CompanionMode.idle => 0.0,
        CompanionMode.planning => 0.35,
        CompanionMode.executing => 0.5,
        CompanionMode.awaitingApproval => 0.65,
        CompanionMode.paused => 0.4,
        CompanionMode.error => 0.7,
      };
    }
    final weight = (baseWeight * intensity).clamp(0.0, 1.0);
    try {
      await _webViewController?.evaluateJavascript(
        source:
            '''
        if (window.vrmReady && window.currentVrm &&
            window.currentVrm.expressionManager) {
          const em = window.currentVrm.expressionManager;
          for (const name of ['happy', 'sad', 'angry', 'relaxed', 'surprised']) {
            em.setValue(name, name === ${_jsString(expression)} ? $weight : 0);
          }
        }
      ''',
      );
    } catch (_) {
      /* optional morph may not exist */
    }
  }

  Future<void> _onCompanionSingleTap() async {
    await HapticFeedback.lightImpact();
    try {
      await _webViewController?.evaluateJavascript(
        source: '''
        if (window.vrmReady && window.currentVrm) {
          const em = window.currentVrm.expressionManager;
          if (em) {
            em.setValue('happy', 0.5);
            try { em.setValue('blush', 0.45); } catch (_) { /* optional morph may not exist */ }
            setTimeout(() => {
              em.setValue('happy', 0.0);
              try { em.setValue('blush', 0.0); } catch (_) { /* optional morph may not exist */ }
            }, 1200);
          }
          if (window.triggerSpringBounce) window.triggerSpringBounce(0.04);
        }
      ''',
      );
    } catch (_) {
      /* optional morph may not exist */
    }
    await _awardInteractionPoints(1);
  }

  Future<void> _onCompanionDoubleTap() async {
    await HapticFeedback.mediumImpact();
    try {
      await _webViewController?.evaluateJavascript(
        source: '''
        if (window.vrmReady && window.currentVrm) {
          const em = window.currentVrm.expressionManager;
          if (em) {
            em.setValue('happy', 1.0);
            em.setValue('surprised', 0.4);
            try { em.setValue('blush', 0.65); } catch (_) { /* optional morph may not exist */ }
            setTimeout(() => {
              em.setValue('happy', 0.0);
              em.setValue('surprised', 0.0);
              try { em.setValue('blush', 0.0); } catch (_) { /* optional morph may not exist */ }
            }, 1500);
          }
          if (window.triggerSpringBounce) window.triggerSpringBounce(0.08);
        }
      ''',
      );
    } catch (_) {
      /* optional morph may not exist */
    }
    await _awardInteractionPoints(2);
  }

  Future<void> _onCompanionHeadPat() async {
    await HapticFeedback.heavyImpact();
    try {
      await _webViewController?.evaluateJavascript(
        source: '''
        if (window.vrmReady && window.currentVrm) {
          const em = window.currentVrm.expressionManager;
          if (em) {
            em.setValue('happy', 0.85);
            em.setValue('relaxed', 0.5);
            try { em.setValue('blush', 0.85); } catch (_) { /* optional morph may not exist */ }
            setTimeout(() => {
              em.setValue('happy', 0.0);
              em.setValue('relaxed', 0.0);
              try { em.setValue('blush', 0.0); } catch (_) { /* optional morph may not exist */ }
            }, 2000);
          }
          if (window.triggerSpringBounce) window.triggerSpringBounce(0.12);
        }
      ''',
      );
    } catch (_) {
      /* optional morph may not exist */
    }
    await _awardInteractionPoints(5);
  }

  Future<void> _awardInteractionPoints(int amount) async {
    final now = DateTime.now();
    final lastReward = _lastInteractionRewardAt;
    if (lastReward != null &&
        now.difference(lastReward) < const Duration(seconds: 30)) {
      return;
    }
    _lastInteractionRewardAt = now;
    await AffectionService.instance.addPoints(amount);
  }

  Future<void> _toggleVoiceInteraction() async {
    if (_isListening) {
      await _stopVoiceInteraction();
    } else {
      await _startVoiceInteraction();
    }
  }

  Future<void> _startVoiceInteraction() async {
    try {
      final stt = di.sl<SpeechService>();
      setState(() {
        _isListening = true;
        _userSpeech = '';
        _waifuReply = '';
      });

      stt.onError = (err) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _isProcessingAi = false;
          });
        }
      };

      stt.onResult = (transcript, isFinal) {
        if (!mounted) return;
        setState(() => _userSpeech = transcript);
        if (isFinal && transcript.trim().isNotEmpty) {
          unawaited(_processUserVoiceMessage(transcript.trim()));
        }
      };

      final started = await stt.startListening();
      if (!started && mounted) {
        setState(() => _isListening = false);
      }
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Failed to start voice', e, st);
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<void> _stopVoiceInteraction() async {
    try {
      final stt = di.sl<SpeechService>();
      await stt.stopListening();
    } catch (_) {
      /* STT may already be stopped or unavailable */
    }
    if (mounted) setState(() => _isListening = false);
  }

  Future<void> _processUserVoiceMessage(String text) async {
    setState(() {
      _isListening = false;
      _isProcessingAi = true;
      _userSpeech = text;
    });

    try {
      final reply = await ApiService().sendConversation([
        {'role': 'user', 'content': text},
      ], includeCompanionContext: true);

      if (!mounted) return;
      setState(() {
        _isProcessingAi = false;
        _waifuReply = reply;
      });

      final tts = di.sl<TtsService>();
      tts.cuteVoiceMode = VrmOverlaySettings.instance.cuteVoice;
      await tts.speak(reply);
      await _awardInteractionPoints(3);
    } catch (e, st) {
      AppLogger.error('VrmOverlay', 'Voice interaction AI error', e, st);
      if (mounted) {
        setState(() {
          _isProcessingAi = false;
          _waifuReply = "I heard you, darling! Let's talk more.";
        });
      }
    }
  }

  /// Builds (and caches) the three.js HTML shell. Scripts are loaded from the
  /// local asset server so `file:///android_asset` is not required.
  String _sceneHtml(String modelUri, {bool lowPerformance = false}) {
    final toon = VrmOverlaySettings.instance.toonMode;
    final key = '$modelUri|$lowPerformance|$toon';
    if (key == _sceneHtmlCacheKey && _sceneHtmlCache != null) {
      return _sceneHtmlCache!;
    }
    final assetBase = VrmCompanionService.instance.baseUrl;
    final html = _sceneHtmlImpl(
      modelUri,
      lowPerformance: lowPerformance,
      toonMode: toon,
      assetBase: assetBase,
    );
    _sceneHtmlCache = html;
    _sceneHtmlCacheKey = key;
    return html;
  }

  String _sceneHtmlImpl(
    String modelUri, {
    bool lowPerformance = false,
    required bool toonMode,
    required String assetBase,
  }) =>
      '''
<!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>
html,body,#scene{
  width:100%;height:100%;margin:0;overflow:hidden;
  /* Soft anime backdrop — never pure black if the model is late. */
  background:radial-gradient(ellipse at 50% 35%, #3d2a55 0%, #1f1530 55%, #141022 100%);
}
canvas{display:block}
</style>
</head><body><div id="scene"></div>
<div id="error" style="display:none;position:absolute;top:0;left:0;right:0;bottom:0;background:rgba(20,12,32,0.88);color:white;align-items:center;justify-content:center;font-family:Arial,sans-serif;">
  <div style="text-align:center;padding:20px;">
    <h3 id="error-title" style="margin:0 0 10px 0;color:#ff6b9d;">Error</h3>
    <p id="error-msg" style="margin:0;color:#ccc;"></p>
    <button id="retry-btn" onclick="window.location.reload()" style="margin-top:15px;padding:10px 20px;background:#ff2d6f;border:none;border-radius:20px;color:white;cursor:pointer;font-size:14px;">Retry</button>
  </div>
</div>
<script src="$assetBase/web/three/three.min.js"></script>
<script src="$assetBase/web/three/GLTFLoader.js"></script>
<script src="$assetBase/web/vrm/three-vrm.js"></script>
<script>
function checkWebGL() {
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
    return !!gl;
  } catch (e) {
    return false;
  }
}

function showError(title, message) {
  const errorDiv = document.getElementById('error');
  const titleEl = document.getElementById('error-title');
  const msgEl = document.getElementById('error-msg');
  titleEl.textContent = title;
  msgEl.textContent = message;
  errorDiv.style.display = 'flex';
  window.vrmError = title + ': ' + message;
}

if (!checkWebGL()) {
  showError('Not Supported', 'WebGL is not available on this device');
} else {
  document.getElementById('error').style.display = 'none';
  if (typeof THREE === 'undefined' || typeof THREE.GLTFLoader === 'undefined' || typeof THREE.VRMLoaderPlugin === 'undefined') {
    showError('Loading Error', 'Required libraries not loaded.');
  } else {
    main();
  }

  function main() {
    const scene = new THREE.Scene();
    const camera = new THREE.PerspectiveCamera(45, innerWidth/innerHeight, 0.1, 100);
    camera.position.set(0, 1.35, 2.4);
    const renderer = new THREE.WebGLRenderer({
      alpha: true,
      antialias: ${lowPerformance ? 'false' : 'true'},
      powerPreference: "${lowPerformance ? 'low-power' : 'high-performance'}"
    });
    renderer.setPixelRatio(${lowPerformance ? '1' : 'Math.min(devicePixelRatio, 1.75)'});
    renderer.setSize(innerWidth, innerHeight);
    if ('outputColorSpace' in renderer && THREE.SRGBColorSpace) {
      renderer.outputColorSpace = THREE.SRGBColorSpace;
    } else if ('outputEncoding' in renderer && THREE.sRGBEncoding) {
      renderer.outputEncoding = THREE.sRGBEncoding;
    }
    // Match CSS backdrop so a delayed model never looks like a black hole.
    renderer.setClearColor(0x1f1530, 1);
    document.querySelector('#scene').appendChild(renderer.domElement);

    // Flat anime lighting: high ambient, soft key — cel look, no harsh PBR.
    const ambient = new THREE.AmbientLight(0xfff2f6, ${toonMode ? '1.15' : '0.95'});
    scene.add(ambient);
    const key = new THREE.DirectionalLight(0xffffff, ${toonMode ? '0.75' : (lowPerformance ? '1.0' : '1.15')});
    key.position.set(1.2, 2.2, 2.5);
    key.castShadow = ${lowPerformance ? 'false' : 'true'};
    if (key.castShadow) {
      key.shadow.mapSize.width = ${lowPerformance ? '512' : '1024'};
      key.shadow.mapSize.height = ${lowPerformance ? '512' : '1024'};
    }
    scene.add(key);
    const back = new THREE.DirectionalLight(0xc8b6ff, ${toonMode ? '0.35' : '0.4'});
    back.position.set(-1, -0.5, -1);
    scene.add(back);
    const hemi = new THREE.HemisphereLight(0xffe8f0, 0x3a2a50, ${toonMode ? '0.55' : '0.35'});
    scene.add(hemi);

    function getLightingHour() {
      const deviceHour = new Date().getHours() + new Date().getMinutes() / 60;
      const elapsedHours = weatherProfileAt > 0
        ? (Date.now() - weatherProfileAt) / 3600000
        : 0;
      return weatherLocalHour === null
        ? deviceHour
        : (weatherLocalHour + elapsedHours + 24) % 24;
    }

    function updateTimeLighting() {
      const hour = getLightingHour();
      const night = hour < sunriseHour || hour >= sunsetHour;
      const dawn = hour >= sunriseHour && hour < sunriseHour + 2;
      const dusk = hour >= sunsetHour - 2 && hour < sunsetHour;
      const cloudScale = Math.max(0.58, 1 - weatherCloudCover * 0.3);
      const rainScale = weatherPrecipitationMm > 0.2 ? 0.82 : 1;
      const animeFlat = ${toonMode ? 'true' : 'false'};
      // Keep ambient high for 2D-anime skin (avoid dark PBR shadows).
      ambient.intensity = (night ? 0.7 : dawn || dusk ? 0.95 : 1.1) * cloudScale;
      key.intensity = (night ? 0.5 : dawn || dusk ? 0.7 : 0.75) * cloudScale * rainScale;
      key.color.set(weatherPrecipitationMm > 0.2 ? 0xd0dbe8 : night || dawn || dusk ? 0xffd4c2 : 0xffffff);
      back.intensity = night ? 0.45 : 0.35;
      hemi.intensity = animeFlat ? 0.55 : 0.35;
      if (animeFlat) {
        renderer.setClearColor(0x1f1530, 1);
      }
    }

    let sunriseHour = 6;
    let sunsetHour = 18;
    let weatherCloudCover = 0;
    let weatherPrecipitationMm = 0;
    let weatherLocalHour = null;
    let weatherProfileAt = 0;
    let lastLightingHour = -1;

    function parseWeatherClock(value, fallback) {
      const parts = String(value || '')
        .trim()
        .toUpperCase()
        .split(' ')
        .filter(Boolean);
      const suffix = parts.pop();
      const time = parts.pop();
      if (!time || !suffix) return fallback;
      const colon = time.indexOf(':');
      if (colon < 1) return fallback;
      const hourValue = Number(time.slice(0, colon));
      const minuteValue = Number(time.slice(colon + 1));
      if (!Number.isFinite(hourValue) || hourValue < 1 || hourValue > 12 ||
          !Number.isFinite(minuteValue) || minuteValue < 0 || minuteValue > 59 ||
          (suffix !== 'AM' && suffix !== 'PM')) return fallback;
      let hour = hourValue % 12;
      if (suffix === 'PM') hour += 12;
      return hour + minuteValue / 60;
    }

    window.applyWeatherLighting = (profile) => {
      if (!profile || typeof profile !== 'object') return;
      weatherCloudCover = Math.max(0, Math.min(1, Number(profile.cloudCover) || 0));
      weatherPrecipitationMm = Math.max(0, Number(profile.precipitationMm) || 0);
      const localHour = parseWeatherClock(profile.localTime, NaN);
      weatherLocalHour = Number.isFinite(localHour) ? localHour : null;
      const fetchedAt = Number(profile.fetchedAtEpochMs);
      weatherProfileAt = Number.isFinite(fetchedAt) && fetchedAt > 0
        ? fetchedAt
        : Date.now();
      sunriseHour = parseWeatherClock(profile.sunrise, sunriseHour);
      sunsetHour = parseWeatherClock(profile.sunset, sunsetHour);
      updateTimeLighting();
    };
    updateTimeLighting();

    /** Force anime/cel materials on the VRM (flat skin, hard shade steps). */
    function applyAnimeToonShading(root) {
      const forceToon = ${toonMode ? 'true' : 'false'};
      root.traverse(function (obj) {
        if (!obj.isMesh) return;
        const convert = (m) => {
          if (!m) return m;
          // MToon already cel-shaded — tighten for a 2D anime terminator.
          if (m.isMToonMaterial || (m.type && m.type.indexOf('MToon') >= 0)) {
            if ('shadingToony' in m) m.shadingToony = 0.92;
            if ('shadingShift' in m) m.shadingShift = -0.08;
            m.needsUpdate = true;
            return m;
          }
          if (!forceToon) return m;
          // Convert PBR/Phong/Lambert → MeshToonMaterial for flat anime look.
          if (m.isMeshStandardMaterial || m.isMeshPhysicalMaterial ||
              m.isMeshPhongMaterial || m.isMeshLambertMaterial) {
            const params = {
              color: m.color ? m.color.clone() : new THREE.Color(0xffffff),
              map: m.map || null,
              normalMap: m.normalMap || null,
              transparent: m.transparent,
              opacity: m.opacity,
              side: m.side,
              alphaTest: m.alphaTest || 0,
              vertexColors: !!m.vertexColors,
            };
            if (obj.isSkinnedMesh) {
              // Older three.js uses material.skinning; newer derives from mesh.
              params.skinning = true;
            }
            try {
              const toon = new THREE.MeshToonMaterial(params);
              toon.name = (m.name || '') + '_toon';
              return toon;
            } catch (e) {
              return m;
            }
          }
          // Unlit/basic — already flat (common for VRM0 KHR_materials_unlit).
          return m;
        };
        if (Array.isArray(obj.material)) {
          obj.material = obj.material.map(convert);
        } else {
          obj.material = convert(obj.material);
        }
      });
    }

    let vrm = null;
    const loader = new THREE.GLTFLoader();
    loader.register((parser) => new THREE.VRMLoaderPlugin(parser));

    loader.load(${_jsString(modelUri)}, (gltf) => {
      vrm = gltf.userData.vrm;
      if (vrm) {
        if (vrm.lookAt) vrm.lookAt.autoUpdate = false;
        try {
          if (THREE.VRMUtils && THREE.VRMUtils.removeUnnecessaryVertices) {
            THREE.VRMUtils.removeUnnecessaryVertices(gltf.scene);
          }
          if (THREE.VRMUtils && THREE.VRMUtils.removeUnnecessaryJoints) {
            THREE.VRMUtils.removeUnnecessaryJoints(gltf.scene);
          }
        } catch (_) { /* model optimizer may be absent */ }
        scene.add(vrm.scene);
        vrm.scene.rotation.y = Math.PI;
        applyAnimeToonShading(vrm.scene);
        vrm.scene.traverse(function(node) {
          if (node.isMesh) {
            node.frustumCulled = false;
          }
        });
        window.vrmReady = true;
        window.currentVrm = vrm;
        window.applyAnimeToonShading = applyAnimeToonShading;

        const canvas = renderer.domElement;
        const headWorldPosition = new THREE.Vector3();
        const headScreenPosition = new THREE.Vector3();
        const pointerNdc = new THREE.Vector2();
        const headRaycaster = new THREE.Raycaster();
        let headPressTimer = null;
        let headPressTriggered = false;
        let lastHeadTapAt = 0;
        function isHeadHit(event) {
          const head = vrm.humanoid &&
            vrm.humanoid.getNormalizedBoneNode('head');
          if (!head) return false;
          vrm.scene.updateMatrixWorld(true);
          camera.updateMatrixWorld(true);
          head.getWorldPosition(headWorldPosition);
          headScreenPosition.copy(headWorldPosition).project(camera);
          const rect = canvas.getBoundingClientRect();
          const centerX = (headScreenPosition.x + 1) * 0.5 * rect.width;
          const centerY = (1 - headScreenPosition.y) * 0.5 * rect.height;
          const x = event.clientX - rect.left;
          const y = event.clientY - rect.top;
          const projectedHeadHit =
            Math.abs(x - centerX) <= Math.max(28, rect.width * 0.13) &&
            Math.abs(y - centerY) <= Math.max(32, rect.height * 0.10);
          if (!projectedHeadHit || rect.width <= 0 || rect.height <= 0) {
            return false;
          }
          pointerNdc.set(
            (x / rect.width) * 2 - 1,
            1 - (y / rect.height) * 2,
          );
          headRaycaster.setFromCamera(pointerNdc, camera);
          return headRaycaster
            .intersectObject(vrm.scene, true)
            .some((hit) => hit.point.distanceTo(headWorldPosition) <= 0.3);
        }
        function callCompanionHandler(name) {
          const bridge = window.flutter_inappwebview;
          if (bridge && typeof bridge.callHandler === 'function') {
            bridge.callHandler(name);
          }
        }
        canvas.addEventListener('pointerdown', (event) => {
          if (!isHeadHit(event)) return;
          headPressTriggered = false;
          headPressTimer = setTimeout(() => {
            headPressTriggered = true;
            callCompanionHandler('o2HeadPat');
          }, 550);
        });
        let singleTapTimer = null;
        let bounceVelocity = 0;
        let bounceAngle = 0;
        window.triggerSpringBounce = (intensity) => {
          bounceVelocity += intensity || 0.06;
        };
        window.setCameraGazeTarget = (nx, ny) => {
          nextGazeX = Math.max(-0.24, Math.min(0.24, (nx || 0) * 0.24));
          nextGazeY = Math.max(-0.14, Math.min(0.14, (ny || 0) * 0.14));
          nextGazeAt = performance.now() + 2600;
        };
        canvas.addEventListener('pointerup', (event) => {
          if (headPressTimer !== null) {
            clearTimeout(headPressTimer);
            headPressTimer = null;
          }
          if (headPressTriggered) {
            headPressTriggered = false;
            return;
          }
          if (!isHeadHit(event)) return;
          const now = Date.now();
          if (now - lastHeadTapAt < 350) {
            lastHeadTapAt = 0;
            if (singleTapTimer !== null) {
              clearTimeout(singleTapTimer);
              singleTapTimer = null;
            }
            callCompanionHandler('o2DoubleTap');
          } else {
            lastHeadTapAt = now;
            if (singleTapTimer !== null) clearTimeout(singleTapTimer);
            singleTapTimer = setTimeout(() => {
              singleTapTimer = null;
              callCompanionHandler('o2SingleTap');
            }, 360);
          }
        });
        canvas.addEventListener('pointercancel', () => {
          if (headPressTimer !== null) clearTimeout(headPressTimer);
          if (singleTapTimer !== null) clearTimeout(singleTapTimer);
          headPressTimer = null;
          singleTapTimer = null;
          headPressTriggered = false;
        });
        canvas.addEventListener('pointermove', (event) => {
          const rect = canvas.getBoundingClientRect();
          if (rect.width <= 0 || rect.height <= 0) return;
          const normalizedX = ((event.clientX - rect.left) / rect.width) * 2 - 1;
          const normalizedY = 1 - ((event.clientY - rect.top) / rect.height) * 2;
          nextGazeX = Math.max(-0.24, Math.min(0.24, normalizedX * 0.24));
          nextGazeY = Math.max(-0.14, Math.min(0.14, normalizedY * 0.14));
          nextGazeAt = performance.now() + 2600;
        }, { passive: true });
      } else {
        showError('Loading Error', 'VRM model not loaded correctly');
      }
    }, undefined, (e) => {
      const msg = (e && (e.message || e.type)) ? String(e.message || e.type) : String(e);
      window.vrmError = msg;
      showError('Loading Error', msg);
    });

    addEventListener('resize', () => {
      camera.aspect = innerWidth/innerHeight;
      camera.updateProjectionMatrix();
      renderer.setSize(innerWidth, innerHeight);
    });

    const clock = new THREE.Clock();
    const gazeTarget = new THREE.Vector3(0, 1.35, 2.2);
    let gazeX = 0;
    let gazeY = 0;
    let nextGazeAt = 0;
    let nextGazeX = 0;
    let nextGazeY = 0;

    function updateEyeSaccades(now) {
      if (!vrm || !vrm.lookAt || typeof vrm.lookAt.lookAt !== 'function') return;
      if (now >= nextGazeAt) {
        nextGazeX = (Math.random() - 0.5) * 0.12;
        nextGazeY = (Math.random() - 0.5) * 0.08;
        nextGazeAt = now + 900 + Math.random() * 1900;
      }
      gazeX += (nextGazeX - gazeX) * 0.42;
      gazeY += (nextGazeY - gazeY) * 0.42;
      gazeTarget.set(gazeX, 1.35 + gazeY, 2.2);
      vrm.lookAt.lookAt(gazeTarget);
    }

    const IDLE_TIMEOUT_MS  = 10000;
    const IDLE_FRAME_MS    = 1000 / 15;
    let   lastActivityTime = performance.now();
    let   lastFrameTime    = 0;
    let   isIdle           = false;
    let   animationFrameId = null;
    let   idleTimerId      = null;

    function scheduleNextFrame() {
      if (document.hidden || animationFrameId !== null || idleTimerId !== null) return;
      if (isIdle) {
        const wait = Math.max(0, IDLE_FRAME_MS - (performance.now() - lastFrameTime));
        idleTimerId = window.setTimeout(() => {
          idleTimerId = null;
          if (!document.hidden) animationFrameId = requestAnimationFrame(animate);
        }, wait);
      } else {
        animationFrameId = requestAnimationFrame(animate);
      }
    }

    function resetIdle() {
      lastActivityTime = performance.now();
      isIdle = false;
      if (idleTimerId !== null) {
        clearTimeout(idleTimerId);
        idleTimerId = null;
      }
      scheduleNextFrame();
    }

    document.addEventListener('pointermove', resetIdle, { passive: true });
    document.addEventListener('pointerdown', resetIdle, { passive: true });
    document.addEventListener('touchstart',  resetIdle, { passive: true });

    function animate(now) {
      animationFrameId = null;
      if (document.hidden) return;
      if (!isIdle && (now - lastActivityTime) > IDLE_TIMEOUT_MS) isIdle = true;
      lastFrameTime = now;

      const dt = Math.min(clock.getDelta(), 0.05);
      if (vrm) {
        if (Math.abs(bounceVelocity) > 0.001 || Math.abs(bounceAngle) > 0.001) {
          bounceVelocity += -bounceAngle * 18 * dt - bounceVelocity * 5.0 * dt;
          bounceAngle += bounceVelocity * dt;
          const headBone = vrm.humanoid && vrm.humanoid.getNormalizedBoneNode('head');
          if (headBone) {
            headBone.rotation.z = bounceAngle * 0.4;
            headBone.rotation.x = Math.abs(bounceAngle) * 0.2;
          }
        }
        vrm.update(dt);
      }
      updateEyeSaccades(now);
      const currentHour = Math.floor(getLightingHour());
      if (currentHour !== lastLightingHour) {
        lastLightingHour = currentHour;
        updateTimeLighting();
      }
      renderer.render(scene, camera);
      scheduleNextFrame();
    }

    window.captureVrmFrame = () => {
      if (!vrm) return null;
      renderer.render(scene, camera);
      return renderer.domElement.toDataURL('image/png');
    };

    document.addEventListener('visibilitychange', () => {
      if (document.hidden) {
        if (animationFrameId !== null) cancelAnimationFrame(animationFrameId);
        if (idleTimerId !== null) clearTimeout(idleTimerId);
        animationFrameId = null;
        idleTimerId = null;
        clock.stop();
      } else {
        clock.start();
        updateTimeLighting();
        resetIdle();
      }
    });
    if (!document.hidden) {
      clock.start();
      scheduleNextFrame();
    }
  }
}
</script></body></html>''';

  String _jsString(String value) =>
      "'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'")}'";

  Vrm2DExpression _fallbackExpression(
    CompanionAffect affect,
    CompanionMode mode,
  ) {
    if (affect != CompanionAffect.neutral) {
      return switch (affect) {
        CompanionAffect.happy => Vrm2DExpression.happy,
        CompanionAffect.excited => Vrm2DExpression.excited,
        CompanionAffect.sleepy => Vrm2DExpression.sleepy,
        CompanionAffect.focused => Vrm2DExpression.thinking,
        CompanionAffect.surprised => Vrm2DExpression.surprised,
        CompanionAffect.relaxed => Vrm2DExpression.relaxed,
        CompanionAffect.sad => Vrm2DExpression.sad,
        CompanionAffect.neutral => Vrm2DExpression.neutral,
      };
    }
    return switch (mode) {
      CompanionMode.idle => Vrm2DExpression.neutral,
      CompanionMode.planning => Vrm2DExpression.thinking,
      CompanionMode.executing => Vrm2DExpression.excited,
      CompanionMode.awaitingApproval => Vrm2DExpression.surprised,
      CompanionMode.paused => Vrm2DExpression.relaxed,
      CompanionMode.error => Vrm2DExpression.sad,
    };
  }

  Widget _buildModelView() {
    if (VrmOverlaySettings.instance.twoDMode || _use2DFallback) {
      return RepaintBoundary(
        key: _twoDViewKey,
        child: Vrm2DFallback(
          avatarAsset: WaifuProfiles.current.avatar,
          speaking: AvatarLipSyncService.instance.isSpeaking,
          expression: _fallbackExpression(
            AutonomousCompanionEngine.instance.state.affect,
            AutonomousCompanionEngine.instance.state.mode,
          ),
        ),
      );
    }
    if (_loading && _uri == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: LauncherColors.accent,
          strokeWidth: 2.5,
        ),
      );
    }
    if (_error != null || _uri == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: LauncherColors.red.withValues(alpha: 0.7),
                size: 32,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'VRM model unavailable',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: LauncherColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Semantics(
                    label: 'Pick custom 3D model from storage',
                    child: ElevatedButton.icon(
                      onPressed: _pickAndLoadVrmFromStorage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LauncherColors.cyan,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.folder_open_rounded, size: 16),
                      label: const Text(
                        'Import VRM',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: 'Use 2D companion instead',
                    child: ElevatedButton.icon(
                      onPressed: () {
                        VrmOverlaySettings.instance.twoDMode = true;
                        setState(() => _use2DFallback = true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LauncherColors.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.face_rounded, size: 16),
                      label: const Text(
                        '2D Companion',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: 'Retry loading 3D model',
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _use2DFallback = false);
                        _retryLoad();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LauncherColors.secondary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text(
                        'Retry',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return InAppWebView(
      key: ValueKey('$_uri $_isLowEndDevice'),
      initialData: InAppWebViewInitialData(
        data: _sceneHtml(_uri!, lowPerformance: _isLowEndDevice),
        baseUrl: WebUri('http://127.0.0.1/'),
        encoding: 'utf-8',
      ),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        transparentBackground: false,
        supportZoom: false,
        verticalScrollBarEnabled: false,
        horizontalScrollBarEnabled: false,
        allowFileAccessFromFileURLs: true,
        allowUniversalAccessFromFileURLs: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
        domStorageEnabled: true,
        databaseEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
      ),
      onWebViewCreated: (controller) {
        _webViewController = controller;
        controller.addJavaScriptHandler(
          handlerName: 'o2SingleTap',
          callback: (_) {
            unawaited(_onCompanionSingleTap());
            return true;
          },
        );
        controller.addJavaScriptHandler(
          handlerName: 'o2DoubleTap',
          callback: (_) {
            unawaited(_onCompanionDoubleTap());
            return true;
          },
        );
        controller.addJavaScriptHandler(
          handlerName: 'o2HeadPat',
          callback: (_) {
            unawaited(_onCompanionHeadPat());
            return true;
          },
        );
      },
      onLoadStop: (controller, url) async {
        _webViewController = controller;
        _lastCompanionMode = null;
        _lastCompanionAffect = null;
        _onCompanionStateChanged();
        unawaited(_pushWeatherLighting(controller));
        await _awaitVrmLoadResult(controller);
      },
      onReceivedError: (controller, request, error) {
        // initialData + virtual docs can surface main-frame noise — ignore.
        final url = request.url.toString();
        final isMainFrame = request.isForMainFrame ?? true;
        final isVirtualDoc =
            url.isEmpty ||
            url == 'about:blank' ||
            url == 'http://127.0.0.1/' ||
            url == 'file:///' ||
            url == 'file://';
        if (!isMainFrame || isVirtualDoc || _modelReady) return;
        // Subresource script failures are reported via window.vrmError.
        if (url.endsWith('.js') || url.endsWith('.vrm')) return;
        if (mounted) {
          setState(() {
            _error = error.description;
            _loading = false;
          });
        }
      },
      onConsoleMessage: (controller, consoleMessage) {
        // Load success/failure is owned by _awaitVrmLoadResult.
        if (consoleMessage.messageLevel != ConsoleMessageLevel.ERROR) return;
        if (_modelReady) return;
        final msg = consoleMessage.message;
        final lower = msg.toLowerCase();
        final looksFatal =
            lower.contains('uncaught') ||
            lower.contains('model failed') ||
            lower.contains('webgl is not available') ||
            lower.contains('required libraries not loaded') ||
            lower.contains('failed to fetch') ||
            lower.contains('net::err');
        if (!looksFatal) return;
        if (mounted) {
          setState(() {
            _error = 'JavaScript error: $msg';
            _loading = false;
            if (lower.contains('webgl')) _use2DFallback = true;
          });
        }
      },
      androidOnPermissionRequest: (controller, origin, resources) async {
        return PermissionRequestResponse(
          resources: resources,
          action: PermissionRequestResponseAction.GRANT,
        );
      },
      onReceivedHttpError: (controller, request, errorResponse) {
        final url = request.url.toString();
        final isMainFrame = request.isForMainFrame ?? true;
        if (!isMainFrame || _modelReady) return;
        if (url.endsWith('.png') || url.endsWith('.ico')) return;
        // Let the JS loader own .vrm / .js failures via window.vrmError.
        if (url.endsWith('.vrm') || url.endsWith('.js')) return;
        if (mounted) {
          setState(() {
            _error = 'HTTP error: ${errorResponse.statusCode}';
            _loading = false;
          });
        }
      },
    );
  }

  Widget _buildDialogueBubble() {
    final hasReply = _waifuReply.isNotEmpty;
    final isThinking = _isProcessingAi;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xE61F1530),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: LauncherColors.accent.withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: LauncherColors.accent.withValues(alpha: 0.25),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                hasReply ? Icons.auto_awesome_rounded : Icons.mic_rounded,
                size: 14,
                color: LauncherColors.accent,
              ),
              const SizedBox(width: 6),
              Text(
                hasReply
                    ? WaifuProfiles.current.name
                    : (isThinking
                          ? '${WaifuProfiles.current.name} is thinking...'
                          : 'You:'),
                style: const TextStyle(
                  color: LauncherColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (isThinking)
            const Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: LauncherColors.accent,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Formulating response...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            )
          else
            Text(
              hasReply ? _waifuReply : _userSpeech,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                height: 1.35,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVoiceControlBar() {
    return Center(
      child: GestureDetector(
        onTap: _toggleVoiceInteraction,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              colors: _isListening
                  ? [const Color(0xFFFF2D6F), const Color(0xFFFF6B9D)]
                  : [
                      LauncherColors.accent.withValues(alpha: 0.85),
                      LauncherColors.secondary.withValues(alpha: 0.85),
                    ],
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (_isListening
                            ? const Color(0xFFFF2D6F)
                            : LauncherColors.accent)
                        .withValues(alpha: 0.45),
                blurRadius: _isListening ? 20 : 12,
                spreadRadius: _isListening ? 4 : 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _isListening
                    ? 'Listening... Tap to stop'
                    : (_isProcessingAi
                          ? 'Thinking...'
                          : 'Tap to talk to ${WaifuProfiles.current.name}'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Collapsed chip (bottom-right). Draggable; tap opens the full page.
  Widget _buildChip(Size size, bool isWorking) {
    final isSmallScreen = size.width < 360 || size.height < 640;
    final collapsedSize = isSmallScreen ? 52.0 : 56.0;
    if (!_initializedPosition) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_initializedPosition) {
          setState(() {
            _pos = Offset(
              size.width - collapsedSize - 16,
              size.height - collapsedSize - 16,
            );
            _initializedPosition = true;
          });
        }
      });
    }
    final left = _pos.dx
        .clamp(0.0, (size.width - collapsedSize).clamp(0.0, double.infinity))
        .toDouble();
    final top = _pos.dy
        .clamp(0.0, (size.height - collapsedSize).clamp(0.0, double.infinity))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        label: 'O2 Companion',
        hint: 'Tap to open 3D companion',
        child: GestureDetector(
          onPanUpdate: (details) => setState(() {
            _pos = Offset(
              _pos.dx + details.delta.dx,
              _pos.dy + details.delta.dy,
            );
          }),
          onTap: _toggleExpanded,
          child: Container(
            width: collapsedSize,
            height: collapsedSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  LauncherColors.accent.withValues(alpha: 0.92),
                  LauncherColors.secondary.withValues(alpha: 0.88),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: LauncherColors.accent.withValues(alpha: 0.35),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: collapsedSize * 0.48,
            ),
          ),
        ),
      ),
    );
  }

  /// Full-page companion: slides in from the right, solid anime backdrop.
  Widget _buildFullPage(Size size, {required bool isWorking}) {
    final isFullScreen = _fullScreen;
    return SlideTransition(
      position: _pageOffset,
      child: Material(
        color: const Color(0xFF141022),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2A1B3D), Color(0xFF141022)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isWorking
                              ? LauncherColors.green.withValues(alpha: 0.25)
                              : LauncherColors.accent.withValues(alpha: 0.25),
                        ),
                        child: Icon(
                          Icons.circle,
                          size: 8,
                          color: isWorking
                              ? LauncherColors.green
                              : LauncherColors.accent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'O2 Companion',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isFullScreen)
                        IconButton(
                          tooltip: 'Exit full screen',
                          onPressed: _toggleFullScreen,
                          icon: const Icon(
                            Icons.fullscreen_exit_rounded,
                            color: Colors.white70,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: _closePage,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _actionButton(
                        icon: Icons.person_rounded,
                        label: 'Model',
                        onTap: _loadCustomModel,
                        color: LauncherColors.cyan,
                      ),
                      _actionButton(
                        icon: Icons.camera_alt_rounded,
                        label: 'Shot',
                        onTap: _takeScreenshot,
                        color: LauncherColors.secondary,
                      ),
                      _actionButton(
                        icon: Icons.fullscreen_rounded,
                        label: 'Full',
                        onTap: _toggleFullScreen,
                        color: LauncherColors.green,
                      ),
                      _actionButton(
                        icon: Icons.settings_rounded,
                        label: 'Settings',
                        onTap: _showSettings,
                        color: LauncherColors.orange,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        Positioned.fill(child: _buildModelView()),
                        if (_waifuReply.isNotEmpty ||
                            _isProcessingAi ||
                            _userSpeech.isNotEmpty)
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 14,
                            child: _buildDialogueBubble(),
                          ),
                        Positioned(
                          bottom: 14,
                          left: 0,
                          right: 0,
                          child: _buildVoiceControlBar(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _detectDevicePerformance();
    final size = MediaQuery.sizeOf(context);
    final isWorking =
        AutonomousCompanionEngine.instance.state.mode != CompanionMode.idle;

    // Full page layer — stays mounted after first open (Offstage when closed).
    final pageLayer = _pageMounted
        ? Positioned.fill(
            child: IgnorePointer(
              ignoring: !_expanded,
              child: Offstage(
                offstage: !_expanded,
                child: _buildFullPage(size, isWorking: isWorking),
              ),
            ),
          )
        : const SizedBox.shrink();

    // Keep-alive tree when collapsed after a previous open (WebView not disposed).
    if (!_expanded && _pageMounted) {
      return Positioned.fill(
        child: Stack(children: [pageLayer, _buildChip(size, isWorking)]),
      );
    }

    if (_expanded) {
      return Positioned.fill(
        child: ListenableBuilder(
          listenable: AutonomousCompanionEngine.instance,
          builder: (context, _) => _buildFullPage(size, isWorking: isWorking),
        ),
      );
    }

    return _buildChip(size, isWorking);
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Semantics(
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: color.withValues(alpha: 0.15),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelSelectionSheet extends StatelessWidget {
  final List<VrmModelInfo> models;
  final Function(VrmModelInfo) onSelected;
  final VoidCallback onPickCustom;

  const _ModelSelectionSheet({
    required this.models,
    required this.onSelected,
    required this.onPickCustom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: LauncherColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Select VRM Model',
            style: TextStyle(
              color: LauncherColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(
              Icons.file_upload_outlined,
              color: LauncherColors.green,
            ),
            title: const Text(
              'Import .VRM from device',
              style: TextStyle(color: LauncherColors.textPrimary),
            ),
            subtitle: const Text(
              'Select any .vrm file from Downloads or storage',
              style: TextStyle(
                color: LauncherColors.textSecondary,
                fontSize: 12,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              onPickCustom();
            },
          ),
          const Divider(color: Colors.white12),
          ...models.map(
            (model) => ListTile(
              leading: Icon(
                model.isBundled
                    ? Icons.star_rounded
                    : Icons.person_outline_rounded,
                color: LauncherColors.accent,
              ),
              title: Text(
                model.name,
                style: const TextStyle(color: LauncherColors.textPrimary),
              ),
              subtitle: Text(
                model.isBundled ? 'Default model' : 'Custom model',
                style: const TextStyle(
                  color: LauncherColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                onSelected(model);
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _VrmSettingsSheet extends StatefulWidget {
  const _VrmSettingsSheet();

  @override
  State<_VrmSettingsSheet> createState() => _VrmSettingsSheetState();
}

class _VrmSettingsSheetState extends State<_VrmSettingsSheet> {
  late bool _lowPerformanceMode;
  late bool _enableAnimations;
  late bool _autoLoadDefault;
  late bool _toonMode;
  late bool _cuteVoice;
  late CompanionAvatarType _avatarType;

  @override
  void initState() {
    super.initState();
    final settings = VrmOverlaySettings.instance;
    _lowPerformanceMode = settings.lowPerformanceMode;
    _enableAnimations = settings.enableAnimations;
    _autoLoadDefault = settings.autoLoadDefaultModel;
    _toonMode = settings.toonMode;
    _cuteVoice = settings.cuteVoice;
    _avatarType = settings.avatarType;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: LauncherColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'VRM Settings',
              style: TextStyle(
                color: LauncherColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            _SwitchTile(
              icon: Icons.brush_rounded,
              title: 'Anime Toon Shading',
              subtitle: 'Flat 2D-anime skin & cel-shaded 3D look',
              value: _toonMode,
              onChanged: (value) {
                setState(() => _toonMode = value);
                VrmOverlaySettings.instance.toonMode = value;
              },
            ),
            _SwitchTile(
              icon: Icons.speed_rounded,
              title: 'Low Performance Mode',
              subtitle: 'Reduce graphics quality for better performance',
              value: _lowPerformanceMode,
              onChanged: (value) {
                setState(() => _lowPerformanceMode = value);
                VrmOverlaySettings.instance.lowPerformanceMode = value;
              },
            ),
            _SwitchTile(
              icon: Icons.animation_rounded,
              title: 'Enable Animations',
              subtitle: 'Play idle and reaction animations',
              value: _enableAnimations,
              onChanged: (value) {
                setState(() => _enableAnimations = value);
                VrmOverlaySettings.instance.enableAnimations = value;
              },
            ),
            _SwitchTile(
              icon: Icons.person_add_alt_rounded,
              title: 'Auto-load Default Model',
              subtitle: 'Automatically load the default VRM model on startup',
              value: _autoLoadDefault,
              onChanged: (value) {
                setState(() => _autoLoadDefault = value);
                VrmOverlaySettings.instance.autoLoadDefaultModel = value;
              },
            ),
            _SwitchTile(
              icon: Icons.record_voice_over_rounded,
              title: 'Cute Anime Voice',
              subtitle: 'High-pitch sweet waifu timbre pitch filter',
              value: _cuteVoice,
              onChanged: (value) {
                setState(() => _cuteVoice = value);
                VrmOverlaySettings.instance.cuteVoice = value;
                di.sl<TtsService>().cuteVoiceMode = value;
              },
            ),
            _SwitchTile(
              icon: Icons.view_in_ar_rounded,
              title: '3D VRM Companion Mode',
              subtitle: 'Mature Zero Two 3D avatar (toggle off for 2D Live2D)',
              value: _avatarType == CompanionAvatarType.vrm3D,
              onChanged: (value) {
                final newType = value
                    ? CompanionAvatarType.vrm3D
                    : CompanionAvatarType.live2D;
                setState(() => _avatarType = newType);
                VrmOverlaySettings.instance.avatarType = newType;
              },
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LauncherColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Done'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: LauncherColors.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: LauncherColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: LauncherColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: LauncherColors.accent,
          ),
        ],
      ),
    );
  }
}
