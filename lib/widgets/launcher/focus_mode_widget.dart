import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/smart_features/focus_mode_service.dart';

/// FocusModeWidget — DND toggle with animated transitions and app-blocking visualization.
///
/// Premium glass card with animated toggle ring, blocked apps list, and session timer.
class FocusModeWidget extends StatefulWidget {
  const FocusModeWidget({super.key});

  @override
  State<FocusModeWidget> createState() => _FocusModeWidgetState();
}

class _FocusModeWidgetState extends State<FocusModeWidget>
    with TickerProviderStateMixin {
  late final AnimationController _toggleController;
  late final AnimationController _pulseController;
  bool _isFocusMode = false;
  Timer? _sessionTimer;
  int _sessionMinutes = 0;

  static const _blockedApps = [
    ('Instagram', Icons.camera_alt_rounded, Color(0xFFE11D48)),
    ('TikTok', Icons.music_note_rounded, Color(0xFF06B6D4)),
    ('Twitter', Icons.close_rounded, Color(0xFF3B82F6)),
    ('YouTube', Icons.play_arrow_rounded, Color(0xFFEF4444)),
  ];

  @override
  void initState() {
    super.initState();
    _toggleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _toggleController.dispose();
    _pulseController.dispose();
    _sessionTimer?.cancel();
    super.dispose();
  }

  void _toggleFocusMode() async {
    HapticFeedback.mediumImpact();

    if (_isFocusMode) {
      await FocusModeService.instance.endFocusSession();
      _toggleController.reverse();
      _stopSessionTimer();
    } else {
      await FocusModeService.instance.startFocusSession(
        goal: 'Focus Session',
        duration: Duration(minutes: _plannedMinutes),
      );
      _toggleController.forward();
      _startSessionTimer();
    }

    if (mounted) {
      setState(() => _isFocusMode = !_isFocusMode);
    }
  }

  void _startSessionTimer() {
    _sessionMinutes = 0;
    _sessionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _sessionMinutes++);
    });
  }

  void _stopSessionTimer() {
    _sessionTimer?.cancel();
    _sessionMinutes = 0;
  }

  int get _plannedMinutes => 25;

  String get _sessionDisplay {
    final h = _sessionMinutes ~/ 60;
    final m = _sessionMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _isFocusMode
                ? const Color(0xFFF59E0B).withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isFocusMode
              ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.06),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _isFocusMode
                ? const Color(0xFFF59E0B).withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.02),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _isFocusMode
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  _isFocusMode
                      ? Icons.do_not_disturb_on_rounded
                      : Icons.center_focus_strong_rounded,
                  color: _isFocusMode
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.4),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'FOCUS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              // Animated toggle
              GestureDetector(
                onTap: _toggleFocusMode,
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _toggleController,
                    _pulseController,
                  ]),
                  builder: (context, _) {
                    final t = _toggleController.value;
                    final pulse = _pulseController.value;
                    final accent = Color.lerp(
                      Colors.white.withValues(alpha: 0.3),
                      const Color(0xFFF59E0B),
                      t,
                    )!;

                    return Container(
                      width: 44,
                      height: 24,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.3),
                          width: 0.8,
                        ),
                        boxShadow: _isFocusMode
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.15 + pulse * 0.1),
                                  blurRadius: 8,
                                  spreadRadius: -2,
                                ),
                              ]
                            : null,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Animated thumb
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            left: t > 0.5 ? 22 : 2,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color.lerp(
                                      Colors.white.withValues(alpha: 0.4),
                                      const Color(0xFFF59E0B),
                                      t,
                                    )!,
                                    Color.lerp(
                                      Colors.white.withValues(alpha: 0.2),
                                      const Color(0xFFFF8C00),
                                      t,
                                    )!,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.3),
                                    blurRadius: 6,
                                    spreadRadius: -1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Session timer (when active)
          if (_isFocusMode && _sessionMinutes > 0) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFF59E0B),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _sessionDisplay,
                      style: GoogleFonts.orbitron(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'focused',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Blocked apps grid
          if (_isFocusMode)
            Text(
              'BLOCKED APPS',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _blockedApps.map((app) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _isFocusMode
                          ? app.$3.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _isFocusMode
                            ? app.$3.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.06),
                        width: 0.5,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          app.$2,
                          color: _isFocusMode
                              ? app.$3.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.25),
                          size: 16,
                        ),
                        if (_isFocusMode)
                          // Block slash
                          Container(
                            width: 22,
                            height: 1.5,
                            transform: Matrix4.identity()..rotateZ(-0.785),
                            color: app.$3.withValues(alpha: 0.6),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.$1.length > 8 ? '${app.$1.substring(0, 8)}…' : app.$1,
                    style: GoogleFonts.outfit(
                      color: _isFocusMode
                          ? app.$3.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.25),
                      fontSize: 8,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
