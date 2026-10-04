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
        print(f"Skipping {filepath}, does not exist.")
        continue
    
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original_content = content
    
    # Add AppLogger import if not present and we need to use it
    if 'catch' in content and 'AppLogger' not in content:
        import_stmt = "import 'package:anime_waifu/utils/app_logger.dart';\n"
        if "import 'package:flutter/material.dart';" in content:
            content = content.replace("import 'package:flutter/material.dart';", import_stmt + "import 'package:flutter/material.dart';")
        else:
            content = import_stmt + content
            
    # Fix empty catch blocks
    content = re.sub(r'catch\s*\(\_\)\s*\{\s*\}', r"catch (e, st) { AppLogger.error('Caught error', error: e, stackTrace: st); }", content)
    content = re.sub(r'catch\s*\(e\)\s*\{\s*\}', r"catch (e, st) { AppLogger.error('Caught error', error: e, stackTrace: st); }", content)
    
    # Fix catch(e) that are not empty but don't have st
    # Actually this is a bit tricky, let's just do a simple replace for common patterns
    def replace_catch(match):
        return r"catch (e, st) { AppLogger.error('Error', error: e, stackTrace: st);"
        
    content = re.sub(r'catch\s*\(e\)\s*\{', r"catch (e, st) {\n      AppLogger.error('Error', error: e, stackTrace: st);", content)
    content = re.sub(r'catch\s*\(\_\)\s*\{', r"catch (e, st) {\n      AppLogger.error('Error', error: e, stackTrace: st);", content)
    
    if content != original_content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"Updated {filepath}")
