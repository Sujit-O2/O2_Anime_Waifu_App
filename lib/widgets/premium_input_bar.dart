
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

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

class _PremiumChatInputBarState extends State<PremiumChatInputBar> {
  bool _hasText = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onText);
    widget.focusNode?.addListener(_onFocus);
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
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      _onText();
    }
    if (widget.focusNode != old.focusNode) {
      old.focusNode?.removeListener(_onFocus);
      widget.focusNode?.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    widget.focusNode?.removeListener(_onFocus);
    super.dispose();
  }

  void _send() {
    if (!_hasText) return;
    HapticFeedback.mediumImpact();
    widget.onSend();
  }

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
    
    final showChips = widget.smartReplies.isNotEmpty || widget.onSurpriseMe != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(isNarrow ? 8 : 12, 4, isNarrow ? 8 : 12, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showChips) _buildChips(accent),
          if (showChips) const SizedBox(height: 8),
          _buildInputContainer(accent, isNarrow),
        ],
      ),
    );
  }

  Widget _buildInputContainer(Color accent, bool isNarrow) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(horizontal: isNarrow ? 6 : 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.isListening
                  ? [accent.withValues(alpha: 0.12), accent.withValues(alpha: 0.04)]
                  : [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.03)],
            ),
            border: Border.all(
              color: widget.isListening 
                  ? accent.withValues(alpha: 0.7) 
                  : (_isFocused ? accent.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.08)), 
              width: widget.isListening ? 1.5 : 1.0,
            ),
            boxShadow: (_isFocused || widget.isListening) ? [
              BoxShadow(
                color: accent.withValues(alpha: widget.isListening ? 0.3 : 0.15),
                blurRadius: widget.isListening ? 24 : 16,
                spreadRadius: -2,
                offset: const Offset(0, 4),
              )
            ] : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (widget.onImagePick != null) 
                _circleIcon(
                  size: 48,
                  bg: widget.hasImage ? accent.withValues(alpha: 0.2) : Colors.transparent,
                  border: widget.hasImage ? accent.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.1),
                  icon: widget.hasImage ? Icons.image_rounded : Icons.add_rounded,
                  iconColor: widget.hasImage ? accent : Colors.white.withValues(alpha: 0.7),
                  onTap: () { HapticFeedback.selectionClick(); widget.onImagePick!(); },
                ),
              if (widget.onImagePick != null)
                SizedBox(width: isNarrow ? 4 : 8),
                
              if (!isNarrow || !widget.isListening)
                _circleIcon(
                  size: 48,
                  bg: Colors.transparent,
                  border: Colors.white.withValues(alpha: 0.1),
                  child: const Text('💖', style: TextStyle(fontSize: 16)),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _insertEmoji('💖');
                  },
                ),
              if (!isNarrow || !widget.isListening)
                SizedBox(width: isNarrow ? 4 : 8),

              Expanded(
                child: widget.isListening 
                    ? _buildListeningIndicator(accent) 
                    : _buildTextField(accent),
              ),
              
              SizedBox(width: isNarrow ? 4 : 8),
              
              _buildActionButton(accent),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(Color accent) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48, maxHeight: 120),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isFocused ? accent.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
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
          hintText: widget.isThinking ? '${WaifuProfiles.current.name} is thinking…' : 'Message ${WaifuProfiles.current.name}…',
          hintStyle: (textTheme.bodySmall ?? GoogleFonts.outfit()).copyWith(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 14.5,
            fontStyle: widget.isThinking ? FontStyle.italic : FontStyle.normal,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildListeningIndicator(Color accent) {
    return Container(
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.2), blurRadius: 12, spreadRadius: -2)
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.graphic_eq_rounded, color: accent, size: 18),
          const SizedBox(width: 8),
          Text(
            'Listening...',
            style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(Color accent) {
    final bool showSend = _hasText && !widget.isListening;
    return GestureDetector(
      key: const ValueKey('chat_input_action_button'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.mediumImpact();
        if (widget.isListening) {
          widget.onMicTap();
        } else if (_hasText) {
          _send();
        } else {
          widget.onMicTap();
        }
      },
      // Massive hitbox wrap to combat Android Edge Swipe zones
      child: Padding(
        padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.isListening 
                  ? [accent, LauncherColors.secondary]
                  : showSend 
                      ? [accent, LauncherColors.accentSoft]
                      : [Colors.white.withValues(alpha: 0.1), Colors.white.withValues(alpha: 0.04)],
            ),
            border: Border.all(
              color: (showSend || widget.isListening) ? Colors.transparent : Colors.white.withValues(alpha: 0.15),
              width: 1,
            ),
            boxShadow: (showSend || widget.isListening)
                ? [BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: -2, offset: const Offset(0, 4))]
                : null,
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: child,
              ),
              child: widget.isListening
                  ? const Icon(Icons.stop_rounded, key: ValueKey('stop'), color: Colors.white, size: 22)
                  : showSend
                      ? const Icon(Icons.arrow_upward_rounded, key: ValueKey('send'), color: Colors.white, size: 20)
                      : Icon(Icons.mic_rounded, key: const ValueKey('mic'), color: Colors.white.withValues(alpha: 0.8), size: 22),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleIcon({
    required double size,
    Color? bg,
    Color? border,
    IconData? icon,
    Color? iconColor,
    Widget? child,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: border != null ? Border.all(color: border, width: 1) : null,
        ),
        child: Center(
          child: child ?? Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );
  }

  Widget _buildChips(Color accent) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          if (widget.onSurpriseMe != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: widget.onSurpriseMe,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(colors: [LauncherColors.secondary, LauncherColors.accent]),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Surprise Me', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ...widget.smartReplies.map((r) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onSmartReply?.call(r);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: accent.withValues(alpha: 0.15),
                  border: Border.all(color: accent.withValues(alpha: 0.3)),
                ),
                child: Text(
                  r,
                  style: (textTheme.labelMedium ?? GoogleFonts.outfit()).copyWith(
                    fontSize: 12.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          )),
        ],
      ),
    );
  }
}
