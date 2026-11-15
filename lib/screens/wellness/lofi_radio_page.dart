import 'dart:async';
import 'dart:math' as math;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/audio_voice/audio_ducking_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';

/// FEAT-VOX-002 — Lo-Fi Anime Study Radio.
///
/// Loops the bundled [assets/sounds/background_music.ogg] track with a
/// spinning animated vinyl, a fake-but-lively equalizer, a volume slider,
/// and a simple "time on air" study-session readout. Playback is paused
/// when the page is disposed so the music never leaks past the screen.
class LofiRadioPage extends StatefulWidget {
  const LofiRadioPage({super.key});

  @override
  State<LofiRadioPage> createState() => _LofiRadioPageState();
}

class _LofiRadioPageState extends State<LofiRadioPage>
    with TickerProviderStateMixin {
  static const String _trackAsset = 'assets/sounds/background_music.ogg';

  final AudioPlayer _player = AudioPlayer();
  late final AnimationController _vinylCtrl;

  bool _playing = false;
  bool _ready = false;
  double _volume = 0.7;
  Duration _elapsed = Duration.zero;
  Timer? _elapsedTicker;

  /// 5 equalizer bars driven by one controller at staggered phases so the
  /// cheap visual stays smooth without a stream of amplitude data.
  static const int _barCount = 5;

  @override
  void initState() {
    super.initState();
    _vinylCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    // FEAT-VOX-007: duck under waifu TTS while this page is alive.
    AudioDuckingService.instance.registerJustAudio(_player, label: 'lofi-radio');
    AudioDuckingService.instance.attachVoiceHooks();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      await _player.setLoopMode(LoopMode.one);
      await _player.setAsset(_trackAsset);
      await _player.setVolume(_volume);
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (e, st) {
      AppLogger.warn('LofiRadio', 'asset load failed: $e', e, st);
    }
  }

  Future<void> _toggle() async {
    if (!_ready) return;
    try {
      if (_playing) {
        await _player.pause();
        _vinylCtrl.stop();
        _elapsedTicker?.cancel();
        if (mounted) setState(() => _playing = false);
      } else {
        await _player.play();
        _vinylCtrl.repeat();
        _elapsedTicker?.cancel();
        _elapsedTicker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
        });
        if (mounted) setState(() => _playing = true);
      }
    } catch (e, st) {
      AppLogger.warn('LofiRadio', 'toggle failed: $e', e, st);
    }
  }

  Future<void> _onVolume(double value) async {
    setState(() => _volume = value);
    try {
      await _player.setVolume(value);
    } catch (e, st) {
      AppLogger.debug('LofiRadio', 'volume failed: $e', e, st);
    }
  }

  @override
  void dispose() {
    _elapsedTicker?.cancel();
    _vinylCtrl.dispose();
    AudioDuckingService.instance.unregisterJustAudio(_player);
    AudioDuckingService.instance.detachVoiceHooks();
    unawaited(_player.stop());
    unawaited(_player.dispose());
    super.dispose();
  }

  String get _elapsedStr {
    final m = _elapsed.inMinutes;
    final s = _elapsed.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Semantics(
                        button: true,
                        excludeSemantics: true,
                        label: 'Back',
                        onTap: () => Navigator.pop(context),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: tokens.panel,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: tokens.outline),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: tokens.textMuted,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            '🎧 Lo-Fi Study Radio',
                            style: GoogleFonts.outfit(
                              color: tokens.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Chill beats for focus & study',
                          style: GoogleFonts.outfit(
                            color: tokens.textSoft,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: (_playing ? scheme.primary : tokens.panel)
                          .withValues(alpha: _playing ? 0.2 : 1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tokens.outline),
                    ),
                    child: Text(
                      _playing ? 'ON AIR' : 'IDLE',
                      style: GoogleFonts.outfit(
                        color: _playing ? scheme.primary : tokens.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Vinyl ───────────────────────────────────────────────
              Center(
                child: AnimatedBuilder(
                  animation: _vinylCtrl,
                  builder: (_, _) => Transform.rotate(
                    angle: _vinylCtrl.value * 2 * math.pi,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.panelElevated,
                        border: Border.all(
                          color: tokens.outlineStrong,
                          width: 4,
                        ),
                        boxShadow: _playing
                            ? [
                                BoxShadow(
                                  color: scheme.primary
                                      .withValues(alpha: 0.35),
                                  blurRadius: 36,
                                  spreadRadius: 4,
                                ),
                              ]
                            : null,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Grooves.
                          for (final d in [168, 132, 96])
                            Container(
                              width: d.toDouble(),
                              height: d.toDouble(),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: tokens.outline
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                          // Label + spindle.
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [scheme.primary, scheme.secondary],
                              ),
                            ),
                            child: const Icon(
                              Icons.music_note_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Equalizer ───────────────────────────────────────────
              SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (int i = 0; i < _barCount; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _EqualizerBar(
                        index: i,
                        active: _playing,
                        color: i.isEven ? scheme.primary : scheme.secondary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Study timer readout ─────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: tokens.panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.outline),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '⏱️ Time on air',
                      style: GoogleFonts.outfit(
                        color: tokens.textSoft,
                        fontSize: 13,
                      ),
                    ),
                    Semantics(
                      label: 'Study session time on air',
                      value: _elapsedStr,
                      excludeSemantics: true,
                      child: Text(
                        _elapsedStr,
                        style: GoogleFonts.outfit(
                          color: tokens.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Play / pause ────────────────────────────────────────
              Semantics(
                button: true,
                label: _playing ? 'Pause radio' : 'Play radio',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _ready ? _toggle : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.secondary],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.45),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Center(
                      child: _ready
                          ? Icon(
                              _playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: scheme.onPrimary,
                              size: 30,
                            )
                          : const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Volume ──────────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    _volume == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: tokens.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      label: 'Volume',
                      value: '${(_volume * 100).round()}%',
                      child: Slider(
                        value: _volume,
                        min: 0,
                        max: 1,
                        activeColor: scheme.primary,
                        inactiveColor: tokens.outline,
                        onChanged: _ready ? _onVolume : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One bar of the decorative equalizer. Bounces on its own
/// [AnimationController] while [active]; collapses to a resting stub
/// when playback is paused.
class _EqualizerBar extends StatefulWidget {
  const _EqualizerBar({
    required this.index,
    required this.active,
    required this.color,
  });

  final int index;
  final bool active;
  final Color color;

  @override
  State<_EqualizerBar> createState() => _EqualizerBarState();
}

class _EqualizerBarState extends State<_EqualizerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 550 + widget.index * 140),
    );
    if (widget.active) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_EqualizerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final double t = widget.active ? _ctrl.value : 0.08;
        final double height = 6 + 42 * t;
        return Container(
          width: 12,
          height: height,
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: widget.active ? 0.9 : 0.35),
            borderRadius: BorderRadius.circular(6),
          ),
        );
      },
    );
  }
}
