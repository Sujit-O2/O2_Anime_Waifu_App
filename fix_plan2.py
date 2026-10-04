import re

md_path = "ENHANCEMENT_PLAN.md"
with open(md_path, 'r') as f:
    lines = f.readlines()

files = [
    "screens/games/memory_match_page.dart",
    "screens/games/mini_games_page.dart",
    "screens/games/never_have_i_ever_page.dart",
    "screens/games/null_zone_page.dart",
    "screens/games/number_guesser_page.dart",
    "screens/games/orbital_strike_page.dart",
    "screens/games/phantom_echo_page.dart",
    "screens/games/quantum_leap_page.dart",
    "screens/games/relationship_trivia_page.dart",
    "screens/games/rhythm_game_page.dart",
    "screens/games/rock_paper_scissors_page.dart",
    "screens/games/roleplay_scenario_page.dart",
    "screens/games/snake_game_page.dart",
    "screens/games/spinner_wheel_page.dart",
    "screens/games/story_adventure_page.dart"
]

out = []
i = 0
while i < len(lines):
    line = lines[i]
    matched = False
    for f in files:
        if f in line and "- [ ] **AR" in line:
            # We found a target AR
            out.append(line.replace('- [ ]', '- [x]'))
            i += 1
            # Next line should be Status
            if i < len(lines) and "**Status:**" in lines[i]:
                out.append("  - **Status:** ✅ Completed\n")
                i += 1
            if i < len(lines) and "**Solution:**" in lines[i]:
                out.append("  - **Solution:** 🛠️ Audited and fixed types, i18n strings, catch blocks, and consts.\n")
                i += 1
            matched = True
            break
    if not matched:
        out.append(line)
        i += 1

with open(md_path, 'w') as f:
    f.writelines(out)

print("Plan updated.")
