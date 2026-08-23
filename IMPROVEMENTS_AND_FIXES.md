# Remaining Improvements & Fixes

> **Last Updated:** July 24, 2026

---

## 🎯 TOP REMAINING IMPROVEMENTS

### 🎨 UI/UX Polish

1. **Chat Bubble Animations** — Spring physics with overshoot
2. **Theme Transition Effects** — Animated color transitions (300ms)
3. **Loading States** — Custom shimmer skeletons for chat/lists
4. **Empty States** — Illustrated empty states with Zero Two artwork
5. **Pull-to-Refresh Customization** — Custom Zero Two animated refresh indicator

### ⚡ Performance Optimizations

6. **Chat List Virtualization** — Message pagination (load 50 at a time)
7. **Image Caching Strategy** — `cached_network_image` with disk cache
8. **Memory Management** — Audit all `dispose()` methods
9. **Asset Optimization** — Convert large GIFs to WebP/Lottie
10. **Database Indexing** — SQLite with indexes for messages/memories

### 🧠 AI & Features

11. **Offline Mode** — Cache last 10 AI responses, fallback to local templates
12. **Voice Message Transcription** — Save voice message transcripts in chat history
13. **Smart Reply Suggestions** — Show 3 quick reply chips after AI message
14. **Conversation Search** — Full-text search across chat history
15. **AI Response Regeneration** — Long-press message → "Regenerate" option

### 🔒 Privacy & Security

16. **Biometric Lock** — Optional fingerprint/face unlock for app
17. **Encrypted Backups** — End-to-end encrypted backups with user password
18. **Anonymous Analytics** — Optional crash reporting (Firebase Crashlytics)

### 📱 Android-Specific

19. **Dynamic Colors (Material You)** — Extract colors from wallpaper (Android 12+)
20. **Predictive Back Gesture** — Android 14 predictive back animation

---

## 🔥 REMAINING CRITICAL FIXES

### Memory Leaks
**Check these services for proper disposal:**
- `ProactiveAIService` — Timers may not cancel
- `WakeWordService` — Audio resources leak
- `MusicPlayerService` — MediaPlayer not released

### Duplicate SpeechService Instances
- `_ChatHomePageState` creates its own `SpeechService()` while get_it also registers one
- **Fix:** Migrate to `sl<SpeechService>()`

### MemoryService DI Registration
- `sl.registerLazySingleton<MemoryService>(() => MemoryService())` assumes no-arg constructor
- **Fix:** Verify constructor or register with factory

---

## 📊 Recommended Priority

**Phase 2 (Architecture):**
1. Extract ChatHomePageState into MVC
2. Add repository pattern
3. Migrate screens to get_it DI
4. Add tests

**Phase 3 (Features):**
5. Onboarding flow
6. i18n support
7. Accessibility
8. Crashlytics + Analytics

**Phase 4 (Advanced):**
9. Real-time voice calls
10. Voice cloning
11. On-device LLM

---

## 🛠️ Quick Wins (< 30 min each)

1. **Add haptic feedback** to all buttons
2. **Swipe to delete** chat messages
3. **Long-press to copy** message text
4. **Double-tap to favorite** messages
5. **Shake to clear** chat (with undo)

---

## 📱 Testing Background Notifications

### Manual Test:
1. Enable "True Background Proactive" in settings
2. Force-stop the app completely
3. Wait 30-60 minutes
4. Check if notification appears

### Debug Test:
1. Go to Debug screen
2. Tap "Test Proactive Notification"
3. Should appear immediately
