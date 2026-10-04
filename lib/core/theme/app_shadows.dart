/// AL45 — Standardized shadow configurations.
///
/// All elevation/glow shadows come from [AppShadows] so depth stays
/// consistent across themes. Shadows are theme-aware inputs (callers pass
/// the base color, usually `scheme.shadow` or a persona accent) rather than
/// hardcoded black opacities (AL35).
library;

import 'package:flutter/material.dart';

/// Reusable shadow presets (AL45).
abstract final class AppShadows {
  /// Soft card lift: 8dp blur, 12% base alpha.
  static List<BoxShadow> card(Color base) => <BoxShadow>[
        BoxShadow(
          color: base.withValues(alpha: 0.12),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  /// Dialog / sheet elevation: layered 16dp + 4dp shadows.
  static List<BoxShadow> dialog(Color base) => <BoxShadow>[
        BoxShadow(
          color: base.withValues(alpha: 0.16),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: base.withValues(alpha: 0.08),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  /// Persona glow ring for avatars / orbs.
  static List<BoxShadow> glow(Color accent, {double alpha = 0.45}) =>
      <BoxShadow>[
        BoxShadow(
          color: accent.withValues(alpha: alpha),
          blurRadius: 18,
          spreadRadius: 2,
        ),
      ];

  /// Subtle top highlight for frosted-glass surfaces.
  static List<BoxShadow> glass(Color base) => <BoxShadow>[
        BoxShadow(
          color: base.withValues(alpha: 0.10),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  /// Pressed/inset look (small, tight shadow).
  static List<BoxShadow> pressed(Color base) => <BoxShadow>[
        BoxShadow(
          color: base.withValues(alpha: 0.18),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
}
