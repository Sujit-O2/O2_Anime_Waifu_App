# Remaining Issues - Quick Fix Guide

## ✅ FIXED (Just Now)
1. ✅ Added `searchDebounce` and `scrollThrottle` to PerformanceConfig
2. ✅ Added SharedPreferences import to constants.dart

## 🟡 MINOR ISSUES (Non-Breaking)

### Style Issues (16 warnings - auto-fixable)
- `prefer_single_quotes` - 12 instances in main.dart, offline_mode_service.dart
- `unnecessary_brace_in_string_interps` - 8 instances  
- Fix: Run `dart fix --apply`

### Unused Code (3 warnings)
- `_buildEmptyChatState` declared twice in main.dart (line 6249, 6258)
- `_showScrollToBottom` field could be final
- `_vaultQueue` field unused in firestore_service.dart
- Fix: Remove duplicate method, add `final` keyword

### Missing Imports (2 warnings)
- Unused import in conversation_summary_page.dart
- Unnecessary import in proactive_worker.dart  
- Fix: Remove unused imports

### Undefined References (3 errors - need attention)
- `_proactiveRandomIntervalOptionsSeconds` undefined in main_settings.dart (line 318)
  - Fix: Use `AppLimits.proactiveRandomIntervals` instead
- `Completer` and `unawaited` in firestore_service.dart
  - Fix: Add `import 'dart:async'` and `import 'package:flutter/foundation.dart'`

### Critical Errors (3 - need fixing)
1. **optimized_performance.dart:70** - `CupertinoPageTransitionsBuilder` isn't a class
   - Fix: Import `package:flutter/cupertino.dart`

2. **smart_study_page.dart:108** - `FilePicker.platform` undefined
   - Fix: Update to latest file_picker API

3. **error_boundary.dart:23** - `FlutterExceptionHandler` undefined
   - Fix: Remove or implement proper error boundary

## 🔧 Quick Fix Commands

```bash
# Auto-fix style issues
dart fix --apply

# Check remaining
flutter analyze
```

## Priority
1. Fix 3 critical errors (imports + API updates)
2. Fix undefined references (add imports)
3. Auto-fix style warnings
4. Clean up unused code

**Estimated Time:** 10-15 minutes
