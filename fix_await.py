import os
import re

files_to_audit = [
    "lib/screens/utilities/black_box_page.dart",
    "lib/screens/utilities/book_recommender_page.dart",
    "lib/screens/utilities/bucket_list_page.dart",
    "lib/screens/utilities/character_database_page.dart",
    "lib/screens/utilities/chat_analytics_page.dart",
    "lib/screens/utilities/chat_search_page.dart",
    "lib/screens/utilities/chat_share_export_page.dart",
    "lib/screens/utilities/chat_statistics_page.dart",
    "lib/screens/utilities/clipboard_manager_page.dart",
    "lib/screens/utilities/cloud_sync_page.dart",
    "lib/screens/utilities/code_reviewer_page.dart",
    "lib/screens/utilities/cognitive_load_detector_page.dart",
    "lib/screens/utilities/commands_page.dart",
    "lib/screens/utilities/companion_builder_page.dart",
    "lib/screens/utilities/companion_selection_page.dart"
]

for f in files_to_audit:
    if os.path.exists(f):
        with open(f, 'r') as file:
            c = file.read()
        c = re.sub(r'await([A-Z])', r'await \1', c)
        with open(f, 'w') as file:
            file.write(c)

