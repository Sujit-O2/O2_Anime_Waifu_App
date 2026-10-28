import 'dart:ui';
import 'package:anime_waifu/services/vrm/vrm_companion_service.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/material.dart';

class VrmCompanionOverlay extends StatefulWidget {
  const VrmCompanionOverlay({super.key});

  @override
  State<VrmCompanionOverlay> createState() => _VrmCompanionOverlayState();
}

class _VrmCompanionOverlayState extends State<VrmCompanionOverlay> {
  Offset _pos = const Offset(20, 120);
  bool _expanded = false;
  bool _loading = false;
  String? _uri;

  Future<void> _ensureLoaded() async {
    if (_uri != null || _loading) return;
    setState(() => _loading = true);
    final uri = await VrmCompanionService.instance.getVrmFileUri();
    if (mounted) setState(() { _uri = uri; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AutonomousCompanionEngine.instance,
      builder: (context, _) {
        // Rebuilds on engine state changes so overlay reacts to companion activity.
        final _ = AutonomousCompanionEngine.instance.state.mode;
        return Positioned(
          left: _pos.dx,
          top: _pos.dy,
          child: GestureDetector(
        onPanUpdate: (d) {
          setState(() {
            _pos = Offset(_pos.dx + d.delta.dx, _pos.dy + d.delta.dy);
          });
        },
        onTap: () {
          setState(() => _expanded = !_expanded);
          if (_expanded) _ensureLoaded();
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_expanded ? 16 : 28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: _expanded ? 220 : 56,
              height: _expanded ? 280 : 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_expanded ? 16 : 28),
                gradient: const LinearGradient(
                  colors: [Color(0x66B57BFF), Color(0x331A1025)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0x66B57BFF)),
                boxShadow: const [BoxShadow(color: Color(0x44B57BFF), blurRadius: 16)],
              ),
              child: _expanded
                  ? (_loading
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFFB57BFF)))
                      : (_uri == null
                          ? const Center(child: Text('VRM unavailable', style: TextStyle(color: Colors.white70, fontSize: 11)))
                          : Center(child: Text('VRM ready\n${_uri!.split('/').last}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)))))
                  : const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 26),
            ),
          ),
        ),
      ),
    );
      },
    );
  }
}