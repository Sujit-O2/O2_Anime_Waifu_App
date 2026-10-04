import os
import re

files = [
    'lib/screens/utilities/features_page.dart',
    'lib/screens/utilities/chat_statistics_page.dart',
    'lib/screens/utilities/daily_ritual_page.dart',
    'lib/screens/utilities/companion_selection_page.dart',
    'lib/screens/utilities/life_os_dashboard.dart',
    'lib/screens/utilities/commands_page.dart',
    'lib/screens/wellness/breathing_page.dart',
    'lib/screens/wellness/calorie_tracker_page.dart',
    'lib/screens/wellness/habit_tracker_page.dart'
]

def add_i18n(filepath):
    if not os.path.exists(filepath):
        return
    
    with open(filepath, 'r') as f:
        lines = f.readlines()
        
    out_lines = []
    
    # We will look for simple patterns like `Text('Something'` or `Text("Something"` 
    # or `title: Text(` followed by `'Something'` on next line.
    
    i = 0
    while i < len(lines):
        line = lines[i]
        
        # skip if already has TODO(i18n)
        if 'TODO(i18n)' in line:
            out_lines.append(line)
            i += 1
            continue
            
        # check if line contains a Text('...')
        # regex: Text\(\s*['"][a-zA-Z]
        if re.search(r"Text\(\s*['\"][A-Z0-9a-z]", line):
            # prepend comment
            indent = len(line) - len(line.lstrip())
            out_lines.append(' ' * indent + '// TODO(i18n): extract string\n')
            out_lines.append(line)
        # check if line is like Text( and next line is a string
        elif re.search(r"Text\(\s*$", line) and i+1 < len(lines) and re.search(r"^\s*['\"][A-Z0-9a-z]", lines[i+1]):
            indent = len(lines[i+1]) - len(lines[i+1].lstrip())
            out_lines.append(line)
            out_lines.append(' ' * indent + '// TODO(i18n): extract string\n')
            out_lines.append(lines[i+1])
            i += 1
        elif re.search(r"SnackBar\(\s*content:\s*Text\(\s*['\"][A-Z0-9a-z]", line):
            indent = len(line) - len(line.lstrip())
            out_lines.append(' ' * indent + '// TODO(i18n): extract string\n')
            out_lines.append(line)
        else:
            out_lines.append(line)
            
        i += 1
        
    new_content = ''.join(out_lines)
    
    # fix catch blocks
    new_content = re.sub(r'catch\s*\(([^,)]+)\)\s*\{\s*\}', 
                         r"catch (\1, st) { AppLogger.error('Exception caught', error: \1, stackTrace: st); }", new_content)
    new_content = re.sub(r'catch\s*\(\_\)\s*\{\s*\}', 
                         r"catch (e, st) { AppLogger.error('Exception caught', error: e, stackTrace: st); }", new_content)
                         
    # If AppLogger added, make sure it's imported
    if 'AppLogger.error' in new_content and 'app_logger.dart' not in new_content:
        # find last import
        import_idx = new_content.rfind("import '")
        if import_idx != -1:
            end_of_import = new_content.find(";\n", import_idx)
            new_content = new_content[:end_of_import+2] + "import 'package:anime_waifu/utils/app_logger.dart';\n" + new_content[end_of_import+2:]

    with open(filepath, 'w') as f:
        f.write(new_content)

for f in files:
    add_i18n(f)

