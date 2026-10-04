import re

with open('lib/services/ai_personalization/personality_evolution_service.dart', 'r') as f:
    content = f.read()

# Replace unawaited(await ...; with await ...;
content = re.sub(r'unawaited\(await (PersonalityEngine\.instance\.setTrait\([^)]+\));', r'await \1;', content)

with open('lib/services/ai_personalization/personality_evolution_service.dart', 'w') as f:
    f.write(content)

