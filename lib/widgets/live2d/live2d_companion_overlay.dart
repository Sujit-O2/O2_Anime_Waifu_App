import 'dart:async';

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/live2d/live2d_expression_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:live2d_flutter/live2d_flutter.dart';

/// Native Live2D companion overlay (Lisette).
///
/// Mirrors [VrmCompanionOverlay]'s contract: a draggable collapsed chip that
/// opens a full-page slide-in, keep-alive offstage rendering after the first
/// open, and a static [handleBack] consumed by `LauncherShell`.
///
/// Layout/performance structure:
/// * Single stable tree — the page layer is always Stack slot 0 once mounted
///   (chip toggles above it). Normal ↔ full-screen only changes `Positioned`
///   insets and which chrome children render, so the Android platform view is
///   never torn down or re-parented on expand/collapse or mode toggles.
/// * Engine notifications rebuild only the scoped status dots
///   (`ListenableBuilder` around the dot itself), never the page tree.
/// * `Offstage` engages only after the slide-out animation fully dismisses,
///   so the reverse slide stays visible.
/// * Full screen is genuinely edge-to-edge (model at 0,0,0,0) with a
///   floating translucent control pill instead of header + action rows.
/// * App lifecycle pauses native rendering while backgrounded.
///
/// Lip-sync works by switching quantized `ls_{mood}_{level}` composite
/// expressions on every `AvatarLipSyncService` tick while TTS speech is
/// active (see `live2d_expression_map.dart` for the index layout). Motions
/// are only used for one-shot actions — `startMotion` in this plugin leaks a
/// motion object per call, so speech must never go through it.
class Live2DCompanionOverlay extends StatefulWidget {
  const Live2DCompanionOverlay({super.key});

  /// Closes the full-page companion if open. Returns true when consumed.
  static bool handleBack() {
    final state = _activeState;
    if (state == null || !state.mounted) return false;
    return state._handleBack();
  }

  static _Live2DCompanionOverlayState? _activeState;

  @override
  State<Live2DCompanionOverlay> createState() => _Live2DCompanionOverlayState();
}

class _Live2DCompanionOverlayState extends State<Live2DCompanionOverlay>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const String _modelDir = 'assets/models/lisette/';
  static const String _modelFileName = 'Lisette.model3.json';
  static const int _maxRetries = 3;

  /// Height the normal-mode chrome (header + action row) occupies above the
  /// model area: 52px header + ~54px padded action row.
  static const double _chromeHeight = 106;

  Offset _pos = const Offset(20, 100);
  bool _expanded = false;
  bool _fullScreen = false;
  bool _initializedPosition = false;

  /// Once the full page has been opened, the Live2D view stays mounted
  /// (Offstage) so collapse does not tear down the native GL surface.
  bool _pageMounted = false;

  bool _modelReady = false;
  bool _loadInFlight = false;
  String? _error;
  String? _errorDetails;
  String _status = 'Connecting to Live2D engine…';
  int _retryCount = 0;

  late final Live2DViewController _controller;
  late final AnimationController _pageSlide;
  late final Animation<Offset> _pageOffset;

  VoidCallback? _lipSyncListener;
  VoidCallback? _companionStateListener;

  bool _lastSpeaking = false;
  Live2DMood _mood = Live2DMood.neutral;
  int _lastExpressionIndex = -1;
  int _manualMoodCursor = 0;
  DateTime? _lastInteractionRewardAt;

  @override
  void initState() {
    super.initState();
    Live2DCompanionOverlay._activeState = this;
    WidgetsBinding.instance.addObserver(this);
    _controller = Live2DViewController();
    _pageSlide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _pageOffset = Tween<Offset>(
      begin: const Offset(1.05, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _pageSlide, curve: Curves.easeOutCubic));
    // Offstage is derived from (collapsed && dismissed); rebuild only when
    // the slide settles so the reverse slide-out stays visible.
    _pageSlide.addStatusListener(_onPageSlideStatus);

    _lastSpeaking = AvatarLipSyncService.instance.isSpeaking;
    _lipSyncListener = _onLipSyncChanged;
    AvatarLipSyncService.instance.addListener(_lipSyncListener!);
    _companionStateListener = _onCompanionStateChanged;
    AutonomousCompanionEngine.instance.addListener(_companionStateListener!);
    _syncMoodFromCompanion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (Live2DCompanionOverlay._activeState == this) {
      Live2DCompanionOverlay._activeState = null;
    }
    final lipSyncListener = _lipSyncListener;
    if (lipSyncListener != null) {
      AvatarLipSyncService.instance.removeListener(lipSyncListener);
    }
    final companionListener = _companionStateListener;
    if (companionListener != null) {
      AutonomousCompanionEngine.instance.removeListener(companionListener);
    }
    _controller.dispose();
    _pageSlide.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Keep the native GL loop running only while visible: backgrounded apps
    // and collapsed overlays must not keep rendering.
    _setRenderingPaused(state != AppLifecycleState.resumed || !_expanded);
  }

  void _onPageSlideStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.dismissed) {
      setState(() {}); // slide-out done → engage Offstage
    }
  }

  // ── Navigation ────────────────────────────────────────────────────────────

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

  void _toggleExpanded() {
    if (!_expanded) {
      setState(() {
        _expanded = true;
        _pageMounted = true;
        _fullScreen = false;
      });
      _pageSlide.forward();
      _setRenderingPaused(false);
      unawaited(_ensureModelLoaded());
    } else {
      _pageSlide.reverse();
      setState(() => _expanded = false);
      _setRenderingPaused(true);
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
    _setRenderingPaused(!_expanded);
  }

  // ── Model lifecycle ───────────────────────────────────────────────────────

  Future<void> _ensureModelLoaded() async {
    if (_modelReady || _loadInFlight) return;
    _loadInFlight = true;
    if (mounted) {
      setState(() {
        _error = null;
        _errorDetails = null;
        _status = 'Connecting to Live2D engine…';
      });
    }
    try {
      await _controller.whenAttached.timeout(
        const Duration(seconds: 15),
      );
      if (mounted) setState(() => _status = 'Loading Lisette model…');
      final ok = await _controller
          .loadModel(
            modelDir: _modelDir,
            modelFileName: _modelFileName,
          )
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (ok) {
        setState(() {
          _modelReady = true;
          _retryCount = 0;
          _error = null;
        });
        _applyCurrentExpression();
        _setRenderingPaused(!_expanded);
        // Gentle breathing loop so the model is alive instead of frozen;
        // nobody starts an Idle group automatically in Cubism.
        unawaited(
          _controller
              .startMotion(group: 'Idle', index: 0, priority: 1)
              .catchError(
                (Object e) => AppLogger.error(
                  'Live2DOverlay',
                  'idle breathing motion failed',
                  e,
                ),
              ),
        );
      } else {
        _handleLoadFailure(
          'Model failed to load',
          'native returned false for $_modelFileName',
        );
      }
    } on Live2DException catch (e) {
      AppLogger.error('Live2DOverlay', 'Model load failed: ${e.code}', e);
      if (mounted) _handleLoadFailure('Model failed to load', '${e.code}: ${e.message}');
    } catch (e, st) {
      AppLogger.error('Live2DOverlay', 'Model load failed', e, st);
      if (mounted) _handleLoadFailure('Model failed to load', e.toString());
    } finally {
      _loadInFlight = false;
    }
  }

  void _handleLoadFailure(String message, [String? details]) {
    _retryCount++;
    if (_retryCount >= _maxRetries) {
      setState(() {
        _error = message;
        _errorDetails = details;
      });
    } else {
      setState(() {
        _status = 'Load failed (attempt $_retryCount/$_maxRetries), retrying…';
      });
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted) unawaited(_ensureModelLoaded());
      });
    }
  }

  void _retryLoad() {
    setState(() {
      _error = null;
      _errorDetails = null;
      _retryCount = 0;
      _modelReady = false;
      _status = 'Connecting to Live2D engine…';
      _lastExpressionIndex = -1;
    });
    unawaited(_ensureModelLoaded());
  }

  void _setRenderingPaused(bool paused) {
    if (!_modelReady || !_controller.value.isAttached) return;
    unawaited(
      _controller.setRenderingPaused(paused).catchError((Object e) {
        AppLogger.error('Live2DOverlay', 'setRenderingPaused failed', e);
      }),
    );
  }

  // ── Expressions ───────────────────────────────────────────────────────────

  /// Engine listener: mood sync only. The engine fires `notifyListeners()`
  /// from a dozen sites — rebuilding the page (and its platform view) on
  /// every tick caused the jank this overlay used to suffer from. The status
  /// dots subscribe themselves via scoped `ListenableBuilder`s instead.
  void _onCompanionStateChanged() {
    if (!mounted) return;
    final previousMood = _mood;
    _syncMoodFromCompanion();
    if (_mood != previousMood) {
      _applyCurrentExpression();
    }
  }

  void _syncMoodFromCompanion() {
    final state = AutonomousCompanionEngine.instance.state;
    _mood = live2DMoodFromCompanion(state.affect, state.mode);
    _manualMoodCursor = _mood.index;
  }

  void _onLipSyncChanged() {
    final lipSync = AvatarLipSyncService.instance;
    final speaking = lipSync.isSpeaking;
    final wasSpeaking = _lastSpeaking;
    _lastSpeaking = speaking;
    if (!_modelReady || !mounted) return;
    if (speaking) {
      final level = live2DMouthLevel(lipSync.mouthOpen);
      _applyExpression(live2DSpeechExpressionIndex(_mood, level));
    } else if (wasSpeaking) {
      _applyExpression(kLive2DMoodExpressionIndex[_mood] ?? 0);
    }
  }

  void _applyCurrentExpression() {
    if (!_modelReady) return;
    final lipSync = AvatarLipSyncService.instance;
    if (lipSync.isSpeaking) {
      _applyExpression(
        live2DSpeechExpressionIndex(_mood, live2DMouthLevel(lipSync.mouthOpen)),
      );
    } else {
      _applyExpression(kLive2DMoodExpressionIndex[_mood] ?? 0);
    }
  }

  Future<void> _applyExpression(int index) async {
    if (!_modelReady || index == _lastExpressionIndex) return;
    _lastExpressionIndex = index;
    try {
      await _controller.setExpression(index);
    } on Live2DException catch (e) {
      _lastExpressionIndex = -1;
      AppLogger.error(
        'Live2DOverlay',
        'setExpression($index) failed: ${e.code}',
        e,
      );
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _wave() async {
    await HapticFeedback.lightImpact();
    if (_modelReady) {
      try {
        await _controller.startMotion(group: 'Action', index: 0);
      } on Live2DException catch (e) {
        AppLogger.error('Live2DOverlay', 'Wave motion failed: ${e.code}', e);
      }
    }
    await _awardInteractionPoints(1);
  }

  void _cycleMood() {
    HapticFeedback.selectionClick();
    _manualMoodCursor = (_manualMoodCursor + 1) % Live2DMood.values.length;
    _mood = Live2DMood.values[_manualMoodCursor];
    _applyCurrentExpression();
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

  void _showCredit() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lisette — credits'),
        content: const Text(
          'Lisette Live2D model\n\n'
          'Character design © AstralShiftPro (Pocket Mirror)\n'
          'Live2D rig © shiranui_bzw\n\n'
          'Live2D Cubism framework © Live2D Inc., used under the '
          'Live2D Open Software License.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ── View building ─────────────────────────────────────────────────────────

  Widget _buildModelView() {
    final loading = _loadInFlight || (!_modelReady && _error == null);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Backdrop — night sky keeps the page in-theme and the model readable.
        const Positioned.fill(
          child: Image(
            image: AssetImage('assets/bgs/bg_ch3_02_bg.webp'),
            fit: BoxFit.cover,
          ),
        ),
        // Soft scrim for header/action-row legibility over the scene.
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x22000000),
                  Color(0x88000000),
                ],
              ),
            ),
          ),
        ),
        // Always mounted while the page is alive: the controller only
        // attaches (and loadModel only works) when this view exists.
        Live2DView(controller: _controller),
        if (loading)
          ColoredBox(
            color: const Color(0xFF141022),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: LauncherColors.accent,
                      strokeWidth: 2.5,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _status,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: LauncherColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_error != null && !_modelReady)
          ColoredBox(
            color: const Color(0xFF141022),
            child: Center(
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
                      _error ?? 'Live2D model unavailable',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: LauncherColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    if (_errorDetails != null) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        _errorDetails!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: LauncherColors.textSecondary,
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Semantics(
                      label: 'Retry loading Live2D model',
                      child: ElevatedButton.icon(
                        onPressed: _retryLoad,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LauncherColors.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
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
              ),
            ),
          ),
      ],
    );
  }

  /// Collapsed chip (bottom-right). Draggable; tap opens the full page.
  Widget _buildChip(Size size) {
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
        hint: 'Tap to open Live2D companion',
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

  /// The full page — one stable subtree. Mode changes (normal/full screen)
  /// only swap `Positioned` insets, radius and which chrome children render;
  /// the model stays Stack slot 0 so the platform view is never re-parented.
  Widget _buildPage() {
    final pad = MediaQuery.paddingOf(context);
    final isFullScreen = _fullScreen;
    return Material(
      color: const Color(0xFF141022),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2A1B3D), Color(0xFF141022)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Model — always child 0. Full screen flips the insets to
            // edge-to-edge; that is a pure layout change on this element.
            Positioned(
              left: 0,
              right: 0,
              top: isFullScreen ? 0 : pad.top + _chromeHeight,
              bottom: isFullScreen ? 0 : pad.bottom + 10,
              child: ClipRRect(
                borderRadius: isFullScreen
                    ? BorderRadius.zero
                    : BorderRadius.circular(16),
                child: _buildModelView(),
              ),
            ),
            if (!isFullScreen) _buildNormalChrome(pad.top),
            if (isFullScreen) _buildFullScreenPill(pad.top),
          ],
        ),
      ),
    );
  }

  /// Normal mode: header + action row as an overlay column (model starts
  /// directly below [_chromeHeight]).
  Widget _buildNormalChrome(double padTop) {
    return Positioned(
      top: padTop,
      left: 0,
      right: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 52,
            child: Row(
              children: [
                const SizedBox(width: 12),
                ListenableBuilder(
                  listenable: AutonomousCompanionEngine.instance,
                  builder: (context, _) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _dotColor().withValues(alpha: 0.25),
                    ),
                    child: Icon(Icons.circle, size: 8, color: _dotColor()),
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
                IconButton(
                  tooltip: 'Close',
                  onPressed: _closePage,
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _actionButton(
                  icon: Icons.waving_hand_rounded,
                  label: 'Wave',
                  onTap: _wave,
                  color: LauncherColors.cyan,
                ),
                _actionButton(
                  icon: Icons.mood_rounded,
                  label: 'Mood',
                  onTap: _cycleMood,
                  color: LauncherColors.secondary,
                ),
                _actionButton(
                  icon: Icons.fullscreen_rounded,
                  label: 'Full',
                  onTap: _toggleFullScreen,
                  color: LauncherColors.green,
                ),
                _actionButton(
                  icon: Icons.info_rounded,
                  label: 'Credit',
                  onTap: _showCredit,
                  color: LauncherColors.orange,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _dotColor() {
    final isWorking =
        AutonomousCompanionEngine.instance.state.mode != CompanionMode.idle;
    return isWorking ? LauncherColors.green : LauncherColors.accent;
  }

  /// Full screen: floating translucent control pill over the edge-to-edge
  /// model. No header/action rows — the model occupies the entire display.
  Widget _buildFullScreenPill(double padTop) {
    return Positioned(
      top: padTop + 8,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pillButton(
                icon: Icons.fullscreen_exit_rounded,
                label: 'Exit full screen',
                onTap: _toggleFullScreen,
                color: Colors.white70,
              ),
              _pillButton(
                icon: Icons.waving_hand_rounded,
                label: 'Wave',
                onTap: _wave,
                color: LauncherColors.cyan,
              ),
              _pillButton(
                icon: Icons.mood_rounded,
                label: 'Mood',
                onTap: _cycleMood,
                color: LauncherColors.secondary,
              ),
              _pillButton(
                icon: Icons.info_rounded,
                label: 'Credit',
                onTap: _showCredit,
                color: LauncherColors.orange,
              ),
              _pillButton(
                icon: Icons.close_rounded,
                label: 'Close',
                onTap: _closePage,
                color: Colors.white70,
              ),
            ],
          ),
        ),
      ),
    );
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

  Widget _pillButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Semantics(
      label: label,
      button: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // One tree, always: page (slot 0 once mounted) + chip on top while
    // collapsed. The platform view never changes slots, and engine ticks
    // never reach this method — only the scoped dots above listen.
    return Positioned.fill(
      child: Stack(
        children: [
          if (_pageMounted)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_expanded,
                child: Offstage(
                  offstage: !_expanded && _pageSlide.isDismissed,
                  child: SlideTransition(
                    position: _pageOffset,
                    child: _buildPage(),
                  ),
                ),
              ),
            ),
          if (!_expanded) _buildChip(size),
        ],
      ),
    );
  }
}
