import 'package:flutter/material.dart';

enum WaifuMood { happy, clingy, jealous, playful, sad, cold, guarded, sleepy }

class MoodService {
  static final MoodService _instance = MoodService._();
  factory MoodService() => _instance;
  MoodService._();

  final ValueNotifier<WaifuMood> currentMood = ValueNotifier(WaifuMood.happy);

  void updateMoodFromMessage(String message) {
    final lower = message.toLowerCase();
    WaifuMood newMood = WaifuMood.happy;

    if (lower.contains('love') || lower.contains('beautiful')) newMood = WaifuMood.happy;
    if (lower.contains('miss') || lower.contains('need')) newMood = WaifuMood.clingy;
    if (lower.contains('other') || lower.contains('someone else')) newMood = WaifuMood.jealous;
    if (lower.contains('fun') || lower.contains('game') || lower.contains('play')) newMood = WaifuMood.playful;
    if (lower.contains('sad') || lower.contains('cry') || lower.contains('upset')) newMood = WaifuMood.sad;
    if (lower.contains('cold') || lower.contains('fine') || lower.contains('whatever')) newMood = WaifuMood.cold;
    if (lower.contains('trust') || lower.contains('safe') || lower.contains('understand')) newMood = WaifuMood.guarded;
    if (lower.contains('sleep') || lower.contains('tired') || lower.contains('night')) newMood = WaifuMood.sleepy;

    currentMood.value = newMood;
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
    final instance = MoodService();
    if (lower.contains('happy') || lower.contains('good') || lower.contains('great')) {
      instance.currentMood.value = WaifuMood.happy;
    } else if (lower.contains('sad') || lower.contains('down') || lower.contains('bad')) {
      instance.currentMood.value = WaifuMood.sad;
    } else if (lower.contains('angry') || lower.contains('mad') || lower.contains('annoyed')) {
      instance.currentMood.value = WaifuMood.cold;
    } else if (lower.contains('tired') || lower.contains('sleep')) {
      instance.currentMood.value = WaifuMood.sleepy;
    } else if (lower.contains('love') || lower.contains('affection')) {
      instance.currentMood.value = WaifuMood.clingy;
    } else if (lower.contains('play') || lower.contains('fun')) {
      instance.currentMood.value = WaifuMood.playful;
    } else {
      instance.currentMood.value = WaifuMood.happy;
    }
  }
}
