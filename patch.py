import re

with open('lib/services/ai_personalization/personality_evolution_service.dart', 'r') as f:
    content = f.read()

# 1. Remove jealousy from enum and switch
content = re.sub(r'\bjealousy,\n', '', content)
content = re.sub(r'      case EvolutionTrait\.jealousy:\n        return \'Jealousy\';\n', '', content)
content = re.sub(r'      case EvolutionTrait\.jealousy:\n        return \'😤\';\n', '', content)
content = re.sub(r'      _traits\[EvolutionTrait\.jealousy\] = 0\.3;\n', '', content)

# 2. Fix unawaited futures
content = content.replace('PersonalityEngine.instance.setTrait', 'unawaited(PersonalityEngine.instance.setTrait')
# Wait, replacing like this means unawaited(...) but we didn't add the closing parenthesis.
# Let's fix that.
content = re.sub(r'(PersonalityEngine\.instance\.setTrait\([^)]+\));', r'await \1;', content)

# Oh wait, we need to make sure _evolvePersonality is async, it is!
with open('lib/services/ai_personalization/personality_evolution_service.dart', 'w') as f:
    f.write(content)

