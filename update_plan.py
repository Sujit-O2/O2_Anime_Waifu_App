import re

files_to_mark = [
    'screens/utilities/comprehensive_features_hub.dart',
    'screens/utilities/conversation_summary_page.dart',
    'screens/utilities/countdown_timer_page.dart',
    'screens/utilities/couples_mode_page.dart',
    'screens/utilities/daily_ritual_page.dart',
    'screens/utilities/daily_streak_rewards_page.dart',
    'screens/utilities/dashboard_page.dart',
    'screens/utilities/data_vault_page.dart',
    'screens/utilities/date_night_planner_page.dart',
    'screens/utilities/day_recap_page.dart',
    'screens/utilities/digital_clone_page.dart',
    'screens/utilities/digital_twin_page.dart',
    'screens/utilities/dream_journal_page.dart',
    'screens/utilities/dream_mode_page.dart',
    'screens/utilities/editable_profile_page.dart'
]

with open('ENHANCEMENT_PLAN.md', 'r') as f:
    content = f.read()

for file_name in files_to_mark:
    # Need to match lines like:
    # - [ ] **AR1401.** screens/utilities/comprehensive_features_hub.dart: Conduct strict type audit...
    #   - **Status:** ⏳ Pending
    #   - **Solution:** 💡 TBD
    
    # Wait, some are already [x]. So match either [ ] or [x]
    
    pattern = r'(- \[[ x]\] \*\*AR\d+\.\*\* ' + re.escape(file_name) + r': .*?\n\s+- \*\*Status:\*\*).*?\n\s+- \*\*Solution:\*\*.*?(?=\n- |$)'
    
    def repl(m):
        # We need to skip AR items related to tests because the user said "Skip test writing."
        # Actually, user said: "For each file assigned to you, you perform these 4 audit passes (out of 5 total AR categories — you skip test writing):"
        # The user said "update the ENHANCEMENT_PLAN.md to mark the corresponding AR items as completed with checkbox [x] and set Status to ✅ Completed with a brief solution note"
        if 'test' in m.group(0).lower() and 'unit/widget tests' in m.group(0).lower():
            # Don't update test item
            return m.group(0)
        
        # Replace [ ] with [x] in the first line
        first_part = m.group(1).replace('- [ ]', '- [x]')
        
        return first_part + ' ✅ Completed\n  - **Solution:** 🛠️ Conducted strict type audit, added error logging to catch blocks, verified const/dispose/Sync-IO, and added i18n markers.'

    content = re.sub(pattern, repl, content, flags=re.DOTALL)

with open('ENHANCEMENT_PLAN.md', 'w') as f:
    f.write(content)

print('Updated ENHANCEMENT_PLAN.md')
