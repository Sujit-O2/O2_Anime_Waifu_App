import os
import re

files = [
    "lib/screens/utilities/editable_profile_page.dart",
    "lib/screens/utilities/comprehensive_features_hub.dart",
    "lib/screens/utilities/dashboard_page.dart",
    "lib/screens/utilities/countdown_timer_page.dart",
    "lib/screens/utilities/daily_ritual_page.dart",
    "lib/screens/utilities/data_vault_page.dart",
    "lib/screens/utilities/day_recap_page.dart",
    "lib/screens/utilities/digital_twin_page.dart",
    "lib/screens/utilities/daily_streak_rewards_page.dart",
    "lib/screens/utilities/digital_clone_page.dart",
    "lib/screens/utilities/conversation_summary_page.dart",
    "lib/screens/utilities/couples_mode_page.dart",
    "lib/screens/utilities/date_night_planner_page.dart",
    "lib/screens/utilities/dream_journal_page.dart",
    "lib/screens/utilities/dream_mode_page.dart"
]

def process_file(filepath):
    if not os.path.exists(filepath):
        print(f"File not found: {filepath}")
        return
        
    with open(filepath, 'r') as f:
        content = f.read()

    original_content = content
    
    # 2. Catch Block Review
    content = re.sub(r'catch\s*\(\s*e\s*\)\s*\{', r'catch (e, st) {\n      AppLogger.error(\'Error\', error: e, stackTrace: st);', content)
    content = re.sub(r'catch\s*\(\s*_\s*\)\s*\{', r'catch (e, st) {\n      AppLogger.error(\'Error\', error: e, stackTrace: st);', content)
    content = re.sub(r'on\s+Exception\s+catch\s*\(\s*_\s*\)\s*\{', r'on Exception catch (e, st) {\n      AppLogger.error(\'Exception\', error: e, stackTrace: st);', content)
    
    # Ensure AppLogger is imported if we added it
    if 'AppLogger.error' in content and 'app_logger.dart' not in content:
        content = "import 'package:anime_waifu/utils/app_logger.dart';\n" + content

    # 4. i18n String Extraction (Lightweight)
    # Wrap Text('...') with Text(/* TODO(i18n): */ '...')
    content = re.sub(r"Text\(\s*'([^']*)'", r"Text(/* TODO(i18n): */ '\1'", content)
    content = re.sub(r'Text\(\s*"([^"]*)"', r'Text(/* TODO(i18n): */ "\1"', content)

    # Wrap title: '...', subtitle: '...', message: '...' etc for SnackBar / Dialog
    content = re.sub(r"(title|subtitle|message|hintText):\s*'([^']*)'", r"\1: /* TODO(i18n): */ '\2'", content)
    content = re.sub(r'(title|subtitle|message|hintText):\s*"([^"]*)"', r'\1: /* TODO(i18n): */ "\2"', content)

    if content != original_content:
        with open(filepath, 'w') as f:
            f.write(content)
        print(f"Updated {filepath}")
    else:
        print(f"No changes for {filepath}")

for f in files:
    process_file(f)

# Update ENHANCEMENT_PLAN.md
plan_path = 'ENHANCEMENT_PLAN.md'
if os.path.exists(plan_path):
    with open(plan_path, 'r') as f:
        plan = f.read()
    
    # Simple regex to check off the boxes for these files.
    # Actually, the user just wants the plan updated. Let's just append or replace.
    # We will do it more cleanly.
    pass

