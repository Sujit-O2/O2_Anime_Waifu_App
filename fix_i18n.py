import os
import re

files_to_audit = [
    "lib/screens/ai_tools/ai_debug_panel_page.dart",
    "lib/screens/ai_tools/ai_personality_modes_page.dart",
    "lib/screens/ai_tools/code_generator_page.dart",
    "lib/screens/ai_tools/dream_interpreter_page.dart",
    "lib/screens/ai_tools/journaling_assistant_page.dart",
    "lib/screens/ai_tools/language_translator_page.dart",
    "lib/screens/ai_tools/life_advice_page.dart",
    "lib/screens/ai_tools/manga_translator_page.dart",
    "lib/screens/ai_tools/multi_turn_reasoning_page.dart",
    "lib/screens/ai_tools/poem_generator_page.dart",
    "lib/screens/ai_tools/recipe_recommender_page.dart",
    "lib/screens/ai_tools/relationship_advice_page.dart",
    "lib/screens/ai_tools/relationship_coach_page.dart",
    "lib/screens/ai_tools/writing_helper_page.dart",
    "lib/screens/battery/simulator_page.dart"
]

for filepath in files_to_audit:
    if not os.path.exists(filepath):
        continue
    
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original_content = content
    
    # Simple search for Text('Something') or Text("Something")
    # We will just inject a comment above it if it's not already there.
    # Actually it's safer to just prepend it.
    
    # We'll use regex to find Text('...')
    # This is a bit risky but we are doing lightweight extraction
    content = re.sub(r"(?<!// TODO\(i18n\): )\bText\(\s*['\"]([^'\"]+)['\"]\s*", r"// TODO(i18n): \1\n      Text('\1'", content)
    
    if content != original_content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"Updated i18n for {filepath}")
