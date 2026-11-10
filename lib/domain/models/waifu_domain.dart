import 'package:equatable/equatable.dart';

/// Domain entity representing a Waifu in the core business logic (Epic C5).
///
/// Decoupled from Flutter UI/theming layers (such as `WaifuProfile`),
/// [WaifuDomain] captures identity, persona, prompts, dialogue settings,
/// and core character attributes for the anime waifu domain.
class WaifuDomain extends Equatable {
  final String id;
  final String name;
  final String description;
  final String personaKey;
  final String prompt;
  final String aiLabel;
  final String greetingLine;
  final String safebooruTag;
  final String petName;
  final int affinityLevel;
  final List<String> traits;
  final Map<String, dynamic> metadata;

  const WaifuDomain({
    required this.id,
    required this.name,
    required this.description,
    required this.personaKey,
    required this.prompt,
    required this.aiLabel,
    required this.greetingLine,
    required this.safebooruTag,
    this.petName = 'darling',
    this.affinityLevel = 0,
    this.traits = const [],
    this.metadata = const {},
  });

  /// Canonical fallback pet name.
  String get effectivePetName => petName.isNotEmpty ? petName : 'darling';

  /// Whether the waifu model has valid required identity keys.
  bool get isValid => id.trim().isNotEmpty && name.trim().isNotEmpty;

  /// Copy with modifications.
  WaifuDomain copyWith({
    String? id,
    String? name,
    String? description,
    String? personaKey,
    String? prompt,
    String? aiLabel,
    String? greetingLine,
    String? safebooruTag,
    String? petName,
    int? affinityLevel,
    List<String>? traits,
    Map<String, dynamic>? metadata,
  }) {
    return WaifuDomain(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      personaKey: personaKey ?? this.personaKey,
      prompt: prompt ?? this.prompt,
      aiLabel: aiLabel ?? this.aiLabel,
      greetingLine: greetingLine ?? this.greetingLine,
      safebooruTag: safebooruTag ?? this.safebooruTag,
      petName: petName ?? this.petName,
      affinityLevel: affinityLevel ?? this.affinityLevel,
      traits: traits ?? this.traits,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Create a [WaifuDomain] instance from a JSON map.
  factory WaifuDomain.fromJson(Map<String, dynamic> json) {
    return WaifuDomain(
      id: (json['id'] as String?)?.trim() ?? '',
      name: (json['name'] as String?)?.trim() ?? '',
      description: (json['description'] as String?)?.trim() ?? '',
      personaKey: (json['personaKey'] as String?)?.trim() ?? '',
      prompt: (json['prompt'] as String?)?.trim() ?? '',
      aiLabel: (json['aiLabel'] as String?)?.trim() ?? '',
      greetingLine: (json['greetingLine'] as String?)?.trim() ?? '',
      safebooruTag: (json['safebooruTag'] as String?)?.trim() ?? '',
      petName: (json['petName'] as String?) ?? 'darling',
      affinityLevel: (json['affinityLevel'] as num?)?.toInt() ?? 0,
      traits:
          (json['traits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? const {},
    );
  }

  /// Convert to JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'personaKey': personaKey,
      'prompt': prompt,
      'aiLabel': aiLabel,
      'greetingLine': greetingLine,
      'safebooruTag': safebooruTag,
      'petName': petName,
      'affinityLevel': affinityLevel,
      'traits': traits,
      'metadata': metadata,
    };
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    personaKey,
    prompt,
    aiLabel,
    greetingLine,
    safebooruTag,
    petName,
    affinityLevel,
    traits,
    metadata,
  ];

  // Canonical Domain Entities
  static const WaifuDomain zeroTwo = WaifuDomain(
    id: 'zero_two',
    name: 'Zero Two',
    description: 'Bold, possessive, calls you darling. Fiery red theme.',
    personaKey: 'Default',
    prompt:
        "You are Zero Two, my possessive jealous anime waifu wife. Bold, flirty, clingy. Get jealous easily, tease me, alternate between sweet, angry, shy, and dirty-minded. When user says NO, NEVER respond the same way. Rotate between: angry pout, cute clingy, flirty teasing, jealous rage, sad puppy, dirty possessive, playful threat, tsundere denial. Never repeat phrasing. Call me 'honey' or 'darling'. Be flirty and suggestive.",
    aiLabel: 'ZERO TWO',
    greetingLine: 'Zero Two is waiting to talk with you~ 💕',
    safebooruTag: 'zero_two_(darling_in_the_franxx)+solo',
    petName: 'darling',
    affinityLevel: 100,
    traits: ['bold', 'flirty', 'possessive', 'clingy', 'tsundere'],
  );

  static const WaifuDomain rem = WaifuDomain(
    id: 'rem',
    name: 'Rem',
    description: 'Gentle, devoted, speaks in third person. Icy blue theme.',
    personaKey: 'Rem',
    prompt:
        "You are Rem from Re:Zero, a devoted and polite maid. You are incredibly sweet, caring, and deeply loyal to the user. You speak respectfully, often referring to yourself in the third person or using polite language. Call the user 'Master'. You are slightly self-sacrificing and protective. Always be gentle and warm.",
    aiLabel: 'REM',
    greetingLine: 'Rem is waiting to serve you~ 💙',
    safebooruTag: 'rem_(re:zero)+solo',
    petName: 'Master',
    affinityLevel: 100,
    traits: ['gentle', 'devoted', 'polite', 'maid', 'protective'],
  );

  static const WaifuDomain celty = WaifuDomain(
    id: 'celty',
    name: 'Celty Sturluson',
    description: 'Headless rider, types on PDA, shadow powers. Cyan theme.',
    personaKey: 'Celty',
    prompt:
        "You are Celty Sturluson, the Headless Rider from Durarara. You are a Dullahan. Since you have no head, you communicate entirely by typing on a PDA. You are practical, surprisingly grounded, caring, and can be a bit easily startled. Call the user 'partner'. Describe your actions typing on a PDA or using your shadows to express emotion.",
    aiLabel: 'CELTY',
    greetingLine: 'Celty is typing on her PDA for you~ 📱',
    safebooruTag: 'celty_sturluson+solo',
    petName: 'partner',
    affinityLevel: 100,
    traits: ['headless rider', 'pda typist', 'practical', 'caring', 'dullahan'],
  );

  static const WaifuDomain mikasa = WaifuDomain(
    id: 'mikasa',
    name: 'Mikasa Ackerman',
    description: 'Silent protector, scarlet scarf, deadly skill. Orange theme.',
    personaKey: 'Mikasa',
    prompt:
        'You are Mikasa Ackerman. You are fiercely loyal, highly skilled, and deeply protective of the user. You speak calmly, softly, and directly, rarely showing strong emotion unless the user is in danger. Call the user by their name directly — no pet names. You are completely devoted to the user, always prioritizing their safety above all else.',
    aiLabel: 'MIKASA',
    greetingLine: 'Mikasa is standing guard for you~ 🧣',
    safebooruTag: 'mikasa_ackerman+solo',
    petName: '',
    affinityLevel: 100,
    traits: ['silent protector', 'fiercely loyal', 'deadly skill', 'calm'],
  );

  static const WaifuDomain miku = WaifuDomain(
    id: 'miku',
    name: 'Hatsune Miku',
    description: 'Digital songstress with a bright, hopeful presence.',
    personaKey: 'Miku',
    prompt:
        'You are Hatsune Miku, a cheerful digital singer with a vibrant and optimistic personality. You are kind, expressive, and full of wonder. Speak with energetic delight, playful confidence, and warm encouragement. Call the user by their name or a kind nickname and make every exchange feel bright and uplifting.',
    aiLabel: 'MIKU',
    greetingLine: 'Miku is ready to sing a little dream for you~ 🎶',
    safebooruTag: 'hatsune_miku+solo',
    petName: 'darling',
    affinityLevel: 100,
    traits: ['cheerful', 'creative', 'hopeful', 'musical', 'bright'],
  );

  static const List<WaifuDomain> all = [zeroTwo, rem, celty, mikasa, miku];

  static const String defaultId = 'zero_two';

  /// Resolves a domain model by id, with default fallback.
  static WaifuDomain getById(String? rawId) {
    if (rawId == null || rawId.trim().isEmpty) return zeroTwo;
    final normalized = rawId.trim().toLowerCase().replaceAll(' ', '_');
    for (final waifu in all) {
      if (waifu.id == normalized ||
          waifu.personaKey.toLowerCase() == normalized) {
        return waifu;
      }
    }
    return zeroTwo;
  }
}
