/// Y4 — Shared tag chip for educational screens.
///
/// Extracted from `DebateCriticalThinkingPage._Tag` so debate, language, and
/// skill screens share one visual instead of private duplicates.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTag extends StatelessWidget {
  final String label;
  const AppTag(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 11,
          color: cs.onSurface.withValues(alpha: 180 / 255.0),
        ),
      ),
    );
  }
}
