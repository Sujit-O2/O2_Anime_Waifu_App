#!/bin/bash
cat << 'INNER_EOF' > replacement.txt
  Future<void> loadPersistedState() async {
    try {
      final state = await _storageRepo.loadChatPersistedState();
      idleTimerEnabled = state['idle_timer_enabled'] as bool;
      idleDurationSeconds = state['idle_duration_seconds'] as int;
      proactiveIntervalSeconds = state['proactive_interval_seconds'] as int;
      proactiveEnabled = state['proactive_enabled'] as bool;
      proactiveRandomEnabled = state['proactive_random_enabled'] as bool;
      _selectedPersona = state['selected_persona_v1'] as String;
      _sleepModeEnabled = state['sleep_mode_enabled_v1'] as bool;
      notifyListeners();
    } catch (e, st) {
      AppLogger.error('ChatProvider', 'Failed to load persisted state', e, st);
    }
  }
INNER_EOF

# we can use replace_file_content or a quick python script
cat << 'PYTHON' > patch.py
import re
with open("lib/core/providers/chat_provider.dart", "r") as f:
    content = f.read()

pattern = re.compile(r'  Future<void> loadPersistedState\(\) async \{.*?\n  \}', re.DOTALL)
with open("replacement.txt", "r") as f:
    replacement = f.read()

content = pattern.sub(replacement, content)
with open("lib/core/providers/chat_provider.dart", "w") as f:
    f.write(content)
PYTHON
python3 patch.py
