import 'dart:convert';

import 'package:flutter/material.dart';

enum CompanionGender { male, female, nonBinary }

enum CompanionPersonality {
  tsundere,
  yandere,
  kuudere,
  deredere,
  dandere,
  himedere,
  custom,
}

enum CompanionBehavior {
  friendly,
  romantic,
  professional,
  playful,
  protective,
  mysterious,
}

enum CompanionVoice {
  appDefault,
  autumn,
  diana,
  hannah,
  austin,
  daniel,
  troy,
  aisha,
  lulwa,
  noura,
  abdullah,
  fahad,
  sultan,
}

enum CompanionTheme {
  zeroTwoPink,
  cyberBlue,
  velvetGold,
  toxicGreen,
  astralPurple,
  infernoRed,
  arcticBlue,
}

class CompanionPreset {
  const CompanionPreset({
    required this.id,
    required this.name,
    required this.description,
    required this.personaId,
    required this.personality,
    required this.behavior,
    required this.theme,
    required this.affection,
    required this.playfulness,
    required this.jealousy,
    required this.trust,
    required this.dependency,
  });

  final String id, name, description, personaId;
  final CompanionPersonality personality;
  final CompanionBehavior behavior;
  final CompanionTheme theme;
  final int affection, playfulness, jealousy, trust, dependency;
}

abstract final class AICompanionPresets {
  static const all = <CompanionPreset>[
    CompanionPreset(
      id: 'darling',
      name: 'Darling',
      description: 'Playful, affectionate, and protective.',
      personaId: 'zero_two',
      personality: CompanionPersonality.deredere,
      behavior: CompanionBehavior.romantic,
      theme: CompanionTheme.zeroTwoPink,
      affection: 85,
      playfulness: 90,
      jealousy: 45,
      trust: 70,
      dependency: 60,
    ),
    CompanionPreset(
      id: 'calm_support',
      name: 'Calm Support',
      description: 'Quietly supportive, thoughtful, and steady.',
      personaId: 'rem',
      personality: CompanionPersonality.kuudere,
      behavior: CompanionBehavior.friendly,
      theme: CompanionTheme.arcticBlue,
      affection: 55,
      playfulness: 25,
      jealousy: 10,
      trust: 75,
      dependency: 20,
    ),
    CompanionPreset(
      id: 'bold_guardian',
      name: 'Bold Guardian',
      description: 'Direct, loyal, and ready to encourage you.',
      personaId: 'mikasa',
      personality: CompanionPersonality.tsundere,
      behavior: CompanionBehavior.protective,
      theme: CompanionTheme.infernoRed,
      affection: 60,
      playfulness: 35,
      jealousy: 25,
      trust: 80,
      dependency: 30,
    ),
  ];
}

@immutable
class AICompanionProfile {
  const AICompanionProfile({
    required this.id,
    required this.name,
    required this.personaId,
    required this.gender,
    required this.personality,
    required this.behavior,
    required this.voice,
    required this.theme,
    required this.createdAt,
    required this.lastUsedAt,
    this.affection = 50,
    this.playfulness = 50,
    this.jealousy = 30,
    this.trust = 50,
    this.dependency = 40,
    this.customTraits = const {},
  });

  final String id;
  final String name;
  final String personaId;
  final CompanionGender gender;
  final CompanionPersonality personality;
  final CompanionBehavior behavior;
  final CompanionVoice voice;
  final CompanionTheme theme;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final int affection;
  final int playfulness;
  final int jealousy;
  final int trust;
  final int dependency;
  final Map<String, dynamic> customTraits;

  AICompanionProfile copyWith({
    String? name,
    String? personaId,
    CompanionGender? gender,
    CompanionPersonality? personality,
    CompanionBehavior? behavior,
    CompanionVoice? voice,
    CompanionTheme? theme,
    DateTime? lastUsedAt,
    int? affection,
    int? playfulness,
    int? jealousy,
    int? trust,
    int? dependency,
  }) => AICompanionProfile(
    id: id,
    name: name ?? this.name,
    personaId: personaId ?? this.personaId,
    gender: gender ?? this.gender,
    personality: personality ?? this.personality,
    behavior: behavior ?? this.behavior,
    voice: voice ?? this.voice,
    theme: theme ?? this.theme,
    createdAt: createdAt,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    affection: affection ?? this.affection,
    playfulness: playfulness ?? this.playfulness,
    jealousy: jealousy ?? this.jealousy,
    trust: trust ?? this.trust,
    dependency: dependency ?? this.dependency,
    customTraits: customTraits,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'persona_id': personaId,
    'gender': gender.name,
    'personality': personality.name,
    'behavior': behavior.name,
    'voice': voice.name,
    'theme': theme.name,
    'created_at': createdAt.millisecondsSinceEpoch,
    'last_used_at': lastUsedAt.millisecondsSinceEpoch,
    'affection': affection,
    'playfulness': playfulness,
    'jealousy': jealousy,
    'trust': trust,
    'dependency': dependency,
    'custom_traits': jsonEncode(customTraits),
  };

  factory AICompanionProfile.fromMap(Map<String, Object?> map) {
    T enumValue<T extends Enum>(List<T> values, Object? raw, T fallback) =>
        values.firstWhere((item) => item.name == raw, orElse: () => fallback);
    Map<String, dynamic> traits = {};
    try {
      final decoded = jsonDecode(map['custom_traits'] as String? ?? '{}');
      if (decoded is Map<String, dynamic>) traits = decoded;
    } catch (_) {}
    return AICompanionProfile(
      id: map['id']! as String,
      name: map['name']! as String,
      personaId: map['persona_id'] as String? ?? 'zero_two',
      gender: enumValue(
        CompanionGender.values,
        map['gender'],
        CompanionGender.female,
      ),
      personality: enumValue(
        CompanionPersonality.values,
        map['personality'],
        CompanionPersonality.deredere,
      ),
      behavior: enumValue(
        CompanionBehavior.values,
        map['behavior'],
        CompanionBehavior.romantic,
      ),
      voice: enumValue(
        CompanionVoice.values,
        map['voice'],
        CompanionVoice.appDefault,
      ),
      theme: enumValue(
        CompanionTheme.values,
        map['theme'],
        CompanionTheme.zeroTwoPink,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
      lastUsedAt: DateTime.fromMillisecondsSinceEpoch(
        map['last_used_at'] as int? ?? 0,
      ),
      affection: map['affection'] as int? ?? 50,
      playfulness: map['playfulness'] as int? ?? 50,
      jealousy: map['jealousy'] as int? ?? 30,
      trust: map['trust'] as int? ?? 50,
      dependency: map['dependency'] as int? ?? 40,
      customTraits: traits,
    );
  }
}

extension CompanionThemeColor on CompanionTheme {
  Color get color => switch (this) {
    CompanionTheme.zeroTwoPink => const Color(0xFFFF4F87),
    CompanionTheme.cyberBlue => const Color(0xFF42D9F5),
    CompanionTheme.velvetGold => const Color(0xFFFFC857),
    CompanionTheme.toxicGreen => const Color(0xFF79E38B),
    CompanionTheme.astralPurple => const Color(0xFFB49AFF),
    CompanionTheme.infernoRed => const Color(0xFFFF665C),
    CompanionTheme.arcticBlue => const Color(0xFF8BD8FF),
  };
}
