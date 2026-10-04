/// AL27 — Secure text entry with autofill hints.
///
/// [SecureAppTextField] is the single text input for credentials, API keys,
/// and secrets: `obscureText` with a visibility toggle, platform autofill
/// hints for password managers, autocorrect/autocapitalize disabled, and a
/// clear (X) affordance. Wraps input in [Semantics] (AL14).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Secure text input with autofill-hint + visibility toggle (AL27).
class SecureAppTextField extends StatefulWidget {
  /// Controller for the field.
  final TextEditingController controller;

  /// Visible label (also the screen-reader label, AL14).
  final String label;

  /// Hint shown inside the field.
  final String? hint;

  /// Platform autofill hints, e.g. `[AutofillHints.password]`.
  final Iterable<String>? autofillHints;

  /// Whether the text starts obscured. Defaults to true.
  final bool obscureInitially;

  /// Optional external focus node (AL13). Created internally when null.
  final FocusNode? focusNode;

  /// Called on every change (already sanitized for control chars, AL17).
  final ValueChanged<String>? onChanged;

  /// Submitted action (e.g. login).
  final VoidCallback? onSubmitted;

  const SecureAppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.autofillHints = const [AutofillHints.password],
    this.obscureInitially = true,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<SecureAppTextField> createState() => _SecureAppTextFieldState();
}

class _SecureAppTextFieldState extends State<SecureAppTextField> {
  late bool _obscured = widget.obscureInitially;
  FocusNode? _ownedNode;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _ownedNode?.dispose();
    _ownedNode = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        focusNode: _node,
        obscureText: _obscured,
        enableSuggestions: false,
        autocorrect: false,
        autofillHints: widget.autofillHints,
        keyboardType: TextInputType.visiblePassword,
        inputFormatters: <TextInputFormatter>[
          // AL17: drop control characters at the input boundary.
          FilteringTextInputFormatter.deny(
            RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F]'),
          ),
        ],
        onChanged: widget.onChanged,
        onSubmitted: (_) => widget.onSubmitted?.call(),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.controller.text.isNotEmpty)
                IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    widget.controller.clear();
                    widget.onChanged?.call('');
                    setState(() {});
                  },
                ),
              IconButton(
                tooltip: _obscured ? 'Show' : 'Hide',
                icon: Icon(_obscured ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscured = !_obscured),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
