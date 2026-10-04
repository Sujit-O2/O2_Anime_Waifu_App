import 'dart:io';

void main() {
  var file = File('lib/services/ai_personalization/personality_evolution_service.dart');
  var content = file.readAsStringSync();
  
  // 1. Rename PersonalityTrait to EvolutionTrait to avoid clash, and remove overlapping traits.
  content = content.replaceAll('PersonalityTrait', 'EvolutionTrait');
  content = content.replaceAll('enum EvolutionTrait {\n  playfulness,\n  affection,\n  jealousy,\n', 'enum EvolutionTrait {\n');
  
  // 2. Remove from enum switch statements
  content = content.replaceFirst('''      case EvolutionTrait.playfulness:
        return 'Playfulness';
      case EvolutionTrait.affection:
        return 'Affection';
      case EvolutionTrait.jealousy:
        return 'Jealousy';\n''', '');

  content = content.replaceFirst('''      case EvolutionTrait.playfulness:
        return '😄';
      case EvolutionTrait.affection:
        return '💕';
      case EvolutionTrait.jealousy:
        return '😤';\n''', '');

  // 3. Import PersonalityEngine
  content = content.replaceFirst("import 'package:anime_waifu/models/waifu_profile.dart';", "import 'package:anime_waifu/models/waifu_profile.dart';\nimport 'package:anime_waifu/services/ai_personalization/personality_engine.dart';");

  // 4. Remove from initialization
  content = content.replaceFirst('      _traits[EvolutionTrait.playfulness] = 0.5;\n', '');
  content = content.replaceFirst('      _traits[EvolutionTrait.affection] = 0.7;\n', '');
  content = content.replaceFirst('      _traits[EvolutionTrait.jealousy] = 0.3;\n', '');

  // 5. Replace adjustTrait calls
  content = content.replaceAll('_adjustTrait(EvolutionTrait.playfulness, 0.05);', 'PersonalityEngine.instance.setTrait(playfulness: PersonalityEngine.instance.playfulness + 5.0);');
  content = content.replaceAll('_adjustTrait(EvolutionTrait.playfulness, 0.04);', 'PersonalityEngine.instance.setTrait(playfulness: PersonalityEngine.instance.playfulness + 4.0);');
  content = content.replaceAll('_adjustTrait(EvolutionTrait.affection, 0.05);', 'PersonalityEngine.instance.setTrait(affection: PersonalityEngine.instance.affection + 5.0);');
  content = content.replaceAll('_adjustTrait(EvolutionTrait.affection, 0.03);', 'PersonalityEngine.instance.setTrait(affection: PersonalityEngine.instance.affection + 3.0);');
  content = content.replaceAll('_adjustTrait(EvolutionTrait.jealousy,', 'PersonalityEngine.instance.setTrait(jealousy: PersonalityEngine.instance.jealousy +'); // just in case

  // 6. Fix AppLogger
  content = content.replaceAll("      'Playfulness: \${_traits[EvolutionTrait.playfulness]?.toStringAsFixed(2)}',", "      'Playfulness: \${PersonalityEngine.instance.playfulness.toStringAsFixed(2)}',");
  content = content.replaceAll("      'Affection: \${_traits[EvolutionTrait.affection]?.toStringAsFixed(2)}',", "      'Affection: \${PersonalityEngine.instance.affection.toStringAsFixed(2)}',");

  // 7. Fix insights
  content = content.replaceAll("final playfulness = _traits[EvolutionTrait.playfulness] ?? 0.5;", "final playfulness = PersonalityEngine.instance.playfulness / 100.0;");
  content = content.replaceAll("final affection = _traits[EvolutionTrait.affection] ?? 0.5;", "final affection = PersonalityEngine.instance.affection / 100.0;");

  // 8. Fix JSON decode default value (fallback)
  content = content.replaceAll('orElse: () => EvolutionTrait.playfulness,', 'orElse: () => EvolutionTrait.confidence,');

  file.writeAsStringSync(content);
  print('Done patching PersonalityEvolutionService.');
}
