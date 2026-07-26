// ignore_for_file: deprecated_member_use
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// ═══════════════════════════════════════════════════════════════════════════════════
/// PREMIUM CHAT INPUT BAR — v15.02
/// Glassmorphism design with frosted blur, neon glow border, morphing button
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
  late AnimationController _sendMorphCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _chipCtrl;
  late AnimationController _glowCtrl;

  late Animation<double> _sendMorph;
  late Animation<double> _chipSlide;

  bool _hasText = false;
  bool _showChips = false;
  final List<double> _waveBars = List.generate(16, (_) => 0.2);
  final _random = math.Random();

  @override
  void initState() {
    super.initState();

    _sendMorphCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _waveCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100))
      ..addListener(_updateWave);
    _chipCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _glowCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2));
    // Only start glow when listening — started in didUpdateWidget

    _sendMorph =
        CurvedAnimation(parent: _sendMorphCtrl, curve: Curves.easeInOut);
    _chipSlide =
        CurvedAnimation(parent: _chipCtrl, curve: Curves.easeOutBack);

    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
    if (_hasText) {
      _sendMorphCtrl.value = 1;
    }

    if (widget.smartReplies.isNotEmpty || widget.onSurpriseMe != null) {
      _showChips = true;
      _chipCtrl.forward();
    }
  }

  void _onTextChanged() {
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
      if (hasText) {
        _sendMorphCtrl.forward();
        HapticFeedback.selectionClick();
      } else {
        _sendMorphCtrl.reverse();
      }
    }
  }

  void _updateWave() {
    if (!widget.isListening) return;
    for (int i = 0; i < _waveBars.length; i++) {
      final target = 0.1 + _random.nextDouble() * 0.9;
      _waveBars[i] += (target - _waveBars[i]) * 0.3;
    }
  }

  @override
  void didUpdateWidget(PremiumChatInputBar old) {
    super.didUpdateWidget(old);

    if (widget.controller != old.controller) {
      old.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
      _onTextChanged();
    }

    if (widget.isListening && !old.isListening) {
      _waveCtrl.repeat();
      _glowCtrl.repeat(reverse: true);
    } else if (!widget.isListening && old.isListening) {
      _waveCtrl.stop();
      _glowCtrl.stop();
      for (int i = 0; i < _waveBars.length; i++) _waveBars[i] = 0.2;
    }

    final hasReplies =
        widget.smartReplies.isNotEmpty || widget.onSurpriseMe != null;
    final hadReplies =
        old.smartReplies.isNotEmpty || old.onSurpriseMe != null;

    if (hasReplies && !hadReplies) {
      _showChips = true;
      _chipCtrl.forward(from: 0);
    } else if (!hasReplies && hadReplies) {
      _chipCtrl.reverse().then((_) { if (mounted) setState(() => _showChips = false); });
    } else if (widget.smartReplies != old.smartReplies && hasReplies) {
      _chipCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _sendMorphCtrl.dispose();
    _waveCtrl.dispose();
    _chipCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  void _handleSend() {
    if (widget.isThinking) return;
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (!hasText) return;
    HapticFeedback.mediumImpact();
    widget.onSend();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_showChips) _buildChips(accent),
          _buildGlassBar(accent),
        ],
      ),
    );
  }

  Widget _buildGlassBar(Color accent) {
    final glowOpacity = widget.isListening ? 0.4 : (_hasText ? 0.35 : 0.15);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: widget.isListening
                ? accent.withValues(alpha: glowOpacity * 0.6)
                : accent.withValues(alpha: glowOpacity * 0.3),
            blurRadius: widget.isListening ? 20 : 14,
            spreadRadius: widget.isListening ? -2 : -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: widget.isListening
                  ? accent.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.06),
              border: Border.all(
                color: widget.isListening
                    ? accent.withValues(alpha: 0.7)
                    : _hasText
                        ? accent.withValues(alpha: 0.4)
                        : Colors.white.withValues(alpha: 0.1),
                width: widget.isListening ? 1.8 : 1.2,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(width: 4),
                if (widget.onImagePick != null) _buildImageButton(accent),
                _buildEmojiButton(accent),
                Expanded(
                  child: widget.isListening
                      ? _buildWaveform(accent)
                      : _buildTextField(),
                ),
                _buildActionButton(accent),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageButton(Color accent) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onImagePick!();
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Align(
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.hasImage
                  ? accent.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.06),
              border: Border.all(
                color: widget.hasImage
                    ? accent.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            child: Icon(
              widget.hasImage
                  ? Icons.image_rounded
                  : Icons.add_photo_alternate_outlined,
              color: widget.hasImage
                  ? accent
                  : Colors.white.withValues(alpha: 0.5),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiButton(Color accent) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        final text = widget.controller.text;
        final cursorPos = widget.controller.selection.baseOffset;
        final newText = cursorPos >= 0
            ? '${text.substring(0, cursorPos)}💖${text.substring(cursorPos)}'
            : '$text💖';
        widget.controller.text = newText;
        widget.controller.selection = TextSelection.fromPosition(
          TextPosition(offset: cursorPos >= 0 ? cursorPos + 1 : newText.length),
        );
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Align(
          alignment: Alignment.center,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: const Center(
              child: Text('💖', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }

Widget _buildTextField() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.black.withValues(alpha: 0.2),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        maxLines: 5,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        style: GoogleFonts.outfit(
          fontSize: 15,
          height: 1.4,
          color: Colors.white.withValues(alpha: 0.95),
          fontWeight: FontWeight.w400,
        ),
        cursorColor: widget.accentColor ?? const Color(0xFFFF0057),
        cursorWidth: 2,
        cursorRadius: const Radius.circular(4),
        decoration: InputDecoration(
          hintText: widget.isThinking
              ? 'Zero Two is thinking...'
              : 'Type a message...',
          hintStyle: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.25),
            fontSize: 14,
            fontStyle: widget.isThinking ? FontStyle.italic : FontStyle.normal,
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildWaveform(Color accent) {
    return SizedBox(
      height: 48,
      child: AnimatedBuilder(
        animation: _waveCtrl,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(_waveBars.length, (i) {
              final height = 6 + _waveBars[i] * 30;
              final isCenter = (i - _waveBars.length ~/ 2).abs() < 3;
              final color = isCenter
                  ? accent
                  : accent.withValues(alpha: 0.5 + _waveBars[i] * 0.3);
              return Container(
                width: 3,
                height: height,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: color,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(Color accent) {
    return AnimatedBuilder(
      animation: _sendMorph,
      builder: (_, __) {
        final isSend = _hasText || _sendMorph.value > 0.5;
        final isDisabled = widget.isThinking;
        return GestureDetector(
          key: const ValueKey('chat_input_action_button'),
          behavior: HitTestBehavior.opaque,
          onTap: isDisabled
              ? null
              : () {
                  HapticFeedback.heavyImpact();
                  if (_hasText || isSend) {
                    _handleSend();
                  } else {
                    widget.onMicTap();
                  }
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDisabled
                      ? [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.1)]
                      : widget.isListening
                          ? [accent, const Color(0xFF6C00FF)]
                          : isSend
                              ? [accent, const Color(0xFFFF6B9D)]
                              : [
                                  Colors.white.withValues(alpha: 0.12),
                                  Colors.white.withValues(alpha: 0.06),
                                ],
                ),
                border: Border.all(
                  color: (isSend || widget.isListening) && !isDisabled
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.15),
                  width: 1,
                ),
                boxShadow: (isSend || widget.isListening) && !isDisabled
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.5),
                          blurRadius: 14,
                          spreadRadius: -2,
                        ),
                      ]
                    : [],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: widget.isListening
                    ? const Icon(Icons.stop_rounded,
                        key: ValueKey('stop'),
                        color: Colors.white,
                        size: 20)
                    : isSend
                        ? const Icon(Icons.send_rounded,
                            key: ValueKey('send'),
                            color: Colors.white,
                            size: 18)
                        : Icon(Icons.mic_rounded,
                            key: const ValueKey('mic'),
                            color: Colors.white.withValues(alpha: isDisabled ? 0.3 : 0.6),
                            size: 20),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChips(Color accent) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(_chipSlide),
      child: FadeTransition(
        opacity: _chipSlide,
        child: SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            children: [
              if (widget.onSurpriseMe != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _SurpriseChip(onPressed: widget.onSurpriseMe!),
                ),
              ...widget.smartReplies.map((reply) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onSmartReply?.call(reply);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: accent.withValues(alpha: 0.15),
                          border: Border.all(
                              color: accent.withValues(alpha: 0.35),
                              width: 1),
                        ),
                        child: Text(
                          reply,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w600,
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

// ─── Surprise Chip ────────────────────────────────────────────────────────────
class _SurpriseChip extends StatefulWidget {
  final VoidCallback onPressed;
  const _SurpriseChip({required this.onPressed});

  @override
  State<_SurpriseChip> createState() => _SurpriseChipState();
}

class _SurpriseChipState extends State<_SurpriseChip> {
  @override
  Widget build(BuildContext context) {
    const p1 = Color(0xFFBB52FF);
    const p2 = Color(0xFFFF4FA8);
    return GestureDetector(
      onTap: widget.onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [p1, p2]),
          boxShadow: [
            BoxShadow(
              color: p1.withValues(alpha: 0.3),
              blurRadius: 8,
              spreadRadius: 0,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 13),
            SizedBox(width: 5),
            Text(
              'Surprise Me',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Thinking Indicator ───────────────────────────────────────────────────────
class ThinkingIndicator extends StatefulWidget {
  final Color color;
  final String label;

  const ThinkingIndicator({
    super.key,
    this.color = const Color(0xFFFF0057),
    this.label = 'Zero Two is thinking',
  });

  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator>
    with TickerProviderStateMixin {
  final List<AnimationController> _ctrls = [];
  final List<Animation<double>> _anims = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      final ctrl = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 600))
        ..repeat(reverse: true);
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) ctrl.forward();
      });
      _ctrls.add(ctrl);
      _anims.add(Tween<double>(begin: 0, end: -6).animate(
          CurvedAnimation(parent: ctrl, curve: Curves.easeInOut)));
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            color: widget.color.withValues(alpha: 0.7),
            fontSize: 12,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(width: 6),
        ...List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _anims[i],
            builder: (_, __) => Transform.translate(
              offset: Offset(0, _anims[i].value),
              child: Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
