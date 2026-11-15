import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';

enum WaifuMood { happy, clingy, jealous, playful, sad, cold, guarded, sleepy }

@lazySingleton
class MoodService {
  static final MoodService _instance = MoodService._();
  factory MoodService() => _instance;
  MoodService._();

  /// Explicit singleton accessor for #19
  static MoodService get instance => _instance;

  final ValueNotifier<WaifuMood> currentMood = ValueNotifier(WaifuMood.happy);

  void updateMoodFromMessage(String message) {
    final lower = message.toLowerCase();
    final scores = <WaifuMood, int>{};

    // Score each mood based on keyword matches
    if (lower.contains('love') || lower.contains('beautiful'))
      scores[WaifuMood.happy] = (scores[WaifuMood.happy] ?? 0) + 1;
    if (lower.contains('miss') || lower.contains('need'))
      scores[WaifuMood.clingy] = (scores[WaifuMood.clingy] ?? 0) + 1;
    if (lower.contains('other') || lower.contains('someone else'))
      scores[WaifuMood.jealous] = (scores[WaifuMood.jealous] ?? 0) + 1;
    if (lower.contains('fun') ||
        lower.contains('game') ||
        lower.contains('play'))
      scores[WaifuMood.playful] = (scores[WaifuMood.playful] ?? 0) + 1;
    if (lower.contains('sad') ||
        lower.contains('cry') ||
        lower.contains('upset'))
      scores[WaifuMood.sad] = (scores[WaifuMood.sad] ?? 0) + 1;
    if (lower.contains('cold') ||
        lower.contains('fine') ||
        lower.contains('whatever'))
      scores[WaifuMood.cold] = (scores[WaifuMood.cold] ?? 0) + 1;
    if (lower.contains('trust') ||
        lower.contains('safe') ||
        lower.contains('understand'))
      scores[WaifuMood.guarded] = (scores[WaifuMood.guarded] ?? 0) + 1;
    if (lower.contains('sleep') ||
        lower.contains('tired') ||
        lower.contains('night'))
      scores[WaifuMood.sleepy] = (scores[WaifuMood.sleepy] ?? 0) + 1;

    // Use the mood with highest score, default to happy
    if (scores.isNotEmpty) {
      final sorted = scores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      currentMood.value = sorted.first.key;
    } else {
      currentMood.value = WaifuMood.happy;
    }
  }

  static String moodDisplay(WaifuMood mood) {
    switch (mood) {
      case WaifuMood.happy:
        return '\u{1F60A} Happy';
      case WaifuMood.clingy:
        return '\u{1F49B} Clingy';
      case WaifuMood.jealous:
        return '\u{1F494} Jealous';
      case WaifuMood.playful:
        return '\u{1F3B6} Playful';
      case WaifuMood.sad:
        return '\u{1F622} Sad';
      case WaifuMood.cold:
        return '\u{2744}\u{FE0F} Cold';
      case WaifuMood.guarded:
        return '\u{1F6E1}\u{FE0F} Guarded';
      case WaifuMood.sleepy:
        return '\u{1F634} Sleepy';
    }
  }

  static Future<void> saveMood(String mood) async {
    final lower = mood.toLowerCase();
    if (lower.contains('happy') ||
        lower.contains('good') ||
        lower.contains('great')) {
      _instance.currentMood.value = WaifuMood.happy;
    } else if (lower.contains('sad') ||
        lower.contains('down') ||
        lower.contains('bad')) {
      _instance.currentMood.value = WaifuMood.sad;
    } else if (lower.contains('angry') ||
        lower.contains('mad') ||
        lower.contains('annoyed')) {
      _instance.currentMood.value = WaifuMood.cold;
    } else if (lower.contains('tired') || lower.contains('sleep')) {
      _instance.currentMood.value = WaifuMood.sleepy;
    } else if (lower.contains('love') || lower.contains('affection')) {
      _instance.currentMood.value = WaifuMood.clingy;
    } else if (lower.contains('play') || lower.contains('fun')) {
      _instance.currentMood.value = WaifuMood.playful;
    } else {
      _instance.currentMood.value = WaifuMood.happy;
    }
  }
}
