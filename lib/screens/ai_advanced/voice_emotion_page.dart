import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'dart:async' show unawaited;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class VoiceEmotionPage extends StatefulWidget {
  const VoiceEmotionPage({super.key});
  @override
  State<VoiceEmotionPage> createState() => _VoiceEmotionPageState();
}

class _VoiceEmotionPageState extends State<VoiceEmotionPage>
    with SingleTickerProviderStateMixin {
  final _service = VoiceEmotionService.instance;
  final AudioRecorder _recorder = AudioRecorder();
  late AnimationController _pulseCtrl;
  EmotionType _emotion = EmotionType.neutral;
  double _pitch = 0.0;
  double _tempo = 0.0;
  double _volume = 0.0;
  bool _listening = false;
  bool _hasReading = false;
  String _error = '';
  List<EmotionType> _history = [];

  /// RMS level below which the captured clip is treated as unusable (no voice).
  /// Used for the honest "signal too weak" indicator instead of a fake
  /// confidence percentage.
  static const double _weakSignalRms = 0.02;

  /// Length of the clip fed to [VoiceEmotionService.analyzeEmotion]. The
  /// classifier needs enough samples for pitch autocorrelation, and long enough
  /// for the syllable-peak tempo estimate.
  static const Duration _captureWindow = Duration(seconds: 3);
  static const int _captureSampleRate = 16000;
  static const int _captureChannels = 1;

  static const _emotionColors = {
    EmotionType.happy: AppPalette.cFF4CAF50,
    EmotionType.sad: AppPalette.cFF2196F3,
    EmotionType.angry: AppPalette.cFFF44336,
    EmotionType.stressed: AppPalette.cFFFF9800,
    EmotionType.excited: AppPalette.cFFFFD700,
    EmotionType.calm: AppPalette.cFF9C27B0,
    EmotionType.neutral: AppPalette.cFF607D8B,
  };

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    unawaited(_releaseRecorder());
    super.dispose();
  }

  /// Releases the recorder even if the page is popped mid-capture.
  Future<void> _releaseRecorder() async {
    try {
      await _recorder.dispose();
    } catch (e, st) {
      AppLogger.warn('VoiceEmotion', 'recorder release failed', e, st);
    }
  }

  /// Records a short clip and hands the raw PCM to
  /// [VoiceEmotionService.analyzeEmotion] (P13).
  ///
  /// The previous implementation invented the emotion from
  /// `DateTime.now().millisecond` and reported a fabricated "confidence"
  /// percentage. Every number now comes from the measured audio; when a reading
  /// cannot be trusted (permission denied, no mic, clip too short/too quiet) the
  /// page says so instead of inventing one.
  Future<void> _analyze() async {
    if (_listening) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _listening = true;
      _error = '';
    });

    String? path;
    try {
      if (!await _recorder.hasPermission()) {
        _fail('Microphone permission is off, so nothing can be measured.');
        return;
      }
      final dir = await getTemporaryDirectory();
      path =
          '${dir.path}${Platform.pathSeparator}'
          'voice_emotion_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: _captureSampleRate,
          numChannels: _captureChannels,
        ),
        path: path,
      );
      await Future<void>.delayed(_captureWindow);
      final stopped = await _recorder.stop();
      final filePath = stopped ?? path;
      final bytes = await _readPcm(filePath);
      if (bytes == null || bytes.isEmpty) {
        unawaited(_deleteClip(filePath));
        _fail('No audio was captured. Try again a little closer to the mic.');
        return;
      }

      final reading = _service.analyzeEmotion(bytes);
      unawaited(_deleteClip(filePath));
      if (!mounted) return;
      setState(() {
        _emotion = reading.emotion;
        _pitch = reading.pitch;
        _tempo = reading.tempo;
        _volume = reading.volume;
        _hasReading = true;
        _listening = false;
        _history = [reading.emotion, ..._history.take(4)];
      });
    } on PlatformException catch (e, st) {
      AppLogger.error('VoiceEmotion', 'capture failed', e, st);
      if (path != null) unawaited(_deleteClip(path));
      _fail('The microphone could not be used on this device.');
    } catch (e, st) {
      AppLogger.error('VoiceEmotion', 'capture failed', e, st);
      if (path != null) unawaited(_deleteClip(path));
      _fail('Voice analysis failed. Please try again.');
    } finally {
      if (mounted && _listening) setState(() => _listening = false);
    }
  }

  /// Best-effort temp cleanup — the clip is only useful for this reading.
  static Future<void> _deleteClip(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (e, st) {
      AppLogger.warn('VoiceEmotion', 'could not delete clip', e, st);
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _listening = false;
      _error = message;
    });
  }

  /// Reads a recorded WAV file and returns only the PCM payload.
  ///
  /// [VoiceEmotionService.analyzeEmotion] decodes raw 16-bit little-endian mono
  /// samples, so the RIFF header (and anything after the `data` chunk) must be
  /// stripped first — feeding it the whole file would analyse the header.
  static Future<Uint8List?> _readPcm(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final raw = await file.readAsBytes();
      final start = _pcmStartOffset(raw);
      if (start < 0 || start >= raw.length) return null;
      return Uint8List.sublistView(raw, start);
    } on FileSystemException catch (e, st) {
      AppLogger.error('VoiceEmotion', 'could not read clip', e, st);
      return null;
    }
  }

  /// Index of the first PCM byte inside a RIFF/WAVE buffer, or -1.
  static int _pcmStartOffset(Uint8List bytes) {
    // Standard 44-byte canonical header.
    if (bytes.length > 44 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      final canonical =
          bytes[36] == 0x64 &&
          bytes[37] == 0x61 &&
          bytes[38] == 0x74 &&
          bytes[39] == 0x61;
      if (canonical) return 44;
    }
    // Otherwise scan chunk headers for `data`.
    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final isData =
          bytes[offset] == 0x64 &&
          bytes[offset + 1] == 0x61 &&
          bytes[offset + 2] == 0x74 &&
          bytes[offset + 3] == 0x61;
      final size =
          bytes[offset + 4] |
          (bytes[offset + 5] << 8) |
          (bytes[offset + 6] << 16) |
          (bytes[offset + 7] << 24);
      if (isData) return offset + 8;
      if (size <= 0) break;
      offset += 8 + size;
    }
    return -1;
  }

  /// Honest, qualitative read on the capture instead of a fake probability.
  String get _signalQuality {
    if (_error.isNotEmpty) return 'No reading';
    if (!_hasReading) return 'No reading yet';
    if (_volume > 0 && _volume < _weakSignalRms) return 'Signal too weak';
    if (_volume >= _weakSignalRms && _volume < _weakSignalRms * 3) {
      return 'Weak signal';
    }
    return 'Clear signal';
  }

  Color _colorFor(EmotionType e) =>
      _emotionColors[e] ?? Colors.white.withValues(alpha: 0.38);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    // ignore: unused_local_variable
    final primary = theme.colorScheme.primary;
    final color = _colorFor(_emotion);

    return FeaturePageV2(
      title: 'VOICE EMOTION',
      subtitle: _error.isNotEmpty
          ? 'Unavailable'
          : _hasReading
          ? '${_emotion.label} detected'
          : 'No reading yet',
      onBack: () => Navigator.pop(context),
      content: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: GoogleFonts.outfit(
                  color: Colors.redAccent,
                  fontSize: 12,
                ),
              ),
            ),
          // P13: the estimate below is a rule-based read of pitch/tempo/volume,
          // not a clinical assessment. Say so where the number is shown.
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Detected from ${_captureWindow.inSeconds}s of your microphone '
              'audio using pitch, tempo and volume. It is a rough estimate and '
              'can be wrong, especially with background noise.',
              style: GoogleFonts.outfit(
                color: tokens.textMuted,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
          // ── Main gauge ────────────────────────────────────────────────
          AnimatedEntry(
            index: 0,
            child: GlassCard(
              margin: EdgeInsets.zero,
              glow: _listening,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, _) => Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(alpha: 0.08),
                          border: Border.all(
                            color: color.withValues(
                              alpha: _listening
                                  ? 0.4 + _pulseCtrl.value * 0.4
                                  : 0.4,
                            ),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(
                                alpha: _listening
                                    ? 0.2 + _pulseCtrl.value * 0.2
                                    : 0.12,
                              ),
                              blurRadius: _listening
                                  ? 30 + _pulseCtrl.value * 20
                                  : 20,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _emotion.emoji,
                              style: const TextStyle(fontSize: 44),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _emotion.label,
                              style: GoogleFonts.outfit(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            if (_hasReading)
                              Text(
                                _signalQuality,
                                style: GoogleFonts.outfit(
                                  color: tokens.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _listening ? null : _analyze,
                      icon: _listening
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.mic_rounded, size: 20),
                      label: Text(
                        _listening ? 'Analysing…' : 'Analyse Voice',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _listening
                            ? tokens.panelMuted
                            : Colors.redAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ── Stats ─────────────────────────────────────────────────────
          AnimatedEntry(
            index: 1,
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Pitch',
                    value: _pitch > 0 ? '${_pitch.toStringAsFixed(0)}Hz' : '--',
                    icon: Icons.graphic_eq_rounded,
                    color: Colors.lightBlueAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    title: 'Tempo',
                    value: _tempo > 0
                        ? '${_tempo.toStringAsFixed(0)}wpm'
                        : '--',
                    icon: Icons.speed_rounded,
                    color: Colors.amberAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    title: 'Volume',
                    value: _volume > 0
                        ? '${(_volume * 100).toStringAsFixed(0)}%'
                        : '--',
                    icon: Icons.volume_up_rounded,
                    color: Colors.greenAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Waifu commentary ───────────────────────────────────────────
          AnimatedEntry(
            index: 2,
            child: WaifuCommentary(
              mood:
                  _emotion == EmotionType.happy ||
                      _emotion == EmotionType.excited
                  ? 'achievement'
                  : _emotion == EmotionType.calm
                  ? 'relaxed'
                  : 'neutral',
            ),
          ),
          const SizedBox(height: 16),

          // ── Response modifier ─────────────────────────────────────────
          if (_emotion != EmotionType.neutral) ...[
            AnimatedEntry(
              index: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI RESPONSE MODIFIER',
                    style: GoogleFonts.outfit(
                      color: tokens.textSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassCard(
                    margin: EdgeInsets.zero,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: color,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _service.getResponseModifier(_emotion),
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Suggested actions ──────────────────────────────────────
            AnimatedEntry(
              index: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SUGGESTED ACTIONS',
                    style: GoogleFonts.outfit(
                      color: tokens.textSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _service
                        .getSuggestedActions(_emotion)
                        .map(
                          (a) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: color.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              a,
                              style: GoogleFonts.outfit(
                                color: color,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── History ───────────────────────────────────────────────────
          if (_history.isNotEmpty) ...[
            AnimatedEntry(
              index: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RECENT DETECTIONS',
                    style: GoogleFonts.outfit(
                      color: tokens.textSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: _history.map((e) {
                      final c = _colorFor(e);
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(e.emoji, style: const TextStyle(fontSize: 20)),
                            const SizedBox(height: 2),
                            Text(
                              e.label,
                              style: GoogleFonts.outfit(color: c, fontSize: 9),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── All emotions reference ─────────────────────────────────────
          AnimatedEntry(
            index: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EMOTION REFERENCE',
                  style: GoogleFonts.outfit(
                    color: tokens.textSoft,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                ...EmotionType.values.toList().asMap().entries.map((entry) {
                  final e = entry.value;
                  final c = _colorFor(e);
                  return AnimatedEntry(
                    index: 7 + entry.key,
                    child: GlassCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Text(e.emoji, style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.label,
                                  style: GoogleFonts.outfit(
                                    color: c,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  e.description,
                                  style: GoogleFonts.outfit(
                                    color: tokens.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
