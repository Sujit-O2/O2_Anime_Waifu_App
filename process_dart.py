import os

files = [
    "lib/screens/games/memory_match_page.dart",
    "lib/screens/games/mini_games_page.dart",
    "lib/screens/games/never_have_i_ever_page.dart",
    "lib/screens/games/null_zone_page.dart",
    "lib/screens/games/number_guesser_page.dart",
    "lib/screens/games/orbital_strike_page.dart",
    "lib/screens/games/phantom_echo_page.dart",
    "lib/screens/games/quantum_leap_page.dart",
    "lib/screens/games/relationship_trivia_page.dart",
    "lib/screens/games/rhythm_game_page.dart",
    "lib/screens/games/rock_paper_scissors_page.dart",
    "lib/screens/games/roleplay_scenario_page.dart",
    "lib/screens/games/snake_game_page.dart",
    "lib/screens/games/spinner_wheel_page.dart",
    "lib/screens/games/story_adventure_page.dart"
]

import re

def process_file(path):
    if not os.path.exists(path):
        return
    with open(path, 'r') as f:
        content = f.read()

    orig_content = content
    
    # 1. Type Audit
    content = content.replace("final tokens = context.appTokens;", "final AppDesignTokens tokens = context.appTokens;")
    content = content.replace("final theme = Theme.of(context);", "final ThemeData theme = Theme.of(context);")

    # 2. empty catch
    content = re.sub(r'catch\s*\(\s*_\s*\)\s*\{\s*\}', r"catch (e, st) { AppLogger.error('Ignored error', error: e, stackTrace: st); }", content)
    content = re.sub(r'catch\s*\(\s*([a-zA-Z0-9_]+)\s*\)\s*\{\s*\}', r"catch (\1, st) { AppLogger.error('\1', error: \1, stackTrace: st); }", content)

    # 3. Add AppLogger if needed
    if 'AppLogger.error' in content and 'app_logger.dart' not in content:
        content = "import 'package:anime_waifu/utils/app_logger.dart';\n" + content
    
    if 'AppDesignTokens' in content and 'app_themes.dart' not in content:
        content = "import 'package:anime_waifu/config/app_themes.dart';\n" + content

    # 4. i18n
    # Look for Text('...') or const Text('...')
    # We will use regex to find Text('...') or Text("...") but not TextStyle
    content = re.sub(r"([^\w])(Text\s*\(\s*'[^\']+'[^)]*\))", r"\1\2 /* TODO(i18n) */", content)
    content = re.sub(r'([^\w])(Text\s*\(\s*"[^"]+"[^)]*\))', r'\1\2 /* TODO(i18n) */', content)

    with open(path, 'w') as f:
        f.write(content)

for f in files:
    process_file(f)

print("Done processing dart files.")
