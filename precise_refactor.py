import re

file_path = 'lib/screens/chat/chat_home_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# 1. Replace static methods calls (ensure we only match calls, not definitions)
# But we can just replace the strings, since the definitions have types/braces.
# Actually, the definitions are:
# bool _containsLoveDeclaration(String text) {
# String _detectTopic(String text) {
# String _buildFastGreetingReply(String text) {
# String _emotionName(EmotionBubbleTheme theme) {
# String _pendingEntryKey(Map<String, String> entry) {

content = content.replace('_containsLoveDeclaration(lastUserMsg.content)', 'ChatController.containsLoveDeclaration(lastUserMsg.content)')
content = content.replace('_detectTopic(message.content)', 'ChatController.detectTopic(message.content)')
content = content.replace('_buildFastGreetingReply(text)', 'ChatController.buildFastGreetingReply(text)')
content = content.replace('_emotionName(emotion)', 'ChatController.emotionName(emotion)')
content = content.replace('_pendingEntryKey(parsed)', 'ChatController.pendingEntryKey(parsed)')

# delete implementations
content = re.sub(r'  bool _containsLoveDeclaration\(String text\) \{.*?return false;\n  \}\n', '', content, flags=re.DOTALL)
content = re.sub(r'  String _detectTopic\(String text\) \{.*?return \'general\';\n  \}\n', '', content, flags=re.DOTALL)
content = re.sub(r'  String _buildFastGreetingReply\(String text\) \{.*?return \'\';\n  \}\n', '', content, flags=re.DOTALL)
content = re.sub(r'  String _emotionName\(EmotionBubbleTheme theme\) \{.*?return \'unknown\';\n    \}\n  \}\n', '', content, flags=re.DOTALL)
content = re.sub(r'  String _pendingEntryKey\(Map<String, String> entry\) \{.*?\}\n', '', content, flags=re.DOTALL)


# 2. Replace _buildDeleteActionBar call
# find exactly `if (_isMultiSelectMode) _buildDeleteActionBar(),`
new_delete_action = """if (_isMultiSelectMode)
                    ChatUiHelpers.buildDeleteActionBar(
                      context: context,
                      selectedCount: _selectedMessageIds.length,
                      onCancel: () {
                        setState(() {
                          _isMultiSelectMode = false;
                          _selectedMessageIds.clear();
                        });
                      },
                      onDelete: _deleteSelectedMessages,
                    ),"""
content = content.replace('if (_isMultiSelectMode) _buildDeleteActionBar(),', new_delete_action)

# delete _buildDeleteActionBar implementation
# It starts at: `  Widget _buildDeleteActionBar() {`
def delete_method(source, method_signature):
    start = source.find(method_signature)
    if start == -1: return source
    
    brace_start = source.find('{', start)
    brace_count = 1
    idx = brace_start + 1
    while brace_count > 0 and idx < len(source):
        if source[idx] == '{': brace_count += 1
        elif source[idx] == '}': brace_count -= 1
        idx += 1
    
    # remove trailing newline
    if idx < len(source) and source[idx] == '\n': idx += 1
    if idx < len(source) and source[idx] == '\n': idx += 1
    
    return source[:start] + source[idx:]

content = delete_method(content, "  Widget _buildDeleteActionBar() {")

# 3. Replace _buildNavBody call
# find exactly `return _buildNavBody();`
new_nav_body = """return ChatUiHelpers.buildNavBody(
                            context: context,
                            navIndex: _navIndex,
                            avatarArea: _buildAvatarArea(),
                            chatList: _buildChatList(),
                            inputArea: _buildInputArea(),
                            showScrollToBottom: _showScrollToBottom,
                            onScrollToBottom: _scrollToBottom,
                            notificationsPage: _buildNotificationsPage(),
                            featuresHubPage: FeaturesHubPage(
                              onBack: () => setState(() => _navIndex = 0),
                              onOpenCloudinary: () => setState(() => _navIndex = 12),
                            ),
                            settingsPage: _buildSettingsPage(),
                            themesPage: const ThemesPage(),
                            devConfigPage: _buildDevConfigPage(),
                            debugPage: _buildDebugPage(),
                            aboutPage: _buildAboutPage(),
                            comingSoonPage: _buildComingSoonPage(),
                          );"""
content = content.replace('return _buildNavBody();', new_nav_body)

# delete _buildNavBody implementation
content = delete_method(content, "  Widget _buildNavBody() {")

with open(file_path, 'w') as f:
    f.write(content)
