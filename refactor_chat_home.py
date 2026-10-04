import re

file_path = 'lib/screens/chat/chat_home_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Replace method calls
content = content.replace('_containsLoveDeclaration(', 'ChatController.containsLoveDeclaration(')
content = content.replace('_detectTopic(', 'ChatController.detectTopic(')
content = content.replace('_buildFastGreetingReply(', 'ChatController.buildFastGreetingReply(')
content = content.replace('_emotionName(', 'ChatController.emotionName(')
content = content.replace('_pendingEntryKey(', 'ChatController.pendingEntryKey(')

# Delete _containsLoveDeclaration implementation
content = re.sub(r'  bool _containsLoveDeclaration\(String text\) \{.*?return false;\n  \}\n', '', content, flags=re.DOTALL)

# Delete _detectTopic implementation
content = re.sub(r'  String _detectTopic\(String text\) \{.*?return \'general\';\n  \}\n', '', content, flags=re.DOTALL)

# Delete _buildFastGreetingReply implementation
content = re.sub(r'  String _buildFastGreetingReply\(String text\) \{.*?return \'\';\n  \}\n', '', content, flags=re.DOTALL)

# Delete _emotionName implementation
content = re.sub(r'  String _emotionName\(EmotionBubbleTheme theme\) \{.*?return \'unknown\';\n    \}\n  \}\n', '', content, flags=re.DOTALL)

# Delete _pendingEntryKey implementation
content = re.sub(r'  String _pendingEntryKey\(Map<String, String> entry\) \{.*?\}\n', '', content, flags=re.DOTALL)

with open(file_path, 'w') as f:
    f.write(content)
