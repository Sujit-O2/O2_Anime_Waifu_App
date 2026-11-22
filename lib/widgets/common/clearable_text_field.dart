/// AM7 — Text field with a clear (X) button.
///
/// Shows a trailing X whenever the controller is non-empty; tapping clears
/// the text and notifies [onCleared] / [onChanged] with ''.
library;

import 'package:anime_waifu/core/theme/o2_design_system.dart';
import 'package:flutter/material.dart';

class ClearableTextField extends StatefulWidget {
  final TextEditingController controller;
  final String? hintText;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;
  final TextInputAction textInputAction;

  const ClearableTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.style,
    this.hintStyle,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.textInputAction = TextInputAction.search,
  });

  @override
  State<ClearableTextField> createState() => _ClearableTextFieldState();
}

class _ClearableTextFieldState extends State<ClearableTextField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _clear() {
    widget.controller.clear();
    widget.onChanged?.call('');
    widget.onCleared?.call();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction,
      style: widget.style,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: widget.hintStyle,
        border: InputBorder.none,
        isDense: true,
        suffixIcon: widget.controller.text.isEmpty
            ? null
            : Semantics(
                button: true,
                label: 'Clear search text',
                child: IconButton(
                  icon: const Icon(Icons.clear_rounded, size: O2Dimensions.iconMd),
                  onPressed: _clear,
                ),
              ),
      ),
    );
  }
}
