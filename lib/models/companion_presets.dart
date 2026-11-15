import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/persona_prompts.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:equatable/equatable.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class CompanionPreset extends Equatable implements CompanionIdentity {
  @override
  final String id;
  @override
  final String name;
  final String description;
  final String imageAsset;
  @override
  final String prompt;
  final AppThemeMode themeMode;

  const CompanionPreset({
    required this.id,
    required this.name,
    required this.description,
    required this.imageAsset,
    required this.prompt,
    required this.themeMode,
  });

  /// CompanionIdentity view: a preset's UI greeting is its backing waifu's.
  @override
  String get greeting => waifu.greetingLine;

  /// Full re-skin profile backing this preset.
  WaifuProfile get waifu => WaifuProfiles.getById(id);

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    imageAsset,
    prompt,
    themeMode,
  ];
}

class CompanionPresets {
  static const List<CompanionPreset> presets = [
    CompanionPreset(
      id: 'zero_two',
      name: 'Zero Two',
      description: 'Bold, possessive, calls you darling. Fiery red theme.',
      imageAsset: 'assets/img/zero_two/avatar.webp',
      themeMode: AppThemeMode.zeroTwo,
      prompt: PersonaPrompts.zeroTwo,
    ),
    CompanionPreset(
      id: 'rem',
      name: 'Rem',
      description: 'Gentle, devoted, speaks in third person. Icy blue theme.',
      imageAsset: 'assets/img/rem/avatar.webp',
      themeMode: AppThemeMode.arcticBlade,
      prompt: PersonaPrompts.rem,
    ),
    CompanionPreset(
      id: 'celty',
      name: 'Celty Sturluson',
      description: 'Headless rider, types on PDA, shadow powers. Cyan theme.',
      imageAsset: 'assets/img/celty/avatar.webp',
      themeMode: AppThemeMode.cyberPhantom,
      prompt: PersonaPrompts.celty,
    ),
    CompanionPreset(
      id: 'mikasa',
      name: 'Mikasa Ackerman',
      description:
          'Silent protector, scarlet scarf, deadly skill. Orange theme.',
      imageAsset: 'assets/img/mikasa/avatar.webp',
      themeMode: AppThemeMode.infernoCore,
      prompt: PersonaPrompts.mikasa,
    ),
  ];

  static CompanionPreset? getPreset(String id) {
    for (final p in presets) {
      if (p.id == id) return p;
    }
    AppLogger.warn('CompanionPresets', 'Preset not found for id=$id');
    return null;
  }
}
