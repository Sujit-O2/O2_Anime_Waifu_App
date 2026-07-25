# 📋 Zero Two (anime_waifu) — Remaining Issues & Roadmap

> **Last Updated:** July 24, 2026
> **Flutter Analyze:** 0 errors, 0 warnings, 2 harmless info
> **Completed Items:** 27 issues fixed across all categories

---

## 🔴 CRITICAL BUGS (Remaining)

### BUG-001: Monolithic main.dart (3000+ lines)
- **File:** `lib/main.dart`
- **Issue:** Contains `_ChatHomePageState` (~3000+ lines), 8 `part` file imports, ALL chat logic, voice, wake word, proactive messaging, personality engine, and UI in a single file.
- **Impact:** Impossible to test, debug, or maintain. Any edit risks breaking everything. Merge conflicts guaranteed.
- **Solution:** Extract `_ChatHomePageState` into `lib/screens/chat/chat_home_page.dart`. Move each `part` file to standalone screens. Split chat logic into `ChatController`, `ChatActions`, `ChatState`.

### BUG-002: Chat State Duplication (Provider vs Local)
- **File:** `lib/main.dart` (_ChatHomePageState)
- **Issue:** Dozens of getter/setter pairs bridge local state to providers, but data lives in BOTH places. `setState()` is called alongside `notifyListeners()`.
- **Impact:** Unnecessary rebuilds, potential state inconsistencies, wasted memory.
- **Solution:** Complete migration to providers. Remove all local state mirrors. Use only provider getters/setters.

### BUG-005: Chat Service Layer Duplication
- **Issue:** `_ChatHomePageState._sendToApiAndReply()` contains API call, response parsing, action dispatching, TTS, and UI updates all in one 300+ line method.
- **Solution:** Split into service-method calls: `ApiService.send()`, `ActionDispatcher.handle()`, `TtsService.speak()`.

---

## 🏗️ ARCHITECTURE & STRUCTURE ISSUES (Remaining)

### ARCH-001: No Proper State Management
- **Issue:** Provider used inconsistently. `_ChatHomePageState` is a 3000+ line god class with getter/setter bridges to providers.
- **Solution:** Move all state to providers or migrate to Riverpod/Bloc.

### ARCH-003: No Repository Pattern
- **Issue:** `BaseRepository<T>` exists but is unused. `FirestoreService` has 30+ methods.
- **Solution:** Create typed repositories (ChatRepository, AffectionRepository, etc.).

### ARCH-004: No UI/Business Logic Separation
- **Issue:** Screens contain API calls, DB operations, and business logic directly in `build()` or `initState()`.
- **Solution:** Extract business logic into UseCases or Controllers.

### ARCH-005: 200+ Routes with No Navigation Architecture
- **Issue:** `AppRouter` has 200+ named routes. No deep linking, no route guards.
- **Solution:** Centralize all navigation. Add route guards for auth.

### ARCH-008: No CI/CD
- **Issue:** `.github/workflows/ci.yml` exists but incomplete.
- **Solution:** Configure CI with: `flutter analyze`, `flutter test`, `flutter build`.

### ARCH-009: No Internationalization (i18n)
- **Issue:** All UI strings hardcoded in English.
- **Solution:** Implement `flutter_localizations` with ARB files.

### ARCH-011: Mixed File Organization (part files)
- **Issue:** 8 `part` files of `main.dart` alongside standalone files.
- **Solution:** Move all `part` files to standalone files.

### ARCH-012: No Feature Flags System
- **Solution:** Implement a feature flag service with remote config support.

---

## ⚡ PERFORMANCE ISSUES (Remaining)

### PERF-001: Monolithic main.dart Slows Compilation
- **Solution:** Split into separate files.

### PERF-002: 500+ Widgets Created Per Chat Screen
- **Issue:** `PremiumChatBubble` creates `AnimationController` for every message.
- **Solution:** Use `ListView.builder` with `const` constructors. Pool AnimationControllers.

### PERF-004: SharedPreferences Over-Read (Partial)
- **Remaining:** Migrate all services to use `PrefsCache.instance`.

### PERF-005: Firestore Write Rate Limiting Incomplete
- **Solution:** Implement write coalescing/batching for all Firestore operations.

### PERF-007: RAG Embedding API Called Too Frequently
- **Issue:** OpenAI embedding API called on every message (30s cooldown).
- **Solution:** Increase cooldown to 5 minutes. Only embed messages >50 chars.

### PERF-009: Wake Word Watchdog Runs Constantly
- **Solution:** Only run watchdog when wake word is enabled AND in foreground.

### PERF-010: BackdropFilter Overuse
- **Solution:** Reduce usage. Use pre-blurred images or simpler decorations.

### PERF-011: No Image Compression Before Upload
- **Solution:** Compress to max 800px width before sending.

### PERF-012: No RepaintBoundary Usage
- **Solution:** Wrap animated widgets in `RepaintBoundary`.

### PERF-013: No Skeleton Loading Screens
- **Solution:** Use `ShimmerLoading` widget (exists but underused).

---

## 🔒 SECURITY VULNERABILITIES (Remaining)

### ~~SEC-001: API Keys Stored in SharedPreferences~~ ✅ DONE
- **Solution:** Migrated to `SecureKeyService` (flutter_secure_storage). API key overrides now stored encrypted.

### ~~SEC-004: No Certificate Pinning~~ ✅ DONE
- **Solution:** Implemented `CertificatePinningClient` with SHA-256 fingerprint pinning for Groq/OpenAI/Brevo.
- **Note:** Fingerprint placeholders need real values before production release.

### SEC-005: Email Sent Without User Confirmation
- **Solution:** Always show confirmation dialog before sending emails.

### SEC-006: No Data at Rest Encryption
- **Solution:** Use `sqlcipher_flutter` for encrypted SQLite.

### SEC-007: No Input Sanitization for AI Prompts
- **Solution:** Add input sanitization and prompt injection detection.

---

## 🎨 UI/UX IMPROVEMENTS (Remaining)

### UI-001: Add Error States on Empty Screens
- **Solution:** Add `PremiumErrorState` with retry button to all data-loading screens.

### UI-002: Add Skeleton Loading Placeholders
- **Solution:** Use `ShimmerLoading` widget for all data screens.

### UI-003: Add Pull-to-Refresh on Data Screens
- **Solution:** Wrap scrollable content in `RefreshIndicator`.

### UI-004: Add Empty State Illustrations
- **Solution:** Add `EmptyState` widget with illustration and CTA.

### UI-005: No Onboarding Flow
- **Solution:** Add a 3-5 screen onboarding flow.

### UI-007: No Undo for Message Deletion
- **Solution:** Show snackbar with undo button after deletion.

### UI-008: No Scroll-to-Bottom Button
- **Solution:** Add floating "scroll to bottom" button.

### UI-009: No Message Search Highlighting
- **Solution:** Highlight matching text in search results.

### UI-010: No Voice Waveform Visualization
- **Solution:** Add audio waveform visualization during TTS playback.

### UI-011: No Landscape/Tablet Support
- **Solution:** Add responsive layouts.

### UI-012: No Dark/Light Mode Toggle in UI
- **Solution:** Add visual theme mode selector.

---

## 🧪 TESTING GAPS (Remaining)

### TEST-001: Only 3 Test Files Exist
- **Solution:** Write tests for ALL 100+ services, 300+ screens, 50+ widgets.

### TEST-002: No Unit Tests for Critical Services
- **Solution:** Create tests for PersonalityEngine, AffectionService, JealousyService, RagEmbeddingService, TtsService, SpeechService, ProactiveEngineService, SimulatedLifeLoop, Memory Services, Encryption Services.

### TEST-003: No Widget Tests
- **Solution:** Create tests for ChatScreen, PremiumChatBubble, PremiumInputBar, MainBottomNav.

### TEST-004: No Integration Tests
- **Solution:** Create tests for Login → Chat → Send → Receive, Settings persistence.

### TEST-005: No Golden Tests or Performance Benchmarks
- **Solution:** Add golden tests + `flutter run --profile` benchmarks.

---

## 🚀 FEATURE SUGGESTIONS (All Pending)

### NEW-001: Unified Memory Manager
- **Add:** Create `MemoryManager` facade routing all 7 memory systems.

### NEW-002: Real Crash Reporting
- **Add:** Integrate Firebase Crashlytics.

### NEW-003: Real Analytics
- **Add:** Integrate Firebase Analytics.

### NEW-004: Push Notification System
- **Add:** Implement Firebase Cloud Messaging.

### NEW-005: Multi-Language Support
- **Add:** Implement `flutter_localizations` (English, Hindi, Japanese, Arabic).

### NEW-006: Rich Home Screen Widgets
- **Add:** Daily quote, streak counter, quick chat, mood tracker widgets.

### NEW-007: Custom Persona Creator
- **Add:** Allow users to create custom personas.

### NEW-008: Voice Cloning
- **Add:** Real voice cloning using user's voice samples.

### NEW-009: Real-Time Voice Calls
- **Add:** Streaming STT→LLM→TTS pipeline.

### NEW-010: On-Device LLM Support
- **Add:** Gemini Nano or Core ML for intelligent offline responses.

### NEW-011: Data Visualization Dashboard
- **Add:** Charts for chat activity, mood trends, relationship progression.

### NEW-012: Plugin System
- **Add:** Allow users to add custom integrations.

### NEW-013: Social Features
- **Add:** Friend activity, shared conversations, couple challenges.

### NEW-014: Adaptive UI Complexity
- **Add:** Simplify UI for new users, gradually reveal features.

### NEW-015: AI-Powered Conversation Summaries
- **Add:** Daily/weekly summaries with key topics, emotions, milestones.

### NEW-016: Gamification Expansion
- **Add:** Guilds, tournaments, battle pass, leaderboards.

### NEW-017: Code Generation (json_serializable)
- **Add:** Use `json_serializable` + `build_runner` instead of manual `fromJson`.

---

## 📊 REMAINING SUMMARY

| Area | Remaining |
|------|-----------|
| 🔴 Critical Bugs | 3 |
| 🏗️ Architecture | 8 |
| ⚡ Performance | 9 |
| 🔒 Security | 3 |
| 🎨 UI/UX | 11 |
| 🧪 Testing | 5 |
| 🚀 New Features | 17 |
| **Total** | **56** |

---

## 🎯 EXECUTION ROADMAP

### Phase 2: Architecture & Testing (Remaining — ~48h)
| Task | Est. Hours | Status |
|------|------------|--------|
| Extract ChatHomePageState into MVC | 16 | NOT DONE |
| Add repository pattern | 8 | NOT DONE |
| Migrate screens to use get_it DI | 4 | NOT DONE |
| Add unit tests for critical services | 12 | NOT DONE |
| Add widget tests for key components | 8 | NOT DONE |
| **Total** | **~48h** | **0h done** |

### Phase 3: Features (Month 2+ — ~100h)
| Task | Est. Hours |
|------|------------|
| Onboarding flow | 6 |
| Landscape/tablet support | 12 |
| i18n (English, Hindi, Japanese, Arabic) | 16 |
| Accessibility support | 12 |
| Firebase Crashlytics + Analytics | 6 |
| Custom Persona Creator | 12 |
| Unified Memory Manager | 12 |
| Data Visualization Dashboard | 12 |
| Push Notifications | 8 |
| Feature Flags System | 4 |
| **Total** | **~100h** |

### Phase 4: Advanced Features (Month 3+ — ~184h)
| Task | Est. Hours |
|------|------------|
| Real-time Voice Calls | 20 |
| Voice Cloning | 16 |
| On-Device LLM | 20 |
| Social Features | 16 |
| Plugin System | 20 |
| Image/Music/Video Generation | 36 |
| Wear OS / Desktop Support | 36 |
| Gamification Expansion | 20 |
| **Total** | **~184h** |
