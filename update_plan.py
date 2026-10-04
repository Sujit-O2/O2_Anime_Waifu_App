import re

plan_path = "/home/sujit-02/CODE_ALL_PRJ/O2_Anime_Waifu_App/ENHANCEMENT_PLAN.md"
with open(plan_path, 'r') as f:
    content = f.read()

# Files we processed:
processed_files = [
    "screens/media/watch_history_page.dart",
    "screens/media/watchlist_page.dart",
]

# We need to mark AR audit items for these files as ✅ Completed except the tests one.
for file in processed_files:
    # Find all AR items for this file
    pattern = r"(- \[ \]) (\*\*AR\d+\.\*\* " + re.escape(file) + r":.*?)\n(\s+- \*\*Status:\*\* )⏳ Pending\n(\s+- \*\*Solution:\*\* )💡 TBD"
    
    def replacer(match):
        item_text = match.group(2)
        if "Write comprehensive unit/widget tests" in item_text:
            return match.group(0) # skip test writing
        else:
            return f"- [x] {item_text}\n{match.group(3)}✅ Completed\n{match.group(4)}🛠️ Audited file for type strictness, empty catches, consts/dispose, and i18n."
            
    content = re.sub(pattern, replacer, content)

with open(plan_path, 'w') as f:
    f.write(content)

print("Updated ENHANCEMENT_PLAN.md for processed files.")
