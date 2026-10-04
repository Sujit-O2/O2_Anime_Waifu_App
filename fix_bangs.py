import os
import re

files = [
    'lib/screens/utilities/companion_selection_page.dart',
    'lib/screens/utilities/life_os_dashboard.dart',
    'lib/screens/wellness/habit_tracker_page.dart'
]

def fix_file(filepath):
    if not os.path.exists(filepath): return
    with open(filepath, 'r') as f: content = f.read()
    
    # widget.onComplete!() -> widget.onComplete?.call()
    content = content.replace('widget.onComplete!();', 'widget.onComplete?.call();')
    
    # _proactiveMsg! -> (_proactiveMsg ?? '')
    content = content.replace('_proactiveMsg!', "(_proactiveMsg ?? '')")
    
    # streak = _streakCache[cacheKey]!; -> streak = _streakCache[cacheKey] ?? 0;
    content = content.replace('streak = _streakCache[cacheKey]!;', 'streak = _streakCache[cacheKey] ?? 0;')
    
    with open(filepath, 'w') as f: f.write(content)

for f in files: fix_file(f)

