import 'dart:async';
import 'dart:ui';

import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/features/companion_actions/companion_action.dart';
import 'package:anime_waifu/features/companion_actions/companion_action_registry.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_launcher.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_settings.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class PremiumChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final VoidCallback onSend;
  final VoidCallback onMicTap;
  final VoidCallback? onImagePick;
  final VoidCallback? onAssistantOverlay;
  final VoidCallback? onCompanionQuickActions;
  final bool companionLauncherEnabled;
  final bool isCompanionMenuOpen;
  final bool hasImage;
  final bool isListening;
  final bool isThinking;
  /// True while TTS is actively speaking. Bars are suppressed so the user
  /// never sees the listening indicator animate from TTS speaker audio.
  final bool isSpeaking;
  final Color? accentColor;
  /// Live microphone amplitude stream from SpeechService (0.0 – 1.0).
  final Stream<double>? soundLevelStream;

  const PremiumChatInputBar({
    super.key,
    required this.controller,
    this.focusNode,
    required this.onSend,
    required this.onMicTap,
    this.onImagePick,
    this.onAssistantOverlay,
    this.onCompanionQuickActions,
    this.companionLauncherEnabled = false,
    this.isCompanionMenuOpen = false,
    this.hasImage = false,
    this.isListening = false,
    this.isThinking = false,
    this.isSpeaking = false,
    this.accentColor,
    this.soundLevelStream,
  });

  @override
  State<PremiumChatInputBar> createState() => _PremiumChatInputBarState();
}

class _PremiumChatInputBarState extends State<PremiumChatInputBar> {
  bool _hasText = false;
  bool _isFocused = false;
  bool _panelOpen = false;
  DateTime? _lastAvatarTap;
  CompanionQuickActionsSettings? _providedQuickActionsSettings;
  CompanionQuickActionsSettings? _ownedQuickActionsSettings;

  // Live mic amplitude (0.0 – 1.0) used to drive listening bar heights.
  double _soundLevel = 0.0;
  StreamSubscription<double>? _soundLevelSub;

  bool get _ownsQuickActionsPanel =>
      widget.companionLauncherEnabled && widget.onCompanionQuickActions == null;

  CompanionQuickActionsSettings get _quickActionsSettings =>
      _providedQuickActionsSettings ??
      (_ownedQuickActionsSettings ??= CompanionQuickActionsSettings());

  void _onAvatarTap() {
    final now = DateTime.now();
    if (_lastAvatarTap != null &&
        now.difference(_lastAvatarTap!) < const Duration(milliseconds: 220)) {
      return;
    }
    _lastAvatarTap = now;
    HapticGate.run(HapticFeedback.selectionClick);
    if (_ownsQuickActionsPanel) {
      if (!_quickActionsSettings.enabled) return;
      setState(() => _panelOpen = !_panelOpen);
    }
    widget.onCompanionQuickActions?.call();
  }

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onText);
    widget.focusNode?.addListener(_onFocus);
    _subscribeSoundLevel(widget.soundLevelStream);
  }

  void _subscribeSoundLevel(Stream<double>? stream) {
    _soundLevelSub?.cancel();
    _soundLevelSub = null;
    if (stream == null) return;
    _soundLevelSub = stream.listen((level) {
      if (mounted && widget.isListening && !widget.isSpeaking) {
        setState(() => _soundLevel = level);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_providedQuickActionsSettings != null) return;
    try {
      _providedQuickActionsSettings =
          Provider.of<CompanionQuickActionsSettings>(context);
    } on ProviderNotFoundException {
      _providedQuickActionsSettings = null;
    }
  }

  /// The owning page may dispose the controller before this widget unmounts
  /// (route teardown order is not guaranteed). Touching a disposed
  /// ChangeNotifier throws — that surfaced as
  /// "A TextEditingController was used after being disposed".
  void _safeRemoveListener(ChangeNotifier notifier, VoidCallback listener) {
    try {
      notifier.removeListener(listener);
    } catch (_) {
      // Controller already disposed by its owner — nothing to detach.
    }
  }

  void _onFocus() {
    final f = widget.focusNode?.hasFocus ?? false;
    if (f != _isFocused) setState(() => _isFocused = f);
  }

  void _onText() {
    final has = widget.controller.text.trim().isNotEmpty;
    if (has != _hasText) {
      setState(() => _hasText = has);
    }
  }

  @override
  void didUpdateWidget(PremiumChatInputBar old) {
    super.didUpdateWidget(old);
    if (widget.controller != old.controller) {
      _safeRemoveListener(old.controller, _onText);
      widget.controller.addListener(_onText);
      _onText();
    }
    if (widget.focusNode != old.focusNode) {
      if (old.focusNode != null) {
        _safeRemoveListener(old.focusNode!, _onFocus);
      }
      widget.focusNode?.addListener(_onFocus);
    }
    if (!_ownsQuickActionsPanel && _panelOpen) {
      _panelOpen = false;
    }
    // Resubscribe if the stream instance changed.
    if (widget.soundLevelStream != old.soundLevelStream) {
      _subscribeSoundLevel(widget.soundLevelStream);
    }
    // Reset the displayed level when the mic goes idle or TTS takes over so
    // bars return to flat rather than freezing on the last value.
    if ((!widget.isListening || widget.isSpeaking) && _soundLevel != 0.0) {
      _soundLevel = 0.0;
    }
  }

  @override
  void dispose() {
    _safeRemoveListener(widget.controller, _onText);
    if (widget.focusNode != null) {
      _safeRemoveListener(widget.focusNode!, _onFocus);
    }
    _sendDebounce?.cancel();
    _soundLevelSub?.cancel();
    _ownedQuickActionsSettings?.dispose();
    super.dispose();
  }

  bool _isSending = false;
  Timer? _sendDebounce;

  void _send() {
    if (!_hasText || _isSending) return;
    _isSending = true;
    HapticGate.run(HapticFeedback.mediumImpact);
    widget.onSend();
    // L18: 500ms send debounce so a double-tap cannot fire a duplicate request.
    _sendDebounce?.cancel();
    _sendDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _isSending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? Theme.of(context).colorScheme.primary;
    final isNarrow = MediaQuery.sizeOf(context).width < 360;

    return Padding(
      padding: EdgeInsets.fromLTRB(isNarrow ? 8 : 12, 4, isNarrow ? 8 : 12, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_ownsQuickActionsPanel) _buildOwnedQuickActionsPanel(accent),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: _buildInputContainer(accent),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnedQuickActionsPanel(Color accent) {
    final settings = _quickActionsSettings;
    final registry = CompanionActionRegistry.instance;
    final registered = registry.registered;
    final registeredIds = registered.map((action) => action.id).toSet();
    final availableIds = registered
        .where((action) => action.supported)
        .map((action) => action.id)
        .toList(growable: false);
    final actions = [
      for (final id in settings.resolveVisibleIds(availableIds))
        ?CompanionActionCatalog.find(id),
    ];
    return CompanionQuickActionsLauncher(
      isOpen: _panelOpen,
      actions: actions,
      registeredIds: registeredIds,
      settings: settings,
      accentColor: accent,
      onClose: () {
        if (!mounted) return;
        setState(() => _panelOpen = false);
      },
      onExecute: registry.execute,
    );
  }

  Widget _buildInputContainer(Color accent) {
    final profile = WaifuProfiles.current;
    final showSend = _hasText && !widget.isListening;
    final quickActionsOpen = _ownsQuickActionsPanel
        ? _panelOpen
        : widget.isCompanionMenuOpen;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: AppPalette.cED12131B,
            border: Border.all(
              color: widget.isListening || _isFocused
                  ? accent.withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.12),
              width: widget.isListening ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: _isFocused ? 0.20 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Semantics(
                button: true,
                label: widget.companionLauncherEnabled
                    ? (quickActionsOpen
                          ? 'Close Zero Two quick actions'
                          : 'Open Zero Two quick actions')
                    : 'Open assistant overlay',
                child: TapRegion(
                  groupId: companionQuickActionsTapRegionId,
                  onTapOutside: (_) {},
                  child: GestureDetector(
                    onTap: widget.companionLauncherEnabled
                        ? _onAvatarTap
                        : widget.onAssistantOverlay,
                    onLongPress: widget.companionLauncherEnabled
                        ? widget.onAssistantOverlay
                        : null,
                    child: AnimatedScale(
                      scale: quickActionsOpen ? 1.05 : 1,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.only(right: 8, bottom: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: quickActionsOpen
                                ? accent
                                : accent.withValues(alpha: 0.7),
                            width: quickActionsOpen ? 1.6 : 1,
                          ),
                          boxShadow: quickActionsOpen
                              ? [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.55),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            profile.avatar,
                            cacheWidth: 96,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: widget.isListening
                    ? _buildListeningIndicator(accent)
                    : _buildTextField(accent),
              ),
              if (widget.onImagePick case final onImagePick?)
                _composerButton(
                  icon: widget.hasImage
                      ? Icons.image_rounded
                      : Icons.add_photo_alternate_outlined,
                  color: widget.hasImage ? accent : Colors.white70,
                  onTap: onImagePick,
                ),
              _composerButton(
                key: ValueKey(
                  showSend
                      ? 'chat_input_mic_button'
                      : 'chat_input_action_button',
                ),
                icon: widget.isListening
                    ? Icons.stop_rounded
                    : Icons.mic_rounded,
                color: widget.isListening ? accent : Colors.white70,
                onTap: widget.onMicTap,
              ),
              if (showSend)
                _composerButton(
                  key: const ValueKey('chat_input_action_button'),
                  icon: Icons.arrow_upward_rounded,
                  color: Colors.white,
                  filled: true,
                  onTap: _send,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(Color accent) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 112),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        maxLines: 5,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.newline,
        style: (textTheme.bodyMedium ?? GoogleFonts.outfit()).copyWith(
          fontSize: 15,
          height: 1.35,
          color: Colors.white,
        ),
        cursorColor: accent,
        decoration: InputDecoration(
          hintText: widget.isThinking
              ? '${WaifuProfiles.current.name} is thinking…'
              : 'Message ${WaifuProfiles.current.name}…',
          hintStyle: (textTheme.bodySmall ?? GoogleFonts.outfit()).copyWith(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 14.5,
            fontStyle: widget.isThinking ? FontStyle.italic : FontStyle.normal,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _composerButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool filled = false,
    String? semanticLabel,
    Key? key,
  }) {
    final label =
        semanticLabel ??
        (icon == Icons.arrow_upward_rounded
            ? 'Send message'
            : icon == Icons.mic_rounded
            ? 'Start voice input'
            : icon == Icons.stop_rounded
            ? 'Stop listening'
            : icon == Icons.add_photo_alternate_outlined ||
                  icon == Icons.image_rounded
            ? 'Attach image'
            : 'Action button');
    return Padding(
      key: key,
      padding: const EdgeInsets.only(left: 4),
      child: Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: () {
            HapticGate.run(HapticFeedback.selectionClick);
            onTap();
          },
          radius: 26,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? (widget.accentColor ??
                        Theme.of(context).colorScheme.primary)
                  : Colors.white.withValues(alpha: 0.07),
              border: Border.all(
                color: filled
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Icon(icon, color: color, size: 21, semanticLabel: label),
          ),
        ),
      ),
    );
  }

  Widget _buildListeningIndicator(Color accent) {
    // 5 bars: outer bars are shorter, center bar is tallest.
    // Each bar scales with the live sound level so the user gets real-time
    // feedback from their voice — not from TTS speaker output.
    const barCount = 5;
    // Relative height ratios for the bar positions (bell-curve pattern).
    const ratios = [0.45, 0.70, 1.0, 0.70, 0.45];
    const minBarH = 6.0;
    const maxBarH = 28.0;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.2),
            blurRadius: 12,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Animated bars driven by live mic amplitude.
          for (int i = 0; i < barCount; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              curve: Curves.easeOut,
              width: 4,
              height: (minBarH +
                      (maxBarH - minBarH) * _soundLevel * ratios[i])
                  .clamp(minBarH, maxBarH),
              decoration: BoxDecoration(
                color: accent.withValues(
                  alpha: 0.5 + 0.5 * _soundLevel * ratios[i],
                ),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
          const SizedBox(width: 10),
          Text(
            'Listening...',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
