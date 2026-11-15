import 'dart:async';

import 'package:anime_waifu/core/providers/vrm_overlay_settings.dart';
import 'package:anime_waifu/widgets/live2d/live2d_companion_overlay.dart';
import 'package:flutter/material.dart';

/// Companion Overlay Host
///
/// The 2D Live2D companion (HotNUN by default) is the only shipped avatar.
/// The persisted Live2D model and voice preferences are loaded before the
/// first overlay is built. Dispatches system back events via [handleBack].
class UnifiedCompanionOverlay extends StatefulWidget {
  const UnifiedCompanionOverlay({super.key});

  /// Consumes back press if the companion overlay is open full-screen.
  static bool handleBack() => Live2DCompanionOverlay.handleBack();

  @override
  State<UnifiedCompanionOverlay> createState() =>
      _UnifiedCompanionOverlayState();
}

class _UnifiedCompanionOverlayState extends State<UnifiedCompanionOverlay> {
  @override
  void initState() {
    super.initState();
    unawaited(VrmOverlaySettings.instance.loadPersistedSettings());
  }

  @override
  Widget build(BuildContext context) {
    return const Live2DCompanionOverlay();
  }
}
