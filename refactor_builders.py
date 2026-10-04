import re

file_path = 'lib/screens/chat/chat_home_page.dart'
with open(file_path, 'r') as f:
    content = f.read()

# Replace _buildDeleteActionBar call
new_delete_action = """ChatUiHelpers.buildDeleteActionBar(
                    context: context,
                    selectedCount: _selectedMessageIds.length,
                    onCancel: () {
                      setState(() {
                        _isMultiSelectMode = false;
                        _selectedMessageIds.clear();
                      });
                    },
                    onDelete: _deleteSelectedMessages,
                  )"""
content = content.replace('_buildDeleteActionBar()', new_delete_action)

# Delete _buildDeleteActionBar implementation
content = re.sub(r'  Widget _buildDeleteActionBar\(\) \{.*?\}\n\n', '', content, flags=re.DOTALL)

# Replace _buildNavBody call
new_nav_body = """ChatUiHelpers.buildNavBody(
                            context: context,
                            navIndex: _navIndex,
                            avatarArea: _buildAvatarArea(),
                            chatList: _buildChatList(),
                            inputArea: _buildInputArea(),
                            showScrollToBottom: _showScrollToBottom,
                            onScrollToBottom: _scrollToBottom,
                            notificationsPage: _buildNotificationsPage(),
                            featuresHubPage: FeaturesHubPage(
                              onBack: () {
                                setState(() {
                                  _navIndex = 0;
                                });
                              },
                              onOpenCloudinary: () {
                                setState(() {
                                  _navIndex = 12;
                                });
                              },
                            ),
                            settingsPage: _buildSettingsPage(),
                            themesPage: const ThemesPage(),
                            devConfigPage: _buildDevConfigPage(),
                            debugPage: _buildDebugPage(),
                            aboutPage: _buildAboutPage(),
                            comingSoonPage: _buildComingSoonPage(),
                          )"""
content = content.replace('_buildNavBody()', new_nav_body)

# Delete _buildNavBody implementation
# wait, it is a very long method. Let's find its end.
# Widget _buildNavBody() { ... }
# it goes all the way to around line 6660
# I will use a custom function to match braces
def delete_method(source, method_signature):
    start = source.find(method_signature)
    if start == -1: return source
    
    # find first brace
    brace_start = source.find('{', start)
    brace_count = 1
    idx = brace_start + 1
    while brace_count > 0 and idx < len(source):
        if source[idx] == '{': brace_count += 1
        elif source[idx] == '}': brace_count -= 1
        idx += 1
    
    return source[:start] + source[idx:]

content = delete_method(content, "  Widget _buildDeleteActionBar() {")
content = delete_method(content, "  Widget _buildNavBody() {")

with open(file_path, 'w') as f:
    f.write(content)
