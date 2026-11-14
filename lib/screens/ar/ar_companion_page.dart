import 'dart:async';

import 'package:anime_waifu/services/ar/ar_compatibility_checker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ArCompanionPage extends StatefulWidget {
  const ArCompanionPage({super.key});

  @override
  State<ArCompanionPage> createState() => _ArCompanionPageState();
}

class _ArCompanionPageState extends State<ArCompanionPage> {
  ArCompatibility _compatibility = ArCompatibility.supported;
  bool _checkedCompatibility = false;

  @override
  void initState() {
    super.initState();
    unawaited(_checkArCapability());
  }

  Future<void> _checkArCapability() async {
    final compat = await ArCompatibilityChecker.check();
    if (!mounted) return;
    setState(() {
      _compatibility = compat;
      _checkedCompatibility = true;
    });
  }

  Future<void> _installArCore() async {
    final playStoreUri = Uri.parse('market://details?id=com.google.ar.core');
    final webUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=com.google.ar.core',
    );
    try {
      if (await canLaunchUrl(playStoreUri)) {
        await launchUrl(playStoreUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) { /* external browser may be unavailable */ }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white70,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'AR COMPANION',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // AR Model Viewer configured for surface plane detection and soft ground shadows
          const ModelViewer(
            src: 'assets/vrm/o2_waifu.vrm',
            alt: 'Zero Two AR companion',
            ar: true,
            arModes: ['scene-viewer', 'webxr', 'quick-look'],
            arPlacement: ArPlacement.floor,
            arScale: ArScale.auto,
            autoRotate: true,
            cameraControls: true,
            backgroundColor: Colors.transparent,
            shadowIntensity: 1.0,
            shadowSoftness: 0.8,
          ),

          // ARCore Missing / Not Installed Banner
          if (_checkedCompatibility &&
              _compatibility == ArCompatibility.notInstalled)
            Positioned(
              top: 16,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.shade900.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade400, width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ARCore Required',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Install Google Play Services for AR to place companion on planes.',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _installArCore,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black26,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Install', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),

          // 3D Fallback Mode Indicator (if device does not support hardware AR)
          if (_checkedCompatibility &&
              _compatibility == ArCompatibility.notSupported)
            Positioned(
              top: 16,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.view_in_ar_rounded,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '3D Preview Mode (Hardware AR not supported on device)',
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Surface plane detection instructions overlay
          Positioned(
            bottom: 32,
            left: 20,
            right: 20,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.view_in_ar_rounded,
                      color: Colors.pinkAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Tap AR to scan a flat plane (floor/table) and place companion',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
