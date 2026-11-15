import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../utils/app_logger.dart';
import '../../utils/tts.dart';

/// FEAT-VOX-006 — Voice Note Message Generator.
///
/// Turns a line of text into a persisted WAV that can be attached to a
/// [ChatMessage] via its `audioUrl` field (an absolute local file path) and
/// played back by the bubble's `_InlineAudioPlayer`, which already routes
/// paths starting with `/` through `AudioPlayer.setFilePath`.
///
/// The synthesis itself is delegated to [TtsService.synthesizeToFile] so voice
/// notes share the TTS cache / Groq pipeline with spoken replies. The source
/// file may live in the TTS cache or a temp dir, so this service copies it
/// into `<app documents>/voice_notes/` — user content that must survive cache
/// eviction and temp sweeping. Fail-open: every failure returns `null`.
class VoiceNoteService {
  VoiceNoteService({TtsService? tts}) : _tts = tts ?? TtsService();

  final TtsService _tts;

  static const String _subdir = 'voice_notes';

  /// Synthesises [text] into a persisted WAV under `voice_notes/`.
  ///
  /// Returns `null` for empty text, when synthesis fails (no API key,
  /// network, …), or when the file cannot be persisted.
  Future<File?> synthesizeNote(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) {
      AppLogger.warn('VoiceNote', 'Empty text provided');
      return null;
    }
    try {
      final source = await _tts.synthesizeToFile(clean);
      if (source == null) return null;
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/$_subdir');
      if (!await dir.exists()) await dir.create(recursive: true);
      final dest = File(
        '${dir.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.wav',
      );
      if (source.path == dest.path) return dest;
      return await source.copy(dest.path);
    } catch (e, st) {
      AppLogger.error('VoiceNote', 'synthesizeNote failed', e, st);
      return null;
    }
  }
}
