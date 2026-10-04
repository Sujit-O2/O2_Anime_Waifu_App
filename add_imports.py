import os
import re

files_to_process = [
    "lib/screens/media/watch_history_page.dart",
    "lib/screens/media/watchlist_page.dart",
    "lib/screens/media/web_streamers_hub_page.dart",
    "lib/screens/memory_ai/conversation_bookmarks_page.dart",
    "lib/screens/memory_ai/emotion_memory_timeline_page.dart",
    "lib/screens/memory_ai/enhanced_dream_journal_page.dart",
    "lib/screens/memory_ai/relationship_heatmap_page.dart",
    "lib/screens/memory_ai/smart_photo_memory_page.dart",
    "lib/screens/memory_ai/voice_clone_training_page.dart",
    "lib/screens/network/internet_doctor_page.dart",
    "lib/screens/productivity/academic_research_page.dart",
    "lib/screens/productivity/code_review_helper_page.dart",
    "lib/screens/productivity/meeting_intelligence_page.dart",
    "lib/screens/productivity/project_management_page.dart",
    "lib/screens/rituals/checkin_streak_page.dart"
]

base_dir = "/home/sujit-02/CODE_ALL_PRJ/O2_Anime_Waifu_App"

for rel_path in files_to_process:
    full_path = os.path.join(base_dir, rel_path)
    if not os.path.exists(full_path):
        continue
    
    with open(full_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    if "AppLogger.error" in content and "import 'package:anime_waifu/utils/app_logger.dart';" not in content:
        # Find first import and add it there
        content = re.sub(r"(import '.*?;)", r"\1\nimport 'package:anime_waifu/utils/app_logger.dart';", content, count=1)
        
        with open(full_path, 'w', encoding='utf-8') as f:
            f.write(content)
print("Added imports if needed.")
