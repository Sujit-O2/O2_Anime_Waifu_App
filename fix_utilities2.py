import os
import re

files = [
    "lib/screens/utilities/second_brain_page.dart",
    "lib/screens/utilities/secret_notes_page.dart",
    "lib/screens/utilities/self_improvement_page.dart",
    "lib/screens/utilities/shared_bucket_list_page.dart",
    "lib/screens/utilities/smart_mood_journal_page.dart",
    "lib/screens/utilities/smart_onboarding.dart",
    "lib/screens/utilities/smart_scanner_page.dart",
    "lib/screens/utilities/star_map_page.dart",
    "lib/screens/utilities/stats_habits_page.dart",
    "lib/screens/utilities/tarot_reading_page.dart",
    "lib/screens/utilities/task_executor_page.dart",
    "lib/screens/utilities/theme_accent_page.dart",
    "lib/screens/utilities/theme_switcher_page.dart",
    "lib/screens/utilities/thought_capture_page.dart",
    "lib/screens/utilities/thought_to_text_page.dart"
]

for file_path in files:
    if not os.path.exists(file_path):
        continue
    
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    # Fix the duplicate AppLogger.error
    content = re.sub(r"catch \(e, st\) \{AppLogger\.error\('[^']+', error: e, stackTrace: st\);\nAppLogger\.error\('Error', error: e, stackTrace: st\);\n\s*\}", r"catch (e, st) {\n        AppLogger.error('utilities_page', error: e, stackTrace: st);\n      }", content)
    
    # Also we didn't add i18n everywhere properly, but let's check
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)

