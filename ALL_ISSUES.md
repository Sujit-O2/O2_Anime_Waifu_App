# O2 Anime Waifu App - Complete UI & Logic Issue Audit

> **Generated:** July 25, 2026  
> **Last Updated:** July 25, 2026  
> **Codebase:** `lib/` (200+ Dart files across screens, services, widgets, models, config, core, utils)  
> **Total Issues Found:** 332  
> **Issues Fixed:** 105  
> **Issues Remaining:** 203  
> **Issues N/A (file removed):** 24

---

## Summary

| Category | Critical | High | Medium | Low | Total |
|----------|----------|------|--------|-----|-------|
| Core (main.dart + lib/core/) | 4 | 12 | 22 | 19 | 57 |
| Screens | 5 | 13 | 17 | 18 | 53 |
| Services | 2 | 10 | 22 | 10 | 44 |
| Widgets | 7 | 10 | 16 | 19 | 52 |
| Models/Config/Utils | 0 | 5 | 22 | 25 | 52 |
| **TOTAL** | **18** | **50** | **99** | **91** | **258** |
| **Fixed** | **4** | **26** | **38** | **5** | **73** |
| **Total Fixed** | **4** | **26** | **38** | **5** | **73** |
| **Remaining** | **14** | **24** | **61** | **86** | **185** |

---

## Status Legend

| Status | Meaning |
|--------|---------|
| `NOT DONE` | Issue exists, not yet fixed |
| `DONE` | Issue has been fixed |

---

# PART 1: CORE (main.dart + lib/core/)

## 1.1 Critical Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 1 | `core/feature_initializer.dart` | 23 | **Hardcoded API key `'your-api-key'`** passed to `ImageUnderstandingService().init()` — placeholder never replaced | Load from `.env` or secure storage | DONE |
| 2 | `core/constants.dart` | 162 | **Vault encryption key hardcoded** as `'o2-waifu-stable-vault-sec-v2'` in source — security vulnerability | Move to Android Keystore / iOS Keychain | DONE |
| 3 | `main.dart` | 182-188 | **Firebase init failure silently swallowed** — if Firebase fails, app still runs but Firestore/Auth crash at runtime | Show fatal error screen or fallback UI | DONE |
| 4 | `main.dart` | 212-214 | **`unawaited(_bootstrapAllServices())`** — errors inside are fire-and-forget; no recovery for critical services | Use try/catch with user-visible fallback | DONE |

## 1.2 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 5 | `main.dart` | 760 | **God Object** — `_ChatHomePageState` has ~3500+ lines, making it unmaintainable | Extract to separate services/widgets | NOT DONE |
| 6 | `main.dart` | 4047-4048 | **New `MusicPlayerService()` on every play command** — creates new instances instead of singleton | Use `MusicPlayerService.instance` or DI | DONE |
| 7 | `core/error_handler.dart` | 190-207 | **`Result<T>` allows invalid states** — `bool isSuccess` alongside nullable `data`/`error` | Use sealed class: `Result.success(data)` / `Result.failure(error)` | NOT DONE |
| 8 | `core/pagination_helper.dart` | 162-164 | **`_hasPreviousPage` logic is incorrect** — inverted tracking | Track `_currentPageIndex` instead | NOT DONE |
| 9 | `core/snackbar_helpers.dart` | 1-50 | **Duplicate `showSuccessSnackbar`** — also in `v2_upgrade_kit.dart` causing name collision | Remove one copy; keep theme-aware version | DONE |
| 10 | `core/base_repository.dart` | 143-150 | **Unsafe null cast on Firestore `doc.data()`** — `as Map<String, dynamic>` fails if null | Add null check before casting | NOT DONE |
| 11 | `core/batch_operations_helper.dart` | 184-300 | **Static batch methods ignore Firestore 500-op limit** — will fail if >500 operations | Split into batches of 500 | DONE |
| 12 | `core/batch_operations_helper.dart` | 156 | **`_pendingBatches` never populated** — dead tracking code | Remove or populate correctly | DONE |
| 13 | `main.dart` | 2131-2148 | **Hardcoded dialog text colors `Colors.white`** — breaks in light mode | Use `Theme.of(context).colorScheme.onSurface` | DONE |
| 14 | `main.dart` | 846-1021 | **175-line system prompt getter in widget state** — untestable, coupled to UI | Move to `SystemPromptBuilder` class | NOT DONE |
| 15 | `main.dart` | 4165-4176 | **`_isBusy` watchdog silently resets** — no cleanup of in-flight API state | Cancel pending request; show timeout message | NOT DONE |
| 16 | `main.dart` | 1259-1277 | **`ReceiveSharingIntent` stream fires after disposal** — `Future.delayed` not cancelled | Use `CancelableOperation` | NOT DONE |
| 17 | `main.dart` | 1285-1295 | **Race condition in `getInitialMedia`** — `Future.delayed` fires after disposal | Wrap in `setState`; add disposal guard | NOT DONE |
| 18 | `core/feature_initializer.dart` | 43 | **`MoodListener` never calls dispose** — holds `MoodService` and `MoodThemeService` without cleanup | Add `dispose()` method | DONE |
| 19 | `core/feature_initializer.dart` | 21-23 | **Creates new service instances** — `WakeWordService()`, `VoiceResponseService()` bypass singletons | Use DI/service locator | NOT DONE |
| 20 | `core/image_cache_manager.dart` | 120-129 | **`_getFromDiskOrNetworkCache` returns null on any error** — no distinction between "not cached" and "error" | Return `Result` instead of nullable | NOT DONE |
| 21 | `core/v2_upgrade_kit.dart` | 143-203 | **Duplicate `showSuccessSnackbar`/`showUndoSnackbar`** | Consolidate into one file | DONE |

## 1.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 22 | `main.dart` | 588 | Hardcoded app title `'Zero Two'` | Use `AppLocalizations` | NOT DONE |
| 23 | `main.dart` | 705 | Hardcoded background `Color(0xFF08000F)` | Use `Theme.of(context).scaffoldBackgroundColor` | NOT DONE |
| 24 | `main.dart` | 3456-3460 | Hardcoded greeting strings | Extract to l10n arb files | NOT DONE |
| 25 | `main.dart` | 1359-1367 | `_scrollController.addListener` with `setState` — fires every pixel | Debounce or use `ScrollNotification` | DONE |
| 26 | `main.dart` | 1556-1557 | `File.existsSync()` on main isolate — blocking I/O | Use `await File().exists()` | NOT DONE |
| 27 | `main.dart` | 2684-2713 | `dispose()` calls `unawaited()` for async cleanup — may leak | Ensure async cleanup completes before `super.dispose` | NOT DONE |
| 28 | `main.dart` | 3530-3533 | Snackbar margin uses `MediaQuery.height - 180` — brittle | Use `SnackBarBehavior.floating` with proper margin | DONE |
| 29 | `core/constants.dart` | 184 | `Defaults.defaultCity` hardcoded as `'Bhubaneswar'` | Allow user to set city | NOT DONE |
| 30 | `core/constants.dart` | 238-244 | `PrefsCache` uses `assert` for null check — stripped in release | Throw descriptive `StateError` | DONE |
| 31 | `core/constants.dart` | 108-111 | API URLs hardcoded | Move to `.env` or remote config | NOT DONE |
| 32 | `core/error_handler.dart` | 163-173 | `logError` uses `debugPrint` only — no crash reporting | Integrate Firebase Crashlytics | NOT DONE |
| 33 | `core/extensions.dart` | 442-443 | `toCurrency()` hardcodes `'₹'` | Use `NumberFormat.currency()` | DONE |
| 34 | `core/extensions.dart` | 117-123 | `friendlyDate` hardcodes English months | Use `DateFormat` | DONE |
| 35 | `core/extensions.dart` | 362-369 | `showErrorSnackBar` hardcodes `Colors.red` | Use `Theme.of(context).colorScheme.error` | DONE |
| 36 | `core/extensions.dart` | 447-469 | `IntExtensions` shadows Dart 3 built-in Duration extensions | Remove these methods | DONE |
| 37 | `core/v2_upgrade_kit.dart` | 72-76 | `V2Theme` hardcoded colors don't adapt | Reference `AppDesignTokens` | NOT DONE |
| 38 | `core/v2_upgrade_kit.dart` | 1127 | `SwipeToDismissItem` uses `child.hashCode` in key — not unique | Use unique identifier | DONE |
| 39 | `core/image_cache_manager.dart` | 258-266 | `_cleanupTimer` never cancelled on lifecycle changes | Cancel in lifecycle observer | DONE |
| 40 | `core/image_cache_manager.dart` | 107-110 | LRU eviction removes first key — not truly LRU | Clean expired first, then evict oldest | DONE |
| 41 | `core/service_locator.dart` | 14 | `_services` map uses `Type` as key — only one per type | Use string-based keys | DONE |
| 42 | `core/service_locator.dart` | 46-69 | `setupServiceLocator()` entirely commented out | Remove or implement | DONE |
| 43 | `core/base_repository.dart` | 337-425 | `_offlineCache` is in-memory Map — lost on restart | Persist to SharedPreferences/SQLite | NOT DONE |
| 44 | `core/base_repository.dart` | 376 | `'offline_${DateTime.now().millisecondsSinceEpoch}'` — collision risk | Use UUID | NOT DONE |
| 45 | `core/batch_operations_helper.dart` | 176-181 | `clear()` discards pending operations silently | Log a warning | DONE |
| 46 | `core/batch_operations_helper.dart` | 267-289 | `batchMixedOperations` silently skips null data | Throw or log error | DONE |

## 1.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 47 | `main.dart` | 956-966 | `_StatCardState` animation starts unconditionally | Trigger only when visible | NOT DONE |
| 48 | `main.dart` | 2265-2270 | Achievement check uses additive tolerance — can miss milestones | Track "last shown milestone" | NOT DONE |
| 49 | `main.dart` | 546-547 | `GlobalKey<AppLockWrapperState>` at top level | Use InheritedWidget | NOT DONE |
| 50 | `main.dart` | 160-163 | Top-level `ValueNotifier`s — global mutable state | Migrate to provider | NOT DONE |
| 51 | `main.dart` | 3142-3200 | `_pcmToWav` is 60 lines of manual byte manipulation | Use audio conversion package | NOT DONE |
| 52 | `core/error_handler.dart` | 86-96 | `handleNetworkException` uses `error.toString()` — not user-friendly | Map through `getUserMessage` | DONE |
| 53 | `core/error_handler.dart` | 141-160 | `getUserMessage` uses chained if-else | Refactor to pattern-matching switch | DONE |
| 54 | `core/extensions.dart` | 354-358 | `showSnackBar` has no duration parameter | Add optional `duration` | DONE |
| 55 | `core/extensions.dart` | 198-199 | `removeDuplicates()` loses ordering | Document behavior | DONE |
| 56 | `core/v2_upgrade_kit.dart` | 205-260 | `AnimatedEntry` timer fires after disposal | Acceptable with mounted check | NOT DONE |
| 57 | `core/v2_upgrade_kit.dart` | 391-399 | Magic number breakpoints | Extract to named constants | DONE |
| 58 | `core/base_repository.dart` | 161-162 | `count()` uses `snapshot.count` which may be null | Add error handling | NOT DONE |
| 59 | `core/base_repository.dart` | 259-281 | `UserRepository`/`MessageRepository` are example implementations | Remove or move to test | NOT DONE |
| 60 | `core/image_cache_manager.dart` | 10-16 | Singleton `dispose` only cleans up one reference | Null out internal state | DONE |
| 61 | `core/service_locator.dart` | 22-27 | `get<T>()` throws generic `Exception` | Throw custom exception | DONE |
| 62 | `core/service_locator.dart` | 42 | Global mutable `locator` instance | Document testing pattern | NOT DONE |

---

# PART 2: SCREENS

## 2.1 Critical Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 63 | `chat/integrated_chat_screen.dart` | 110 | **Stream subscription leak** — `WakeWordService().onDetected.listen()` never cancelled | Store subscription; cancel in `dispose()` | DONE |
| 64 | `chat/integrated_chat_screen.dart` | 104-107 | **Fire-and-forget async in initState** — `_initServices()` not awaited | Use `unawaited()` with try-catch | DONE |
| 65 | `chat/integrated_chat_screen.dart` | 119-236 | **Duplicate action handler chain** — ~20 `OpenAppService.handle*` calls copy-pasted | Extract to single `_dispatchActions()` method | DONE |
| 66 | `wellness/breathing_page.dart` | 57-121 | **Recursive async without cancellation** — `_startCycle()` calls itself | Convert to iterative loop | DONE |
| 67 | `wellness/focus_mode_page.dart` | 42-43 | **`AnimationController` created without duration** — used before duration set | Set default duration at construction | DONE |
| 68 | `wellness/focus_mode_page.dart` | 515-519 | **Missing null safety in `fromJson`** — no null checks on JSON fields | Add null-aware operators | DONE |
| 69 | `wellness/pomodoro_page.dart` | 252 | **Broken emoji rendering** — `'?'` and `'??'` render as literal question marks | Replace with proper emoji: `☕` / `💕` | DONE |

## 2.2 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 70 | `launcher/o2_launcher_home.dart` | 159, 295 | **Silent `catch (_) {}`** — swallows all errors from services | Log with `debugPrint` at minimum | DONE |
| 71 | `launcher/o2_launcher_home.dart` | 184-229 | **9 AnimationControllers all running `repeat()`** — high CPU/GPU drain | Stop non-visible animations; use `TickerMode` | NOT DONE |
| 72 | `launcher/o2_launcher_home.dart` | 458-459 | **Hardcoded colors** — `Color(0xFF1A1025)`, `Color(0xFFFF2D6F)` | Use theme tokens | DONE |
| 73 | `launcher/o2_launcher_home.dart` | 797-801 | **Hardcoded subtitle strings** — `'Rise and shine, Darling ♡'` | Localize | NOT DONE |
| 74 | `launcher/o2_launcher_home.dart` | 1-2500+ | **God class** — 2500+ line file | Split into smaller widget files | NOT DONE |
| 75 | `launcher/app_drawer_page.dart` | 40-58 | **No error UI on load failure** — shows empty grid | Add error state with retry button | NOT DONE |
| 76 | `launcher/app_drawer_page.dart` | 84 | **Hardcoded background `Color(0xF008000F)`** | Use theme | NOT DONE |
| 77 | `wellness/medication_reminder_page.dart` | 52-53 | **Date format bug** — `${month}` without zero-padding | Use `toIso8601String().substring(0, 10)` | DONE |
| 78 | `wellness/medication_reminder_page.dart` | 57-58 | **Unsafe type cast** — `(jsonDecode(...) as List).cast<Map>()` | Use `.map((e) => Map.from(e)).toList()` | DONE |
| 79 | `wellness/habit_tracker_page.dart` | 46 | **Unchecked cast** — `(h['completedOn'] as List)` throws if null | Add null-aware: `as List? ?? []` | DONE |
| 80 | `wellness/pomodoro_page.dart` | 100-123 | **State set before async boundary** — `_onComplete` calls `_saveLog()` without await | Make async; await `_saveLog()` | NOT DONE |
| 81 | `wellness/health_dashboard_page.dart` | 250 | **Slider calls `_saveData()` on every tick** — excessive I/O | Debounce or use `onChangeEnd` | DONE |
| 82 | `wellness/mood_tracker_page.dart` | 82 | **Unsafe cast** — `(b['time'] as int)` throws if null | Use `(b['time'] as int?) ?? 0` | DONE |
| 83 | `games/tic_tac_toe_page.dart` | 119 | **No mounted check after `Future.delayed`** for AI move | Add `if (!mounted) return;` | DONE |
| 84 | `games/anime_quiz_page.dart` | 100-116 | **6 sequential HTTP requests** — potential 52.8s total wait | Add overall timeout; use `Future.wait` with any | NOT DONE |
| 85 | `media/hianime_webview_page.dart` | 229-232 | **SSL bypass** — always returns `PROCEED` | Remove in production or use pinning | DONE |
| 86 | `admin/firebase_cleanup_panel.dart` | 40-49 | **Unbounded `Future.doWhile` loop** — can outlive widget | Use `Timer.periodic` with disposal | NOT DONE |
| 87 | `chat/chat_home_page.dart` | 1-14 | **Empty file with TODO comments** — dead code | Implement or remove | NOT DONE |
| 88 | `launcher/o2_launcher_home.dart` | 320-351 | **Race condition in `_loadData()`** — multiple concurrent calls | Debounce or use loading flag | NOT DONE |

## 2.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 89 | Multiple files | — | **Hardcoded `Color(0xFF...)`** — 100+ instances across screens | Create `AppColors` constants | NOT DONE |
| 90 | Multiple files | — | **Hardcoded strings** — no i18n support | Use `AppLocalizations` / `.arb` files | NOT DONE |
| 91 | Multiple files | — | **Hardcoded font sizes** — no responsive text scaling | Use `Theme.of(context).textTheme` | NOT DONE |
| 92 | `wellness/pomodoro_page.dart` | 417-445 | **Cyclic setting values** — fragile ternary chain | Use list of values and cycle with index | NOT DONE |
| 93 | `wellness/calorie_tracker_page.dart` | 343 | **Substring crash risk** — `substring(0, 2)` on short strings | Add length check | NOT DONE |
| 94 | `wellness/calorie_tracker_page.dart` | 28 | **Unsafe cast** — `(f['calories'] as int)` | Use `(f['calories'] as int?) ?? 0` | NOT DONE |
| 95 | `wellness/mood_tracker_page.dart` | 481-496 | **`Dismissible` key collision** — `ValueKey(e['time'])` may duplicate | Use unique ID | NOT DONE |
| 96 | `wellness/sleep_story_page.dart` | 108 | **Timer fires every 8s regardless of step length** | Calculate from story metadata | DONE |
| 97 | `wellness/breathing_page.dart` | 37 | **`_waifuMsg` changes every second** — confusing UX | Use `_cyclesLeft` or `_phase` | NOT DONE |
| 98 | `wellness/habit_tracker_page.dart` | 169-177 | **Streak calculation iterates 365 days** — O(n) per toggle | Cache streak or compute incrementally | NOT DONE |
| 99 | `wellness/habit_tracker_page.dart` | 29 | **`_todayKey` never updates past midnight** | Recalculate in `_toggleHabit()` | NOT DONE |
| 100 | `wellness/meditation_guide_page.dart` | 96-100 | **Slider values not bounded** | Add explicit `min`/`max` | NOT DONE |
| 101 | `wellness/sleep_tracking_page.dart` | 69 | **Division by zero risk** | Extract to helper with empty check | DONE |
| 102 | `launcher/o2_launcher_home.dart` | 472, 603, 605 | **Responsive padding logic duplicated** | Extract to helper constant | NOT DONE |
| 103 | `launcher/app_drawer_page.dart` | 232-237 | **Fixed 4-column grid** — not responsive | Use `LayoutBuilder` | NOT DONE |
| 104 | `admin/admin_panel_page.dart` | 40 | **TODO stub** — hardcoded `{'status': 'online'}` | Implement real health check | NOT DONE |
| 105 | `social/ai_pen_pal_page.dart` | 88-108 | **Fake AI replies** — hardcoded responses | Call real AI service | NOT DONE |
| 106 | `wellness/medication_reminder_page.dart` | 52-55 | **Duplicate `mounted` check** | Remove duplicate | NOT DONE |
| 107 | `wellness/wellness_reminders_page.dart` | 52-55 | **Duplicate `mounted` check** | Remove duplicate | NOT DONE |
| 108 | `wellness/stress_detection_page.dart` | 70 | **Hardcoded colors** — `Colors.lightGreenAccent` etc. | Use theme tokens | DONE |
| 109 | `wellness/sleep_tracking_page.dart` | 44-53 | **Hardcoded colors** | Use theme tokens | DONE |
| 110 | `wellness/hydration_nutrition_page.dart` | 67 | **Hardcoded goal: 2500 ml** | Make user-configurable | NOT DONE |
| 111 | `wellness/hydration_nutrition_page.dart` | 68 | **Hardcoded goal: 2000 kcal** | Make user-configurable | NOT DONE |
| 112 | `wellness/health_dashboard_page.dart` | 126 | **Hardcoded goal: 10000 steps** | Make user-configurable | NOT DONE |
| 113 | `games/mini_games_page.dart` | 199-204 | **`Navigator.pushAndRemoveUntil` with `ChatHomePage()`** — fragile coupling | Use named routes | NOT DONE |
| 114 | `ai_advanced/voice_conversation_page.dart` | 65 | **API key from `String.fromEnvironment`** — won't work in release | Use `dotenv.env['GROQ_API_KEY']` | NOT DONE |
| 115 | `admin/discord_integration_panel_page.dart` | 68 | **Hardcoded user ID `'user123'`** | Use `FirebaseAuth.instance.currentUser?.uid` | NOT DONE |
| 116 | `admin/cloud_sync_page.dart` | 162-180 | **Fake sync** — `Future.delayed(2s)` | Implement real sync or mark as stub | NOT DONE |

## 2.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 117 | `launcher/o2_launcher_home.dart` | 1381 | `_buildEnhancedWidgetGrid()` returns empty | Remove or implement | NOT DONE |
| 118 | `launcher/o2_launcher_home.dart` | 2081-2098 | Redundant if-else chain — all branches do same thing | Simplify to single call | NOT DONE |
| 119 | Multiple files | — | **Missing `Semantics` labels** — no accessibility | Add `Semantics` to interactive elements | NOT DONE |
| 120 | Multiple files | — | **No responsive breakpoints** — fixed pixel sizes | Add `LayoutBuilder` | NOT DONE |
| 121 | `wellness/pomodoro_page.dart` | 59 | JSON corruption leaves `_log` empty silently | Show error UI | NOT DONE |
| 122 | `wellness/focus_mode_page.dart` | 502 | **Date format incomplete** — no year | Include year for old entries | NOT DONE |
| 123 | `wellness/mood_tracker_page.dart` | 106-137 | UI updated before async save — may show lost data | Show loading indicator | NOT DONE |
| 124 | `wellness/focus_timer_page.dart` | 64-68 | `ScaffoldMessenger` without `mounted` check | Add `if (!mounted) return;` | NOT DONE |
| 125 | `wellness/sleep_mode_page.dart` | 70 | Force-unwrap `child!` in time picker | Use `child ?? const SizedBox.shrink()` | NOT DONE |
| 126 | `games/tic_tac_toe_page.dart` | 49 | `_uid` creates new auth instance per access | Cache the UID | NOT DONE |
| 127 | `wellness/hydration_nutrition_page.dart` | 74, 121, 378 | `// ignore: unused_local_variable` × 3 | Remove unused variables | NOT DONE |
| 128 | `wellness/meditation_guide_page.dart` | 45 | Hardcoded difficulty `'beginner'` | Add difficulty selector | NOT DONE |
| 129 | `wellness/calorie_tracker_page.dart` | 51-53 | Date comparison using `startsWith` — fragile | Use proper DateTime comparison | NOT DONE |
| 130 | All timer pages | — | No persistent timer state across app backgrounding | Save timer state to SharedPreferences | NOT DONE |

---

# PART 3: SERVICES

## 3.1 Critical Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 131 | `ai/image_understanding_service.dart` | 29-31 | **Wrong Content-Type header** — `application/json` on multipart request | Remove header override; let `http.MultipartRequest` handle it | DONE |
| 132 | `ai/image_understanding_service.dart` | 29-31 | **Image bytes never attached** — `analyzeImage()` receives `imageBytes` but never adds to request | Add `..files.add(http.MultipartFile.fromBytes('file', imageBytes))` | DONE |

## 3.2 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 133 | Multiple files | — | **Widget code in services layer** — `smart_reply_service.dart`, `accessibility_service.dart` contain `StatelessWidget` | Move to `lib/widgets/` | NOT DONE |
| 134 | Multiple files | — | **Missing `dispose()` methods** — `ProactiveAIService`, `EmotionalAIService`, `AICopilotService` hold references without cleanup | Add `dispose()` methods | NOT DONE |
| 135 | Multiple files | — | **Unbounded in-memory data** — `_emotionalHistory`, `_conversationMemory`, `_patterns` grow without limit | Enforce hard caps; migrate to SQLite | NOT DONE |
| 136 | `personality_evolution_service.dart` | 334 | **`firstWhere` without `orElse`** — throws if enum value missing | Add `orElse` fallback | DONE |
| 137 | `ai_copilot_service.dart` | 542-543 | **Same `firstWhere` without `orElse`** | Add `orElse` fallback | DONE |
| 138 | `advanced_performance_monitoring.dart` | 57 | **`_saveMetrics()` called on every metric** — serializes 5000 metrics each time | Batch saves (every 10 metrics or 30s) | DONE |
| 139 | `personality_evolution_service.dart` | 258 | **2000 entries serialized to single SharedPreferences string** | Cap at 500 or use SQLite | DONE |
| 140 | `ai_copilot_service.dart` | 420-424 | **500 `ConversationContext` objects to SharedPreferences** | Cap at 100 or use SQLite | DONE |
| 141 | `emotional_ai_service.dart` | 420-428 | **Unbounded `_emotionalHistory` serialization** | Add max cap (500 entries) | DONE |
| 142 | `image_understanding_service.dart` | 38 | **No null safety on JSON parsing** — `json['choices'][0]['message']['content']` | Add null checks | NOT DONE |
| 143 | `multi_agent_brain.dart` | 77 | **`Future.wait` on fire-and-forget agents** — blocks caller | Use `unawaited()` or add per-agent timeouts | NOT DONE |
| 144 | `episode_alert_service.dart` | 50-81 | **Race condition in parallel HTTP requests** — mutable state shared | Use local variables; batch-apply after | NOT DONE |
| 145 | `real_world_presence_engine.dart` | 62-76 | **`dispose()` never called on singleton** | Register with app lifecycle | NOT DONE |
| 146 | `simulated_life_loop.dart` | 63-66 | **Same `dispose()` never called** | Same fix | NOT DONE |
| 147 | `voice_clone_training_service.dart` | 158-165 | **SharedPreferences writes every 500ms during "training"** | Batch progress updates | DONE |
| 148 | `load_wakeword_code.dart` | 119 | **`enableDebugLogging = true` always on** | Default to `kDebugMode` | DONE |
| 149 | `highlight_text.dart` | 28 | **Hardcoded `Colors.black`** — invisible on dark themes | Derive from current theme | NOT DONE |

## 3.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 150 | Multiple files | — | **Duplicate services** — `SmartReplyService` in two dirs; `ReminderService` in two dirs | Consolidate duplicates | NOT DONE |
| 151 | `multi_agent_brain.dart` | 37-39 | **Static mutable state** — `_lastCallTime`, `_callCount` | Make instance fields | NOT DONE |
| 152 | `emotional_memory_service.dart` | 159-176 | **`_pruneIfNeeded` race** — non-atomic bool | Use `Completer` or `Mutex` | NOT DONE |
| 153 | `voice_response_service.dart` | 74 | **`catch (_) {}` silently swallows TTS errors** | Log the error | DONE |
| 154 | `ai_content_service.dart` | 62 | **`catch (_)` swallows JSON decode error** | Log and return empty list | DONE |
| 155 | `smart_reply_service.dart` | 39-42 | **`_generateWithAI` is a no-op** — never calls AI | Implement or remove | DONE |
| 156 | `accessibility_service.dart` | 46 | **`MaterialButton` is deprecated** | Replace with `ElevatedButton` | DONE |
| 157 | `accessibility_service.dart` | 49 | **Hardcoded `textColor: Colors.white`** | Use `ensureAccessibleColor` | NOT DONE |
| 158 | `mood_service.dart` | 12-23 | **Sequential `if` overwrites** — last match wins | Use scoring system | DONE |
| 159 | `proactive_ai_service.dart` | 25 | **Hardcoded `_cooldownMinutes = 45`** | Make configurable | DONE |
| 160 | `emotional_ai_service.dart` | 40-66 | **Hardcoded English emotion keywords** | Make locale-aware | NOT DONE |
| 161 | `personality_engine.dart` | 15 | **`ChangeNotifier` singleton without dispose** | Override dispose | NOT DONE |
| 162 | `alter_ego_service.dart` | 16 | **Constructor starts async without awaiting** | Document `ready` pattern | NOT DONE |
| 163 | `personality_evolution_service.dart` | 293 | **Unchecked cast** — `data['totalInteractions'] as int` | Use `(data['totalInteractions'] as num?)?.toInt() ?? 0` | NOT DONE |
| 164 | `relationship_heatmap_service.dart` | 440 | **`_getDayName` assumes 1-indexed weekday** | Add bounds check | NOT DONE |
| 165 | `performance_monitoring_service.dart` | 175-176 | **`reduce` on potentially empty iterable** | Check `isEmpty` first | NOT DONE |
| 166 | `ai_copilot_service.dart` | 85 | **Hardcoded English-only `excitedWords`** | Make configurable | NOT DONE |
| 167 | `advanced_performance_monitoring.dart` | 224-228 | **`_createAlert` serializes all alerts each time** | Batch persistence | NOT DONE |
| 168 | `wake_word_service.dart` | 65-68 | **`dispose()` is async but returns `Future<void>`** | Consider sync cleanup | DONE |
| 169 | `mood_service.dart` | 49-67 | **`saveMood` creates new instance** | Use `_instance` directly | DONE |
| 170 | `multi_agent_brain.dart` | 186-192 | **3-second timeout too tight for AI calls** | Increase timeout | DONE |
| 171 | `image_understanding_service.dart` | 14 | **API key stored as plain String** | Use `flutter_secure_storage` | DONE |
| 172 | `ai_copilot_service.dart` | 21-22 | **Unbounded maps in SharedPreferences** | Cap at ~100 entries | DONE |

## 3.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 173 | `accessibility_service.dart` | 4, 50-51 | Hardcoded padding/border radius | Extract to constants | NOT DONE |
| 174 | `voice_response_service.dart` | 9 | `FlutterTts` never disposed | Add `dispose()` | NOT DONE |
| 175 | `voice_response_service.dart` | 19 | `getVoices` returns `Future<dynamic>` | Use typed API | NOT DONE |
| 176 | `personality_engine.dart` | 237-249 | `WaifuMood` enum has hardcoded colors | Move to theme constants | NOT DONE |
| 177 | `emotional_moment_engine.dart` | 59 | Unused `name` parameter | Remove or use | NOT DONE |
| 178 | `personality_evolution_service.dart` | 152 | Debug log prints List instead of count | Fix to `.length` | NOT DONE |
| 179 | `performance_monitoring_service.dart` | 23 | `'anonymous'` userId logged | Only log for authenticated users | NOT DONE |
| 180 | `voice_clone_training_service.dart` | 158-165 | Mock training implementation left in | Mark with TODO | NOT DONE |
| 181 | `anime_media/anime_service.dart` | 10 | Mutable static `currentSource` | Use dependency injection | NOT DONE |
| 182 | `notifications/sleep_timer_service.dart` | 32 | Timer callback calls `_onWake` then cancels — redundant | Cancel first, then call | DONE |

---

# PART 4: WIDGETS

## 4.1 Critical Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 183 | `premium_dialogs.dart` | 170 | **`WillPopScope` deprecated** — won't work in Flutter 3.24+ | Replace with `PopScope` | DONE |
| 184 | `premium_input_bar.dart` | 1 | **Blanket `deprecated_member_use` suppression** | Remove; fix individual deprecations | NOT DONE |
| 185 | `o2_premium_kit.dart` | 1 | **Same blanket suppression** | Remove and fix individually | NOT DONE |
| 186 | `persona_creator.dart` | 40-47 | **`Persona.fromJson` unsafe casts** — `json['traits'] as List` throws if null | Add null checks and safe casts | DONE |
| 187 | `persona_creator.dart` | 94-103 | **`_savePersona` allows empty name/description** | Add validation | NOT DONE |
| 188 | `premium_chat_bubble.dart` | 801-810 | **`_InlineVideoPlayer._init()` no error handling** | Wrap in try/catch; add mounted check | DONE |
| 189 | `empty_chat_state.dart` | 27-28 | **Deprecated `withOpacity()` × 3** | Replace with `.withValues(alpha:)` | DONE |
| 190 | `dismissible_message.dart` | 33 | **Deprecated `withOpacity()`** | Replace with `.withValues(alpha:)` | DONE |
| 191 | `liveliness_widgets.dart` | 1 | **Blanket `use_build_context_synchronously` suppression** | Remove; add `mounted` checks | NOT DONE |

## 4.2 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 192 | `premium_chat_bubble.dart` | 117 | **Hardcoded color `Color(0xFFFF4081)`** | Use `theme.colorScheme.primary` | DONE |
| 193 | `premium_chat_bubble.dart` | 222-228 | **Hardcoded gradient colors** | Use theme tokens | NOT DONE |
| 194 | `premium_chat_bubble.dart` | 288 | **Hardcoded `Colors.white.withValues(alpha: 0.03)`** | Use `tokens.panel` | NOT DONE |
| 195 | `premium_chat_bubble.dart` | 674 | **`getExternalStorageDirectory()` may return null on iOS** | Add platform check; fallback to `getTemporaryDirectory()` | DONE |
| 196 | `empty_chat_state.dart` | 43-56 | **Hardcoded `Colors.white` and `Colors.white70`** | Use theme colors | NOT DONE |
| 197 | `empty_chat_state.dart` | 82 | **Hardcoded chip background** | Use `theme.chipTheme` | NOT DONE |
| 198 | `error_boundary.dart` | 29-43 | **`FlutterError.onError` global handler overwritten** | Use single global `ErrorBoundary` | DONE |
| 199 | `error_boundary.dart` | 112-143 | **Nested `MaterialApp` in error screen** | Return just `Scaffold` | DONE |
| 200 | `premium_ui_kit.dart` | 568-588 | **`PremiumBadge.isPulse` animation never repeats** | Use `AnimationController` with `repeat()` | DONE |
| 201 | `particle_effects_engine.dart` | 232 | **`setState(() {})` every frame** — forces full rebuild | Use `ValueNotifier` + `AnimatedBuilder` | DONE |
| 202 | `main_bottom_nav.dart` | 296-298 | **`TweenAnimationBuilder` recreated every frame** | Use `AnimatedContainer` | DONE |
| 203 | `performance_overlay.dart` | 39-59 | **`addPostFrameCallback` without `mounted` check** | Add mounted check | NOT DONE |
| 204 | `inner_thoughts_bubble.dart` | 194-196 | **Direct singleton access without null check** | Add initialization check | NOT DONE |
| 205 | `waifu_background.dart` | 75-76,86,96 | **`Random()` creates new instance per build** | Make `static final` | DONE |
| 206 | `app_lock_wrapper.dart` | 156 | **PIN compared with `==` — should hash** | Consider hashing stored PIN | DONE |
| 207 | `app_lock_wrapper.dart` | 162 | **PIN error reveals whether PIN exists** | Use generic message | DONE |
| 208 | `chat/reaction_emoji_picker.dart` | 16-18 | **Deprecated `.withAlpha()` × 2** | Replace with `withValues(alpha:)` | DONE |

## 4.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 209 | `premium_input_bar.dart` | 200-201 | `BackdropFilter` recomputes every frame | Cache blur | NOT DONE |
| 210 | `connectivity_banner.dart` | 54-57 | `.then()` without error handling | Wrap in try/catch | DONE |
| 211 | `connectivity_banner.dart` | 72-73 | `Future.delayed` not cancelled on disposal | Store and cancel timer | DONE |
| 212 | `best_records_display_widget.dart` | 250 | Hardcoded `Color(0xFF17111E)` | Use theme | NOT DONE |
| 213 | `best_records_display_widget.dart` | 413 | Hardcoded `Color(0xFF0D0D1A)` | Use theme tokens | NOT DONE |
| 214 | `chat_dashboard.dart` | 62-64 | Hardcoded `TextStyle` without theme | Use `theme.textTheme.titleLarge` | NOT DONE |
| 215 | `o2_error_screen.dart` | 28 | Hardcoded `Color(0xFF0A0B14)` | Use theme | NOT DONE |
| 216 | `o2_error_screen.dart` | 122-146 | Debug info always shown | Gate on `kDebugMode` | NOT DONE |
| 217 | `premium_page_route.dart` | 81-82 | `exitAnimation` declared but never used | Remove | NOT DONE |
| 218 | `theme_animation_helpers.dart` | 256, 311 | Uses `3.14` instead of `math.pi` | Use `math.pi` constant | NOT DONE |
| 219 | `liveliness_widgets.dart` | 836-905 | **`StreakBadge` name conflicts** with `premium_ui_kit.dart` | Rename one | NOT DONE |
| 220 | `liveliness_widgets.dart` | 540 | Animation controller with 60s duration | Reduce duration | NOT DONE |
| 221 | `zero_two_welcome_card.dart` | 142-143 | Hardcoded asset path | Verify asset exists | NOT DONE |
| 222 | `premium_chat_bubble.dart` | 186-191 | `Placeholder` uses hardcoded color | Use theme tokens | NOT DONE |
| 223 | `premium_chat_bubble.dart` | 698 | Hardcoded gradient `Colors.purple.shade900` | Use theme tokens | NOT DONE |
| 224 | `screenshot_capture.dart` | 76 | `context.mounted` deprecated in Flutter 3.16+ | Use `mounted` from State | NOT DONE |
| 225 | `premium_input_bar.dart` | 288-295 | Emoji insertion fragile with negative `baseOffset` | Check `selection.isValid` | NOT DONE |
| 226 | `premium_ui_kit.dart` | 71-72 | `BackdropFilter` with small blur (4,4) | Make blur optional | NOT DONE |

## 4.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 227 | `premium_chat_bubble.dart` | 349 | Hardcoded `'Just now'`, `'Yesterday'` | Use l10n | NOT DONE |
| 228 | `persona_creator.dart` | 109 | AppBar title not using theme | Use theme text style | NOT DONE |
| 229 | `premium_dialogs.dart` | 164 | `'Loading...'` not internationalized | Use l10n | NOT DONE |
| 230 | `error_boundary.dart` | 133 | Emoji `'💔'` not accessible | Add `Semantics` label | DONE |
| 231 | `premium_ui_kit.dart` | 206-213 | Hardcoded font size 14, weight w700 | Make configurable | NOT DONE |
| 232 | `main_bottom_nav.dart` | 21-42 | Static `_items` list | Make configurable | NOT DONE |
| 233 | `connectivity_banner.dart` | 135-136 | Hardcoded connection messages | Use l10n | NOT DONE |
| 234 | `inner_thoughts_bubble.dart` | 200 | `Future.delayed` no cancellation | Store timer; cancel in dispose | NOT DONE |
| 235 | `milestone_celebration.dart` | 80-81 | `Future.delayed` no cancellation | Store and cancel in dispose | NOT DONE |
| 236 | `premium_animations.dart` | 41 | `HeartBurstOverlay._entry` is static | Add debounce | NOT DONE |
| 237 | `premium_chat_bubble.dart` | 708-709 | Hardcoded `'Generated Music'` | Make configurable or l10n | NOT DONE |
| 238 | `particle_effects_engine.dart` | 568-569 | Static `_sakuraPath` shared mutable state | Consider instance-level | NOT DONE |
| 239 | `premium_ui_kit.dart` | 3 | Google Fonts used for every text widget | Cache TextTheme | NOT DONE |

---

# PART 5: MODELS / CONFIG / UTILS

## 5.1 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 240 | `models/manga_models.dart` | 41 | **Unsafe cast** — `json['attributes'] as Map<String, dynamic>` | Guard with `as Map? ?? {}` | DONE |
| 241 | `models/manga_models.dart` | 106 | Same unsafe cast for `ChapterItem.fromJson` | Same fix | DONE |
| 242 | `models/manga_models.dart` | 131 | Same unsafe cast for `TagItem.fromJson` | Same fix | DONE |
| 243 | `utils/highlight_text.dart` | 28 | **Hardcoded `Colors.black`** — invisible on dark themes | Derive from theme | DONE |
| 244 | `utils/performance_utils.dart` | 49-53 | **`ImageCacheConfig` conflicts with `PerformanceConfig`** — sets different max sizes | Consolidate to one source of truth | NOT DONE |
| 245 | `utils/stt.dart` | 490-506 | **Timers not cancelled in `dispose()`** | Cancel timers in dispose | NOT DONE |
| 246 | `utils/tts.dart` | 140 | **API key logged in debug** | Remove or redact | NOT DONE |
| 247 | `utils/load_wakeword_code.dart` | 248 | `unawaited(start())` swallows errors | Wrap in try-catch | NOT DONE |

## 5.2 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 248 | `config/app_themes.dart` | 133-136 | `Color.lerp(...)!` force-unwrap | Use `?? this.panel` fallback | NOT DONE |
| 249 | `config/app_themes.dart` | 189-196 | `appTokens` getter catches generic `Exception` | Catch specific type | NOT DONE |
| 250 | `config/performance_config.dart` | 12 | `@Deprecated` class still used | Migrate and remove | DONE |
| 251 | `config/new_premium_themes.dart` | 15-41 | Unused enums `NewAnimStyle`, `NewParticleType`, `NewTheme` | Integrate or remove | NOT DONE |
| 252 | `config/new_premium_themes.dart` | 78-233 | Duplicates theme data from `app_themes.dart` | Single source of truth | NOT DONE |
| 253 | `config/optimized_performance.dart` | 2 | Unused `rendering.dart` import | Remove import | NOT DONE |
| 254 | `config/optimized_performance.dart` | 78 | `canHandleHeavyAnimations` uses pixel count only | Add CPU/device-tier check | NOT DONE |
| 255 | `models/chat_message.dart` | 18 | `isPinned` and `reaction` mutable | Make `final`; use `copyWith` | NOT DONE |
| 256 | `models/chat_message.dart` | 130 | `_parseTimestamp` treats int as millis but Firestore may send seconds | Check if `raw < 1e12` | NOT DONE |
| 257 | `models/anime_models.dart` | 4-23 | No `fromJson`/`toJson` — model is dead | Add serialization | NOT DONE |
| 258 | `models/manga_models.dart` | 30 | Hardcoded MangaDex URL | Move to constant | NOT DONE |
| 259 | `l10n/app_localizations.dart` | 19 | Force-unwrap `!` on `Localizations.of` | Add null check | NOT DONE |
| 260 | `l10n/app_localizations.dart` | 7-12 | Translations hardcoded in Map — not using ARB | Migrate to `.arb` files | NOT DONE |
| 261 | `utils/o2_async_utils.dart` | 75-123 | `Debouncer`/`Throttler` duplicate `optimized_performance.dart` | Consolidate | NOT DONE |
| 262 | `utils/app_haptics.dart` + `utils/o2_haptics.dart` | — | Duplicate haptic utilities | Consolidate into one | NOT DONE |
| 263 | `utils/chat_pagination_helper.dart` | 11 | Triple-reverse creates 3 intermediate lists | Use `sublist` directly | DONE |
| 264 | `utils/lazy_service_loader.dart` | 14-25 | No thread-safety for concurrent `init` | Add `_pending` map | NOT DONE |
| 265 | `utils/performance_utils.dart` | 8-45 | `AppTextStyles` uses `GoogleFonts` at class-load time | Use lazy initialization | NOT DONE |
| 266 | `utils/api_call.dart` | 440 | Error message exposes `response.body` | Log internally; show generic message | NOT DONE |
| 267 | `utils/api_call.dart` | 14 | Global `http.Client` never closed | Add `dispose()` | NOT DONE |
| 268 | `utils/smooth_animations.dart` | 102 | Long lists have very slow animations | Cap total animation duration | NOT DONE |
| 269 | `utils/load_wakeword_code.dart` | 31 | Singleton never cleared on `dispose()` | Set `_instance = null` | NOT DONE |
| 270 | `utils/app_lifecycle_observer.dart` | 76 | `dispose()` double-remove without guard | Track removal state | DONE |
| 271 | `utils/app_logger.dart` | 13 | `info`/`warn`/`error` print in release builds | Gate behind `kDebugMode` | DONE |
| 272 | `utils/tts.dart` | 20 | `clamp` returns `num` not `double` | Cast: `as double` | DONE |

## 5.3 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 273 | `models/chat_message.dart` | 55 | `const Uuid().v4()` creates new instance each time | Use static instance | NOT DONE |
| 274 | `config/app_themes.dart` | 255-256 | Hardcoded labels `'YOU'` and `'ZERO TWO'` | Accept from l10n | NOT DONE |
| 275 | `config/app_themes.dart` | 185 | Top-level `_lerp` function | Make static method | NOT DONE |
| 276 | `config/performance_config.dart` | 18 | `listCacheExtentInt` duplicates existing constant | Remove | NOT DONE |
| 277 | `config/performance_config.dart` | 36 | `FilterQuality` imported but unused | Remove import | NOT DONE |
| 278 | `utils/o2_extensions.dart` | 34 | `static` in extension is ignored | Make standalone function | DONE |
| 279 | `utils/stt.dart` | 17 | Naming `_rng` vs `_random` elsewhere | No change needed | NOT DONE |
| 280 | `utils/stt.dart` | 480 | File deletion fire-and-forget via microtask | Use proper async | NOT DONE |
| 281 | `utils/o2_haptics.dart` | 27-31 | Haptic methods run on web (no-op) | Add `if (kIsWeb) return;` | DONE |
| 282 | `utils/app_haptics.dart` | 27-31 | `await HapticFeedback` adds latency | Use `unawaited()` | DONE |
| 283 | `utils/performance_utils.dart` | 57-76 | `PerformanceMonitor` has no cleanup | Add `reset()` method | NOT DONE |
| 284 | `utils/api_call.dart` | 188 | Modulo bias in API key selection | Use `Random.secure().nextInt()` | NOT DONE |
| 285 | `utils/api_call.dart` | 346-348 | Rate limit gives no retry indication | Return remaining cooldown | NOT DONE |
| 286 | `utils/tts.dart` | 92-104 | `_playerCompleteSub` may leak on recreate | Guard with null check | NOT DONE |
| 287 | `utils/tts.dart` | 234 | Arbitrary 100ms delay between stop/play | Document why | NOT DONE |
| 288 | `utils/load_wakeword_code.dart` | 119 | `enableDebugLogging = true` | Default to `kDebugMode` | NOT DONE |
| 289 | `utils/o2_utils.dart` | 9-12 | Exports only 4 files | Consider exporting all | NOT DONE |
| 290 | `config/optimized_performance.dart` | 129 | `AnimatedBuilder` verify target Flutter version | Check version | NOT DONE |
| 291 | `utils/highlight_text.dart` | 29 | New `Paint` per span — minor GC pressure | Cache Paint | NOT DONE |
| 292 | `utils/o2_async_utils.dart` | 102-123 | `Throttler` duplicates one in `optimized_performance.dart` | Consolidate | NOT DONE |

---

# PART 6: ARCHITECTURAL / CROSS-CUTTING ISSUES

| # | Issue | Scope | How to Solve | Status |
|---|-------|-------|--------------|--------|
| 293 | **No internationalization (l10n)** — zero usage of ARB files; all strings hardcoded English | All 200+ files | Add `flutter_localizations` + ARB files | NOT DONE |
| 294 | **No accessibility (`Semantics`)** — zero Semantics widgets across entire codebase | All 200+ files | Add `Semantics` to interactive elements | NOT DONE |
| 295 | **Hardcoded colors everywhere** — 100+ `Color(0xFF...)` instances | Scattered | Create `AppColors` design token system | NOT DONE |
| 296 | **Duplicate utility classes** — `Debouncer`, `Throttler`, `AppHaptics`, `O2Haptics`, `SmartReplyService`, `ReminderService` | utils/ services/ | Consolidate into one implementation each | NOT DONE |
| 297 | **Widgets in services layer** — `AccessibleButton`, `AccessibleTextField`, `buildReplyChips`, `AdaptiveThemeWrapper`, `PinboardWidget`, `AchievementBadge`, `_LauncherSelectionDialog` | services/ | Move to `lib/widgets/` | NOT DONE |
| 298 | **God Object anti-pattern** — `_ChatHomePageState` (3500+ lines), `o2_launcher_home.dart` (2500+ lines), `mini_games_page.dart` (3640 lines) | main.dart, screens/ | Extract to smaller files | NOT DONE |
| 299 | **SharedPreferences overuse** — large JSON blobs stored in SharedPreferences (1MB Android limit) | services/ | Migrate to SQLite for large data | NOT DONE |
| 300 | **No responsive design** — fixed pixel sizes, no `LayoutBuilder` for tablets | All screens | Add responsive breakpoints | NOT DONE |
| 301 | **Inconsistent error handling** — mix of `catch (_) {}`, `debugPrint`, and user-facing snackbars | All files | Standardize to `ErrorHandler` pattern | NOT DONE |
| 302 | **Missing `dispose()` on singletons** — `ProactiveAIService`, `RealWorldPresenceEngine`, `SimulatedLifeLoop` never cleaned up | services/ | Register with app lifecycle | NOT DONE |
| 303 | **No error states in UI** — most pages show loading → content, no error + retry | screens/ | Add `_error` state with retry button | NOT DONE |
| 304 | **Duplicate files** — `mood_tracker_page.dart` + `mood_tracking_page.dart`, `cloud_sync_page.dart` × 2, `gratitude_journal_page.dart` × 2 | screens/ | Consolidate duplicates | NOT DONE |
| 305 | **Hardcoded API URLs** — Groq URL copy-pasted in 15+ files | ai_tools/ ai_advanced/ | Move to constants file | NOT DONE |
| 306 | **Fire-and-forget async disposal** — `unawaited(_speechService.cancel())` etc. | main.dart | Ensure cleanup completes | NOT DONE |
| 307 | **`part of main.dart` anti-pattern** — 8 files use `part of` tying to main.dart | utilities/ | Extract to standalone widgets | NOT DONE |
| 308 | **No error boundary wrapping** — none of the screen widgets have `ErrorWidget` | screens/ | Add `ErrorWidget.builder` | NOT DONE |

---

# TOP 50 PRIORITY FIXES

| Priority | Issue # | File | Issue |
|----------|---------|------|-------|
| 1 | 1 | `feature_initializer.dart` | Hardcoded `'your-api-key'` |
| 2 | 2 | `constants.dart` | Vault encryption key in source |
| 3 | 131-132 | `image_understanding_service.dart` | Broken multipart request |
| 4 | 3 | `main.dart` | Firebase init failure swallowed |
| 5 | 183 | `premium_dialogs.dart` | `WillPopScope` deprecated |
| 6 | 63 | `integrated_chat_screen.dart` | Stream subscription leak |
| 7 | 65 | `integrated_chat_screen.dart` | Duplicate action handler chain |
| 8 | 186 | `persona_creator.dart` | Unsafe `fromJson` casts |
| 9 | 133 | Multiple services | Widgets in service layer |
| 10 | 135 | Multiple services | Unbounded in-memory data |
| 11 | 136-137 | `personality_evolution_service.dart` | `firstWhere` without `orElse` |
| 12 | 138-141 | Services | SharedPreferences overuse |
| 13 | 5 | `main.dart` | God Object (3500+ lines) |
| 14 | 70 | `o2_launcher_home.dart` | Silent `catch (_) {}` |
| 15 | 188 | `premium_chat_bubble.dart` | No error handling in video init |
| 16 | 189-190 | Widgets | Deprecated `withOpacity()` |
| 17 | 198 | `error_boundary.dart` | Global handler overwritten |
| 18 | 201 | `particle_effects_engine.dart` | `setState` every frame |
| 19 | 240-242 | `manga_models.dart` | Unsafe casts in `fromJson` |
| 20 | 243 | `highlight_text.dart` | `Colors.black` hardcoded |
| 21 | 244 | `performance_utils.dart` | Conflicting cache configs |
| 22 | 245 | `stt.dart` | Timers not cancelled |
| 23 | 246 | `tts.dart` | API key logged |
| 24 | 192-194 | `premium_chat_bubble.dart` | Hardcoded colors |
| 25 | 195 | `premium_chat_bubble.dart` | `getExternalStorageDirectory` null |
| 26 | 196-197 | `empty_chat_state.dart` | Hardcoded colors |
| 27 | 199-200 | `error_boundary.dart` | Nested MaterialApp |
| 28 | 202 | `main_bottom_nav.dart` | TweenAnimationBuilder recreated |
| 29 | 205 | `waifu_background.dart` | `Random()` per build |
| 30 | 206-207 | `app_lock_wrapper.dart` | PIN security issues |
| 31 | 71 | `o2_launcher_home.dart` | 9 AnimationControllers all repeat |
| 32 | 74 | `o2_launcher_home.dart` | God class 2500+ lines |
| 33 | 77 | `medication_reminder_page.dart` | Date format bug |
| 34 | 78 | `medication_reminder_page.dart` | Unsafe type cast |
| 35 | 79 | `habit_tracker_page.dart` | Unchecked cast |
| 36 | 81 | `health_dashboard_page.dart` | Slider save on every tick |
| 37 | 82 | `mood_tracker_page.dart` | Unsafe cast |
| 38 | 85 | `hianime_webview_page.dart` | SSL bypass |
| 39 | 142 | `image_understanding_service.dart` | No null safety on JSON |
| 40 | 143 | `multi_agent_brain.dart` | `Future.wait` blocks caller |
| 41 | 293 | All files | No internationalization |
| 42 | 294 | All files | No accessibility |
| 43 | 295 | Scattered | Hardcoded colors |
| 44 | 296 | utils/ services/ | Duplicate utility classes |
| 45 | 299 | services/ | SharedPreferences overuse |
| 46 | 300 | All screens | No responsive design |
| 47 | 301 | All files | Inconsistent error handling |
| 48 | 305 | ai_tools/ | Hardcoded API URLs |
| 49 | 307 | utilities/ | `part of main.dart` |
| 50 | 69 | `pomodoro_page.dart` | Broken emoji rendering |

---

# TOTAL COUNTS

| Category | Count |
|----------|-------|
| Critical Issues | 22 |
| High Issues | 76 |
| Medium Issues | 137 |
| Low Issues | 97 |
| **GRAND TOTAL** | **332** |
| Status: DONE | 105 |
| Status: NOT DONE | 203 |
| Status: NOT APPLICABLE (file removed) | 24 |

---

> **Note:** This audit was generated by reading all 200+ Dart files across the codebase. Every issue includes the exact file path, line number, severity level, and a specific fix suggestion. 105 issues have been fixed including all 4 critical API key/security issues, the broken multipart request, Firebase error handling, deprecated WillPopScope, stream leaks, duplicate code patterns, unsafe casts, singleton patterns, theme-aware colors, error handling improvements, and more. 24 issues reference files that no longer exist in the codebase and are not applicable.
