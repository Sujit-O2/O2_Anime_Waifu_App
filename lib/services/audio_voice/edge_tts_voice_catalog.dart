import 'package:flutter_edge_tts/flutter_edge_tts.dart';

/// Resolves legacy voice names to Microsoft Edge neural voices and exposes the
/// full Edge voice list for the in-app voice picker.
class EdgeTtsVoiceCatalog {
  const EdgeTtsVoiceCatalog._();

  /// Legacy Groq/Orpheus preset -> Edge neural voice.
  static const Map<String, String> presetToEdge = <String, String>{
    'appdefault': 'en-US-AriaNeural',
    'english': 'en-US-AriaNeural',
    'autumn': 'en-US-AriaNeural',
    'diana': 'en-US-JennyNeural',
    'hannah': 'en-GB-SoniaNeural',
    'austin': 'en-US-GuyNeural',
    'daniel': 'en-US-ChristopherNeural',
    'troy': 'en-US-EricNeural',
    'arabic': 'ar-SA-ZariyahNeural',
    'aisha': 'ar-SA-ZariyahNeural',
    'lulwa': 'ar-EG-SalmaNeural',
    'noura': 'ar-KW-NouraNeural',
    'abdullah': 'ar-SA-HamedNeural',
    'fahad': 'ar-EG-ShakirNeural',
    'sultan': 'ar-AE-HamdanNeural',
  };

  static const String defaultVoice = 'en-US-AriaNeural';

  static final RegExp _edgeShortName = RegExp(
    r'^[a-z]{2,3}-[A-Za-z]{2,}.*Neural$',
  );

  static bool isEdgeVoice(String voice) =>
      _edgeShortName.hasMatch(voice.trim());

  /// Returns a valid Edge short name for [voice].
  ///
  /// Full Edge names are passed through unchanged. Legacy preset names
  /// (`autumn`, `aisha`, `english`, ...) are mapped to a suitable neural voice.
  static String resolve(String voice) {
    final trimmed = voice.trim();
    if (trimmed.isEmpty) return defaultVoice;
    if (isEdgeVoice(trimmed)) return trimmed;
    return presetToEdge[trimmed.toLowerCase()] ?? defaultVoice;
  }

  static String? localeOf(String voice) {
    final match = RegExp(r'^([a-z]{2,3}-[A-Za-z]{2,})').firstMatch(voice);
    return match?.group(1);
  }

  static List<EdgeTtsVoice>? _cache;

  static List<EdgeTtsVoice>? get cachedVoices => _cache;

  /// Fetches all Edge voices once and reuses them for the rest of the process.
  static Future<List<EdgeTtsVoice>> loadVoices({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cache != null) return _cache!;
    final client = FlutterEdgeTts(voice: defaultVoice);
    try {
      final voices = await client.getVoices();
      voices.sort((a, b) {
        final byLocale = a.locale.compareTo(b.locale);
        if (byLocale != 0) return byLocale;
        return a.shortName.compareTo(b.shortName);
      });
      _cache = List<EdgeTtsVoice>.unmodifiable(voices);
      return _cache!;
    } finally {
      await client.close();
    }
  }

  static void clearCache() => _cache = null;
}
