// lib/utils/offline_ai_l10n.dart
// AH4 — Locale-aware loader for offline AI fallback responses.
//
// Reads locale-specific offline responses and falls back to English.
// The source file is assets/data/offline_ai_responses.json.

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'OfflineAiL10n';

/// Provides localised offline AI responses.
///
/// Falls back to English (`en`) when the requested locale is not available.
class OfflineAiL10n {
  OfflineAiL10n._();
  static final OfflineAiL10n instance = OfflineAiL10n._();

  Map<String, dynamic>? _responses;
  String _loadedLocale = '';

  /// Loads the offline responses for [languageCode] (e.g. `'ar'`, `'hi'`).
  ///
  /// Falls back to `'en'` if the requested locale block is absent.
  Future<void> load(String languageCode) async {
    if (_loadedLocale == languageCode && _responses != null) return;

    try {
      final raw = await rootBundle.loadString(
        'assets/data/offline_ai_responses.json',
      );
      final all = jsonDecode(raw) as Map<String, dynamic>;

      if (all.containsKey(languageCode)) {
        _responses = (all[languageCode] as Map<String, dynamic>);
        _loadedLocale = languageCode;
        AppLogger.debug(_tag, 'Loaded offline responses for $languageCode');
      } else {
        // Fallback to English
        _responses =
            (all['en'] as Map<String, dynamic>?) ?? {};
        _loadedLocale = 'en';
        AppLogger.warn(
          _tag,
          'Locale "$languageCode" not found — falling back to en',
        );
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to load offline_ai_responses.json', e, st);
      _responses = {};
      _loadedLocale = languageCode;
    }
  }

  /// Returns a response for the given [intent] key.
  ///
  /// If no match is found, returns a generic fallback string.
  String getResponse(String intent, {String? fallback}) {
    final resp = _responses?[intent];
    if (resp is String) return resp;
    if (resp is List && resp.isNotEmpty) {
      // Return a pseudo-random item based on current time for variety.
      return resp[DateTime.now().millisecond % resp.length] as String;
    }
    return fallback ??
        'I\'m currently offline, but I\'m always here for you! 💕';
  }

  /// Returns all available intent keys for the loaded locale.
  List<String> availableIntents() => _responses?.keys.toList() ?? const [];
}
