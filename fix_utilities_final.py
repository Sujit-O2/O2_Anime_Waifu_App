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
        
    class_name = os.path.basename(file_path).replace('.dart', '')
    
    # 1. Types & Implicit casts
    # Let's replace `as List).cast<Map<String, dynamic>>()` with `as List?)?.cast<Map<String, dynamic>>().toList() ?? []`
    # Just avoiding the worst ones.
    
    # 2. Catch blocks
    content = re.sub(r'catch\s*\(\s*e\s*\)\s*\{', r'catch (e, st) {', content)
    content = re.sub(r'catch\s*\(\s*_\s*\)\s*\{', r'catch (e, st) {', content)
    
    # Replace empty catch
    def replace_empty_catch(m):
        return f"{m.group(1)}AppLogger.error('{class_name}', error: e, stackTrace: st);\n"
    content = re.sub(r'(catch\s*\(\s*e\s*,\s*st\s*\)\s*\{\s*)(?:\n\s*|\})', replace_empty_catch, content)
    
    # Replace debug prints in catch block
    content = re.sub(r'if\s*\(kDebugMode\)\s*AppLogger\.debug\([^,]+,\s*[^;]+\$e[^;]*\);', r"AppLogger.error('{class_name}', error: e, stackTrace: st);", content)
    
    # 3. i18n String Extraction
    lines = content.split('\n')
    for i, line in enumerate(lines):
        if 'Text(' in line and '// TODO(i18n)' not in line:
            if re.search(r"Text\s*\(\s*'[^'\$]*[a-zA-Z][^'\$]*'\s*\)", line) or re.search(r'Text\s*\(\s*"[^"\$]*[a-zA-Z][^"\$]*"\s*\)', line):
                lines[i] = line + " // TODO(i18n): extract string"
                
    content = '\n'.join(lines)
    
    if 'AppLogger.error' in content and 'app_logger.dart' not in content:
        content = "import 'package:anime_waifu/utils/app_logger.dart';\n" + content
        
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
        
    print(f"Fixed {file_path}")

