import os
import re

files = [
    'lib/screens/ai_advanced/ai_therapist_page.dart',
    'lib/screens/ai_advanced/alter_ego_page.dart',
    'lib/screens/ai_advanced/conversation_mode_page.dart',
    'lib/screens/ai_advanced/emotional_ai_page.dart',
    'lib/screens/ai_advanced/emotional_memory_page.dart',
    'lib/screens/ai_advanced/emotional_recovery_page.dart',
    'lib/screens/ai_advanced/enhanced_memory_page.dart',
    'lib/screens/ai_advanced/personality_evolution_page.dart',
    'lib/screens/ai_advanced/persona_mix_page.dart',
    'lib/screens/ai_advanced/self_reflection_page.dart',
    'lib/screens/ai_advanced/semantic_memory_page.dart',
    'lib/screens/ai_advanced/smart_reply_page.dart',
    'lib/screens/ai_advanced/voice_conversation_page.dart',
    'lib/screens/ai_advanced/voice_emotion_page.dart',
    'lib/screens/ai_tools/ai_art_generator_page.dart'
]

def process_file(path):
    if not os.path.exists(path):
        print(f"Skipping {path} (not found)")
        return
    
    with open(path, 'r') as f:
        content = f.read()

    # Pass 2: catch (e) -> catch (e, st) { AppLogger.error(..., error: e, stackTrace: st); }
    # Only if empty or doesn't have AppLogger already
    
    # Add AppLogger import if not present and we're adding AppLogger
    has_catch = re.search(r'catch\s*\(\s*[_e]\s*\)\s*\{', content)
    if has_catch and 'AppLogger' not in content:
        content = "import 'package:anime_waifu/utils/app_logger.dart';\n" + content

    content = re.sub(
        r'catch\s*\(\s*e\s*\)\s*\{(?!\s*AppLogger)', 
        r'catch (e, st) {\n      AppLogger.error(\'Error in ' + os.path.basename(path).replace('.dart', '') + r'\', error: e, stackTrace: st);', 
        content
    )
    content = re.sub(
        r'catch\s*\(\s*_\s*\)\s*\{(?!\s*AppLogger)', 
        r'catch (e, st) {\n      AppLogger.error(\'Error in ' + os.path.basename(path).replace('.dart', '') + r'\', error: e, stackTrace: st);', 
        content
    )

    # Pass 4: i18n
    # Add // TODO(i18n): extract string before Text('...')
    content = re.sub(r"([ \t]+)(Text\(\s*'[a-zA-Z0-9_ -]+')", r"\1// TODO(i18n): extract string\n\1\2", content)
    content = re.sub(r"([ \t]+)(Text\(\s*\"[a-zA-Z0-9_ -]+\"\))", r"\1// TODO(i18n): extract string\n\1\2", content)
    
    # Pass 1: explicit casts instead of implicit from dynamic
    # E.g. jsonDecode(...) as Map<String, dynamic>
    content = re.sub(r'jsonDecode\(([^)]+)\);', r'jsonDecode(\1) as Map<String, dynamic>;', content)

    with open(path, 'w') as f:
        f.write(content)

    print(f"Processed {path}")

for f in files:
    process_file(f)
