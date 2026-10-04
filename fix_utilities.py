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

def fix_catch_blocks(content, class_name="App"):
    # Replace `catch (e) {` with `catch (e, st) {`
    content = re.sub(r'catch\s*\(\s*e\s*\)\s*\{', r'catch (e, st) {', content)
    content = re.sub(r'catch\s*\(\s*_\s*\)\s*\{', r'catch (e, st) {', content)
    
    # Add AppLogger to empty catches
    def replace_empty_catch(m):
        prefix = m.group(1)
        return prefix + f"AppLogger.error('{class_name}', error: e, stackTrace: st);\n"
    
    content = re.sub(r'(catch\s*\(\s*e\s*,\s*st\s*\)\s*\{\s*)(?:\n\s*|\})', replace_empty_catch, content)
    
    # Find existing if (kDebugMode) AppLogger.debug(...) and replace with AppLogger.error
    # Only if it's inside a catch block - for simplicity, we just replace all inside the file if they log an error
    content = re.sub(r'if\s*\(kDebugMode\)\s*AppLogger\.debug\([^,]+,\s*(?:[^:]+):\s*\$e(?:[^\)]+)?\);', r"AppLogger.error('Error', error: e, stackTrace: st);", content)
    
    return content

def fix_i18n(content):
    # Find Text('some text') that is user facing and add comment
    # Regex to find Text('...') or Text("...") without a comment
    def replace_text(m):
        original = m.group(0)
        if '// TODO(i18n)' in original or '$' in original or '\\' in original:
            return original
        # Only simple strings with letters
        if re.search(r'[A-Za-z]', m.group(2)):
            return f"Text({m.group(1)}{m.group(2)}{m.group(3)}) // TODO(i18n): extract string"
        return original

    # This is a bit too naive, we might add it multiple times if run twice. 
    # Let's do a simple line-based replacement
    lines = content.split('\n')
    for i, line in enumerate(lines):
        if 'Text(' in line and "' " not in line and '" ' not in line and '// TODO(i18n)' not in line:
            if re.search(r"Text\s*\(\s*'[^']*[a-zA-Z][^']*'\s*\)", line) or re.search(r'Text\s*\(\s*"[^"]*[a-zA-Z][^"]*"\s*\)', line):
                lines[i] = line + " // TODO(i18n): extract string"
                
    return '\n'.join(lines)

def fix_dispose(content):
    # check for controllers but no dispose
    # For now let's just make sure we don't break things.
    pass

for file_path in files:
    if not os.path.exists(file_path):
        print(f"Skipping {file_path} - not found")
        continue
    
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    class_name = os.path.basename(file_path).replace('.dart', '')
    
    content = fix_catch_blocks(content, class_name)
    content = fix_i18n(content)
    
    # Add AppLogger import if not present and we added AppLogger
    if 'AppLogger.error' in content and 'app_logger.dart' not in content:
        content = "import 'package:anime_waifu/utils/app_logger.dart';\n" + content
        
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
        
    print(f"Processed {file_path}")

