import os

files = [
    "lib/screens/utilities/emergency_sos_page.dart",
    "lib/screens/utilities/error_memory_page.dart",
    "lib/screens/utilities/export_chat_page.dart",
    "lib/screens/utilities/features_hub_page.dart",
    "lib/screens/utilities/features_page.dart",
    "lib/screens/utilities/file_intelligence_page.dart",
    "lib/screens/utilities/future_sim_page.dart",
    "lib/screens/utilities/future_simulation_page.dart",
    "lib/screens/utilities/gacha_page.dart",
    "lib/screens/utilities/geofencing_settings_page.dart",
    "lib/screens/utilities/goal_tracker_page.dart",
    "lib/screens/utilities/habit_streak_page.dart",
    "lib/screens/utilities/hub_page.dart",
    "lib/screens/utilities/hydration_tracker_page.dart",
    "lib/screens/utilities/image_pack_page.dart"
]

for f in files:
    path = os.path.join("/home/sujit-02/CODE_ALL_PRJ/O2_Anime_Waifu_App", f)
    if not os.path.exists(path): continue
    with open(path, 'r') as file:
        content = file.read()
    
    lines = content.split('\n')
    new_lines = []
    for i, line in enumerate(lines):
        if 'Text(' in line and '// TODO(i18n)' not in line:
            if i > 0 and '// TODO(i18n)' in lines[i-1]:
                pass
            else:
                indent = len(line) - len(line.lstrip())
                new_lines.append(' ' * indent + '// TODO(i18n): Wrap with AppLocalizations')
        
        if 'SnackBar(' in line and '// TODO(i18n)' not in line:
            if i > 0 and '// TODO(i18n)' in lines[i-1]:
                pass
            else:
                indent = len(line) - len(line.lstrip())
                new_lines.append(' ' * indent + '// TODO(i18n): Wrap with AppLocalizations')

        new_lines.append(line)
        
    with open(path, 'w') as file:
        file.write('\n'.join(new_lines))
