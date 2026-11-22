/// AL45 — Compatibility facade for legacy [AppShadows] callers.
///
/// All elevation/glow shadows now come from `O2Elevation` so depth stays
/// consistent across themes. Shadows remain theme-aware inputs (callers pass
/// the base color, usually `scheme.shadow` or a persona accent) rather than
/// hardcoded black opacities (AL35).
library;

import 'package:flutter/material.dart';
import 'package:anime_waifu/core/theme/o2_design_system.dart';

/// Reusable shadow presets (AL45) delegating to [O2Elevation].
abstract final class AppShadows {
  static List<BoxShadow> card(Color base, {double blur = 18}) =>
      O2Elevation.card(base);

  static List<BoxShadow> elevated(Color base, {double blur = 30}) =>
      O2Elevation.elevated(base);

  static List<BoxShadow> dialog(Color base) => O2Elevation.overlay(base);

  static List<BoxShadow> glow(Color accent, {double alpha = 0.45}) =>
      O2Elevation.activeGlow(accent, alpha: alpha);

  static List<BoxShadow> glass(Color base) => O2Elevation.glass(base);

  static List<BoxShadow> pressed(Color base) => O2Elevation.subtle(base);
}
