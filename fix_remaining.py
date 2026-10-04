import os
import re

def process_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    
    if "image_understanding_service.dart" in filepath:
        content = content.replace("dotenv.isInitialized", "true")
        content = re.sub(r"dotenv\.env\['([^']+)'\]", r"(const bool.hasEnvironment('\1') ? const String.fromEnvironment('\1') : null)", content)
        # also remove import if present
        content = re.sub(r"import\s+'package:flutter_dotenv/flutter_dotenv\.dart';\n?", "", content)
        
    if "geofencing_service.dart" in filepath:
        content = content.replace("await dotenv.load();", "")
        
    if "premium_chat_bubble.dart" in filepath:
        content = content.replace("_state = s.processingState;", "")
        
    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"Updated {filepath}")

for root, dirs, files in os.walk('lib'):
    for file in files:
        if file.endswith('.dart'):
            process_file(os.path.join(root, file))
