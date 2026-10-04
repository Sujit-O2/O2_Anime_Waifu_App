import re
import os

def fix_file(filepath):
    if not os.path.exists(filepath):
        return
        
    with open(filepath, 'r') as f:
        content = f.read()
        
    # Replace catch (e) { if (kDebugMode) AppLogger.debug(...) } with catch (e, st) { AppLogger.error(...) }
    # Let's do a naive replace:
    content = re.sub(
        r"catch\s*\(([^,)]+)\)\s*\{\s*if\s*\(kDebugMode\)\s*AppLogger\.debug\('[^']+',\s*(.*?)\);\s*\}",
        r"catch (\1, st) {\n      AppLogger.error('Catch error', error: \1, stackTrace: st);\n    }",
        content,
        flags=re.DOTALL
    )

    # For catch (_) { in life_os_dashboard.dart and companion_selection_page
    content = re.sub(
        r"catch\s*\(\_\)\s*\{",
        r"catch (e, st) {\n      AppLogger.warning('Ignored exception', error: e, stackTrace: st);",
        content
    )
    
    with open(filepath, 'w') as f:
        f.write(content)

for f in [
    'lib/screens/utilities/companion_selection_page.dart',
    'lib/screens/utilities/life_os_dashboard.dart',
    'lib/screens/wellness/calorie_tracker_page.dart',
    'lib/screens/wellness/habit_tracker_page.dart'
]:
    fix_file(f)

