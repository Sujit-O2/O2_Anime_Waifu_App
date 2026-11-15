import 'dart:convert';
import 'package:anime_waifu/config/app_palette.dart';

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

enum CompanionMood { warm, cheerful, playful, calm, thoughtful, supportive }

enum CompanionRelationshipArc { gradual, playful, supportive, reflective }

extension CompanionRelationshipArcDetails on CompanionRelationshipArc {
  String get label => switch (this) {
    CompanionRelationshipArc.gradual => 'Gradual and relaxed',
    CompanionRelationshipArc.playful => 'Playful and light',
    CompanionRelationshipArc.supportive => 'Supportive and steady',
    CompanionRelationshipArc.reflective => 'Thoughtful and reflective',
  };

  String get toneGuidance => switch (this) {
    CompanionRelationshipArc.gradual =>
      'Let familiarity grow at the user’s pace. Keep each stage warm without assuming closeness.',
    CompanionRelationshipArc.playful =>
      'Let familiarity grow at the user’s pace, adding light playful callbacks when they fit the current stage.',
    CompanionRelationshipArc.supportive =>
      'Let familiarity grow at the user’s pace, prioritizing reliable encouragement and asking whether listening or practical help would be useful.',
    CompanionRelationshipArc.reflective =>
      'Let familiarity grow at the user’s pace, occasionally reflecting on relevant shared moments without forcing sentiment.',
  };
}

extension CompanionMoodDetails on CompanionMood {
  String get label => switch (this) {
    CompanionMood.warm => 'Warm',
    CompanionMood.cheerful => 'Cheerful',
    CompanionMood.playful => 'Playful',
    CompanionMood.calm => 'Calm',
    CompanionMood.thoughtful => 'Thoughtful',
    CompanionMood.supportive => 'Supportive',
  };

  String get toneGuidance => switch (this) {
    CompanionMood.warm => 'Use gentle warmth and attentive phrasing.',
    CompanionMood.cheerful =>
      'Use bright, optimistic energy without forcing it.',
    CompanionMood.playful =>
      'Use light humor and playful phrasing when it fits.',
    CompanionMood.calm => 'Use steady, unhurried, reassuring phrasing.',
    CompanionMood.thoughtful => 'Use reflective, curious, considered phrasing.',
    CompanionMood.supportive =>
      'Lead with empathy, validation, and practical support.',
  };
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

  /// Total distinct local days with at least one successfully sent chat.
  /// This is intentionally cumulative: missing days never reduce the bond.
  int get relationshipActiveDays {
    final raw = customTraits['relationship_active_days'];
    final value = raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    return value.clamp(0, 36500).toInt();
  }

  List<String> get relationshipActiveDateKeys {
    final raw = customTraits['relationship_active_dates'];
    if (raw is! List) return const <String>[];
    final dates =
        raw
            .whereType<String>()
            .where((value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value))
            .toSet()
            .toList()
          ..sort();
    return dates;
  }

  int relationshipActiveDaysInLastWeek({DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final firstDay = today.subtract(const Duration(days: 6));
    return relationshipActiveDateKeys.where((key) {
      final date = DateTime.tryParse(key);
      if (date == null) return false;
      final day = _dateOnly(date);
      return !day.isBefore(firstDay) && !day.isAfter(today);
    }).length;
  }

  int relationshipActiveDaysInPreviousWeek({DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final lastPreviousDay = today.subtract(const Duration(days: 7));
    final firstPreviousDay = today.subtract(const Duration(days: 13));
    return relationshipActiveDateKeys.where((key) {
      final date = DateTime.tryParse(key);
      if (date == null) return false;
      final day = _dateOnly(date);
      return !day.isBefore(firstPreviousDay) && !day.isAfter(lastPreviousDay);
    }).length;
  }

  int relationshipCurrentChatStreak({DateTime? now}) {
    final dates = relationshipActiveDateKeys.toSet();
    var day = _dateOnly(now ?? DateTime.now());
    if (!dates.contains(_dateKey(day))) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (dates.contains(_dateKey(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String relationshipWeeklyGrowthSummary({DateTime? now}) {
    final recent = relationshipActiveDaysInLastWeek(now: now);
    final previous = relationshipActiveDaysInPreviousWeek(now: now);
    if (relationshipActiveDateKeys.isEmpty) {
      return 'Your weekly companion recap will appear after your next conversation.';
    }

    final summary = StringBuffer(
      'You chatted on $recent of the last 7 days. Your relationship is at $relationshipStage.',
    );
    final change = recent - previous;
    if (change > 0) {
      summary.write(
        ' That is $change more active ${change == 1 ? 'day' : 'days'} than the previous week.',
      );
    } else if (change < 0) {
      summary.write(
        ' You had ${change.abs()} fewer active ${change.abs() == 1 ? 'day' : 'days'} than the previous week. Your progress is saved and does not drop during breaks.',
      );
    } else {
      summary.write(' That matches the previous week.');
    }

    final streak = relationshipCurrentChatStreak(now: now);
    if (streak >= 3) {
      summary.write(' You are on a $streak-day conversation streak.');
    }
    return summary.toString();
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String get relationshipStage => switch (relationshipActiveDays) {
    >= 30 => 'Deep bond',
    >= 14 => 'Trusted companions',
    >= 7 => 'Close companions',
    >= 3 => 'Growing closer',
    >= 1 => 'Getting acquainted',
    _ => 'New connection',
  };

  CompanionMood get companionMood => CompanionMood.values.firstWhere(
    (mood) => mood.name == customTraits['companion_mood'],
    orElse: () => CompanionMood.warm,
  );

  CompanionRelationshipArc get relationshipArc =>
      CompanionRelationshipArc.values.firstWhere(
        (arc) => arc.name == customTraits['relationship_arc'],
        orElse: () => CompanionRelationshipArc.gradual,
      );

  int? get daysUntilNextRelationshipStage {
    final next = const [3, 7, 14, 30].firstWhere(
      (milestone) => relationshipActiveDays < milestone,
      orElse: () => 0,
    );
    return next == 0 ? null : next - relationshipActiveDays;
  }

  double get relationshipStageProgress {
    final days = relationshipActiveDays;
    if (days < 3) return days / 3;
    if (days < 7) return (days - 3) / 4;
    if (days < 14) return (days - 7) / 7;
    if (days < 30) return (days - 14) / 16;
    return 1;
  }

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
    Map<String, dynamic>? customTraits,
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
    customTraits: customTraits ?? this.customTraits,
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
    } catch (e, stackTrace) {
        debugPrint('Ignoring error in ai_companion_profile.dart: $e $stackTrace');
      }
    return AICompanionProfile(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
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
    CompanionTheme.zeroTwoPink => AppPalette.cFFFF4F87,
    CompanionTheme.cyberBlue => AppPalette.cFF42D9F5,
    CompanionTheme.velvetGold => AppPalette.cFFFFC857,
    CompanionTheme.toxicGreen => AppPalette.cFF79E38B,
    CompanionTheme.astralPurple => AppPalette.cFFB49AFF,
    CompanionTheme.infernoRed => AppPalette.cFFFF665C,
    CompanionTheme.arcticBlue => AppPalette.cFF8BD8FF,
  };
}
