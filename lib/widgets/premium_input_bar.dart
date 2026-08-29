import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// BEAST PREMIUM CHAT INPUT BAR — Zero Two OS v16.0
/// Rebuilt from scratch: perfect alignment, buttery animations, sexy glass
/// ═══════════════════════════════════════════════════════════════════════════

class PremiumChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final VoidCallback onSend;
  final VoidCallback onMicTap;
  final VoidCallback? onImagePick;
  final VoidCallback? onSurpriseMe;
  final VoidCallback? onAssistantOverlay;
  final bool hasImage;
  final bool isListening;
  final bool isThinking;
  final List<String> smartReplies;
  final Function(String)? onSmartReply;
  final Color? accentColor;

  const PremiumChatInputBar({
    super.key,
    required this.controller,
    this.focusNode,
    required this.onSend,
    required this.onMicTap,
    this.onImagePick,
    this.onSurpriseMe,
    this.onAssistantOverlay,
    this.hasImage = false,
    this.isListening = false,
    this.isThinking = false,
    this.smartReplies = const [],
    this.onSmartReply,
    this.accentColor,
  });

  @override
  State<PremiumChatInputBar> createState() => _PremiumChatInputBarState();
}

class _PremiumChatInputBarState extends State<PremiumChatInputBar>
    with TickerProviderStateMixin {
  /// #209: cached blur filter — recreating `ImageFilter.blur` on every frame
  /// forced the backdrop to be re-uploaded to the GPU.
  static final ImageFilter _barBlur =
      ImageFilter.blur(sigmaX: 18, sigmaY: 18);

  late AnimationController _morphCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _chipCtrl;
  late AnimationController _pulseCtrl;

  late Animation<double> _morphAnim;
  late Animation<Offset> _chipSlide;
  late Animation<double> _chipFade;

  bool _hasText = false;
  bool _showChips = false;
  bool _isFocused = false;
  final List<double> _bars = List.generate(20, (_) => 0.25);
  final _rand = math.Random();

  @override
  void initState() {
    super.initState();
    _morphCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 90))..addListener(_tickWave);
    _chipCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

    _morphAnim = CurvedAnimation(parent: _morphCtrl, curve: Curves.easeOutCubic);
    _chipSlide = Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero)
        .animate(CurvedAnimation(parent: _chipCtrl, curve: Curves.easeOutCubic));
    _chipFade = CurvedAnimation(parent: _chipCtrl, curve: Curves.easeOut);

    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onText);
    if (_hasText) _morphCtrl.value = 1;
    widget.focusNode?.addListener(_onFocus);

    if (widget.smartReplies.isNotEmpty || widget.onSurpriseMe != null) {
      _showChips = true;
      _chipCtrl.forward();
    }
    if (widget.isListening) {
      _waveCtrl.repeat();
      _pulseCtrl.repeat(reverse: true);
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
      if (has) {
        _morphCtrl.forward();
        HapticFeedback.selectionClick();
      } else {
        _morphCtrl.reverse();
      }
    }
  }

  void _tickWave() {
    if (!widget.isListening) return;
    for (int i = 0; i < _bars.length; i++) {
      final tgt = 0.15 + _rand.nextDouble() * 0.85;
      _bars[i] += (tgt - _bars[i]) * 0.35;
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(PremiumChatInputBar old) {
    super.didUpdateWidget(old);
    if (widget.controller != old.controller) {
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      _onText();
    }
    if (widget.focusNode != old.focusNode) {
      old.focusNode?.removeListener(_onFocus);
      widget.focusNode?.addListener(_onFocus);
    }
    if (widget.isListening && !old.isListening) {
      _waveCtrl.repeat();
      _pulseCtrl.repeat(reverse: true);
    } else if (!widget.isListening && old.isListening) {
      _waveCtrl.stop();
      _pulseCtrl.stop();
      for (int i = 0; i < _bars.length; i++) _bars[i] = 0.25;
    }
    final hasReplies = widget.smartReplies.isNotEmpty || widget.onSurpriseMe != null;
    final hadReplies = old.smartReplies.isNotEmpty || old.onSurpriseMe != null;
    if (hasReplies && !hadReplies) {
      _showChips = true;
      _chipCtrl.forward(from: 0);
    } else if (!hasReplies && hadReplies) {
      _chipCtrl.reverse().then((_) { if (mounted) setState(() => _showChips = false); });
    } else if (hasReplies && widget.smartReplies != old.smartReplies) {
      _chipCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    widget.focusNode?.removeListener(_onFocus);
    _morphCtrl.dispose();
    _waveCtrl.dispose();
    _chipCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _send() {
    if (!_hasText) return;
    HapticFeedback.mediumImpact();
    widget.onSend();
  }

  /// Insert [emoji] at the caret.
  ///
  /// #225: `TextEditingController.selection` can be invalid (`baseOffset == -1`)
  /// or stale relative to the text, so validate before slicing and always
  /// append as a fallback.
  void _insertEmoji(String emoji) {
    final controller = widget.controller;
    final text = controller.text;
    final selection = controller.selection;

    final int start;
    final int end;
    if (selection.isValid &&
        selection.start >= 0 &&
        selection.end <= text.length) {
      start = selection.start;
      end = selection.end;
    } else {
      start = text.length;
      end = text.length;
    }

    final updated = text.replaceRange(start, end, emoji);
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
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
          if (_showChips) _buildChips(accent),
          if (_showChips) const SizedBox(height: 8),
          _buildBeastBar(accent, isNarrow),
        ],
      ),
    );
  }

  Widget _buildBeastBar(Color accent, bool isNarrow) {
    final isListening = widget.isListening;
    final hasText = _hasText;
    final focused = _isFocused;
    // Border glow: listening > hasText+focused > hasText > idle
    final borderColor = isListening
        ? accent.withValues(alpha: 0.72)
        : (hasText && focused)
            ? accent.withValues(alpha: 0.55)
            : hasText
                ? accent.withValues(alpha: 0.38)
                : Colors.white.withValues(alpha: 0.10);
    final borderWidth = isListening ? 1.7 : (hasText ? 1.3 : 1.0);
    final glow = isListening ? 0.45 : hasText ? 0.22 : 0.10;

    // #209: the blurred bar is built once per `build()` and passed to
    // AnimatedBuilder as `child`, so the expensive BackdropFilter subtree is
    // NOT rebuilt on every pulse frame — only the outer glow decoration is.
    final barContent = ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: _barBlur,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: EdgeInsets.symmetric(horizontal: isNarrow ? 6 : 8, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isListening
                        ? [accent.withValues(alpha: 0.09), accent.withValues(alpha: 0.03)]
                        : [Colors.white.withValues(alpha: 0.09), Colors.white.withValues(alpha: 0.04)],
                  ),
                  border: Border.all(color: borderColor, width: borderWidth),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Attach image — 44
                    if (widget.onImagePick != null) _circleIcon(
                      size: 44,
                      bg: widget.hasImage ? accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.06),
                      border: widget.hasImage ? accent.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.10),
                      icon: widget.hasImage ? Icons.image_rounded : Icons.add_rounded,
                      iconColor: widget.hasImage ? accent : Colors.white.withValues(alpha: 0.62),
                      iconSize: 20,
                      onTap: () { HapticFeedback.selectionClick(); widget.onImagePick!(); },
                    ),
                    SizedBox(width: isNarrow ? 4 : 6),
                    // Emoji — 44 (hidden on very narrow when listening to save space)
                    if (!isNarrow || !isListening)
                      _circleIcon(
                        size: 44,
                        bg: Colors.white.withValues(alpha: 0.05),
                        border: Colors.white.withValues(alpha: 0.08),
                        child: const Text('💖', style: TextStyle(fontSize: 16)),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _insertEmoji('💖');
                        },
                      ),
                    SizedBox(width: isNarrow ? 4 : 6),
                    // Text field / waveform — Expanded, perfect vertical alignment
                    Expanded(
                      child: isListening ? _buildWaveform(accent) : _buildTextField(accent, focused, hasText),
                    ),
                    SizedBox(width: isNarrow ? 4 : 6),
                    // Send / Mic — 48 beast morph
                    _buildMorphButton(accent, isListening, hasText),
                  ],
                ),
              ),
            ),
          );

    return AnimatedBuilder(
      animation: _pulseCtrl,
      child: barContent,
      builder: (_, child) {
        final pulse = (_pulseCtrl.value * 2 - 1).abs(); // 0..1
        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: glow * (0.5 + pulse * 0.15)),
                blurRadius: isListening ? 22 + pulse * 6 : 16,
                spreadRadius: isListening ? -2 : -6,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 18,
                spreadRadius: -10,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }

  Widget _buildTextField(Color accent, bool focused, bool hasText) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 128),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: focused ? accent.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.04),
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              label: 'Message input field',
              textField: true,
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                maxLines: 5,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                style: (textTheme.bodyMedium ?? GoogleFonts.outfit()).copyWith(
                  fontSize: textTheme.bodyMedium?.fontSize ?? 15,
                  height: 1.35,
                  color: onSurface.withValues(alpha: 0.96),
                  fontWeight: FontWeight.w400,
                ),
                cursorColor: accent,
                cursorWidth: 2.2,
                cursorRadius: const Radius.circular(4),
                decoration: InputDecoration(
                  hintText: widget.isThinking ? 'Zero Two is thinking…' : 'Message Zero Two…',
                  hintStyle: (textTheme.bodySmall ?? GoogleFonts.outfit()).copyWith(
                    color: onSurface.withValues(alpha: 0.28),
                    fontSize: textTheme.bodySmall?.fontSize ?? 14.5,
                    fontWeight: FontWeight.w400,
                    fontStyle: widget.isThinking ? FontStyle.italic : FontStyle.normal,
                  ),
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          ),
          // subtle send hint when empty
          if (!hasText && !focused)
            Padding(
              padding: const EdgeInsets.only(right: 10, bottom: 10),
              child: Icon(Icons.auto_awesome_rounded, color: Colors.white.withValues(alpha: 0.18), size: 14),
            ),
        ],
      ),
    );
  }

  Widget _buildWaveform(Color accent) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.14), width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(_bars.length, (i) {
          final h = 8 + _bars[i] * 28;
          final centerDist = (i - _bars.length / 2).abs();
          final isCenter = centerDist < 3;
          final c = isCenter ? accent : accent.withValues(alpha: 0.55 + _bars[i] * 0.35);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: 3.2,
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 1.4),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(3),
              boxShadow: isCenter ? [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 6)] : null,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMorphButton(Color accent, bool isListening, bool hasText) {
    return AnimatedBuilder(
      animation: _morphAnim,
      builder: (_, __) {
        final t = _morphAnim.value;
        final isSend = hasText || t > 0.5;
        // scale pulse when listening
        final pulse = isListening ? 1.0 + 0.04 * math.sin(DateTime.now().millisecondsSinceEpoch * 0.008) : 1.0;
        final morphLabel = isListening ? 'Stop listening' : isSend ? 'Send message' : 'Start voice input';
        return Transform.scale(
          scale: pulse,
          child: Semantics(
            label: morphLabel,
            button: true,
            child: GestureDetector(
              key: const ValueKey('chat_input_action_button'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.mediumImpact();
                if (isListening) {
                  widget.onMicTap();
                } else if (hasText) {
                  _send();
                } else {
                  widget.onMicTap();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isListening
                        ? [accent, LauncherColors.secondary]
                        : isSend
                            ? [accent, LauncherColors.accentSoft]
                            : [Colors.white.withValues(alpha: 0.10), Colors.white.withValues(alpha: 0.06)],
                  ),
                  border: Border.all(
                    color: (isSend || isListening) ? Colors.transparent : Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                  boxShadow: (isSend || isListening)
                      ? [BoxShadow(color: accent.withValues(alpha: 0.42), blurRadius: 16, spreadRadius: -2, offset: const Offset(0, 4))]
                      : null,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => ScaleTransition(scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack), child: child),
                  child: isListening
                      ? const Icon(Icons.stop_rounded, key: ValueKey('stop'), color: Colors.white, size: 20)
                      : isSend
                          ? const Icon(Icons.arrow_upward_rounded, key: ValueKey('send'), color: Colors.white, size: 20)
                          : Icon(Icons.mic_rounded, key: const ValueKey('mic'), color: Colors.white.withValues(alpha: 0.72), size: 20),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _circleIcon({
    required double size,
    Color? bg,
    Color? border,
    IconData? icon,
    Color? iconColor,
    double? iconSize,
    Widget? child,
    required VoidCallback onTap,
    String? semanticsLabel,
  }) {
    final label = semanticsLabel ??
        (icon == Icons.image_rounded
            ? 'Attach image'
            : icon == Icons.add_rounded
                ? 'Add attachment'
                : child != null
                    ? 'Insert emoji'
                    : 'Action button');
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(color: border ?? Colors.transparent, width: 0.9),
          ),
          child: Center(
            child: child ?? Icon(icon, color: iconColor, size: iconSize),
          ),
        ),
      ),
    );
  }

  Widget _buildChips(Color accent) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return SlideTransition(
      position: _chipSlide,
      child: FadeTransition(
        opacity: _chipFade,
        child: SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            children: [
              if (widget.onSurpriseMe != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    label: 'Surprise me suggestion',
                    button: true,
                    child: _SurpriseChip(onPressed: widget.onSurpriseMe!),
                  ),
                ),
              ...widget.smartReplies.map((r) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Semantics(
                      label: 'Quick reply: $r',
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onSmartReply?.call(r);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [accent.withValues(alpha: 0.14), accent.withValues(alpha: 0.07)],
                            ),
                            border: Border.all(color: accent.withValues(alpha: 0.28), width: 0.9),
                            boxShadow: [
                              BoxShadow(color: accent.withValues(alpha: 0.10), blurRadius: 10, spreadRadius: -4),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome_rounded, color: accent.withValues(alpha: 0.85), size: 12),
                              const SizedBox(width: 6),
                              Text(
                                r,
                                style: (textTheme.labelMedium ?? GoogleFonts.outfit()).copyWith(
                                  fontSize: textTheme.labelMedium?.fontSize ?? 12.5,
                                  color: onSurface.withValues(alpha: 0.88),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

/// Surprise chip — beast gradient
class _SurpriseChip extends StatelessWidget {
  final VoidCallback onPressed;
  const _SurpriseChip({required this.onPressed});
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Semantics(
      label: 'Surprise me',
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(colors: [LauncherColors.secondary, LauncherColors.accent]),
            boxShadow: [BoxShadow(color: LauncherColors.secondary.withValues(alpha: 0.32), blurRadius: 12, spreadRadius: -4)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, color: onPrimary, size: 13),
              const SizedBox(width: 5),
              Text('Surprise Me',
                  style: (textTheme.labelSmall ?? const TextStyle()).copyWith(
                    color: onPrimary,
                    fontSize: textTheme.labelSmall?.fontSize ?? 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thinking indicator — sexy dots
class ThinkingIndicator extends StatefulWidget {
  final Color color;
  final String label;
  const ThinkingIndicator({super.key, this.color = const Color(0xFFFF0057), this.label = 'Zero Two is thinking'});
  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator> with TickerProviderStateMixin {
  late final List<AnimationController> ctrls;
  late final List<Animation<double>> anims;
  @override
  void initState() {
    super.initState();
    ctrls = List.generate(3, (i) => AnimationController(vsync: this, duration: const Duration(milliseconds: 520))..repeat(reverse: true));
    anims = ctrls.map((c) => Tween<double>(begin: 0, end: -7).animate(CurvedAnimation(parent: c, curve: Curves.easeInOut))).toList();
    for (int i = 0; i < ctrls.length; i++) {
      Future.delayed(Duration(milliseconds: i * 130), () { if (mounted) ctrls[i].forward(); });
    }
  }

  @override
  void dispose() {
    for (final c in ctrls) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: widget.color.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.label,
                  style: GoogleFonts.outfit(color: widget.color.withValues(alpha: 0.85), fontSize: 12, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              ...List.generate(3, (i) => AnimatedBuilder(
                    animation: anims[i],
                    builder: (_, __) => Transform.translate(
                      offset: Offset(0, anims[i].value),
                      child: Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 2.5), decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color, boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.45), blurRadius: 6)])),
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}
