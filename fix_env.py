import os
import re

def process_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    
    # Remove import
    content = re.sub(r"import\s+'package:flutter_dotenv/flutter_dotenv\.dart';[ \t]*\n?", "", content)
    
    # Replace dotenv.env['KEY']!
    content = re.sub(r"dotenv\.env\['([^']+)'\]\s*!", r"String.fromEnvironment('\1')", content)
    
    # Replace dotenv.env['KEY']
    content = re.sub(r"dotenv\.env\['([^']+)'\]", r"(const bool.hasEnvironment('\1') ? const String.fromEnvironment('\1') : null)", content)
    
    # Remove unused _state in premium_chat_bubble.dart
    if "premium_chat_bubble.dart" in filepath:
        content = re.sub(r"\s*ProcessingState _state = ProcessingState\.idle;\n", "\n", content)
    
    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"Updated {filepath}")

for root, dirs, files in os.walk('lib'):
    for file in files:
        if file.endswith('.dart'):
            process_file(os.path.join(root, file))
