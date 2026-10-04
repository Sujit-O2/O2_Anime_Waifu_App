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
    
    # Fix the AppLogger calls
    # We replaced with AppLogger.error('Caught error', error: e, stackTrace: st);
    # Change to: AppLogger.error('Error', 'Exception caught', e, st);
    
    content = content.replace("AppLogger.error('Caught error', error: e, stackTrace: st);", "AppLogger.error('Error', 'Exception caught', e, st);")
    content = content.replace("AppLogger.error('Error', error: e, stackTrace: st);", "AppLogger.error('Error', 'Exception caught', e, st);")
    
    if content != original_content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"Updated logger arguments for {filepath}")
