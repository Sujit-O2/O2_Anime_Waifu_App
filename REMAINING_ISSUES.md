# Remaining Issues - Quick Fix Guide

> **Last Updated:** July 25, 2026
> **Flutter Analyze:** 0 errors, 0 warnings, 2 harmless info
> **Security Fixes:** SEC-001 ✅ SEC-004 ✅

---

## 🟡 REMAINING INFO-LEVEL ISSUES (Harmless)

| # | File | Line | Issue | Status |
|---|------|------|-------|--------|
| 1 | `couples_mode_page.dart` | 836 | BuildContext async gap (already guarded by `mounted`) | Harmless |
| 2 | `holographic_card.dart` | 77 | Missing type annotation (cosmetic) | Harmless |

---

## 🔧 REMAINING PHASE 2 TASKS

| Task | Est. Hours | Status |
|------|------------|--------|
| Extract ChatHomePageState into MVC pattern | 16h | NOT DONE |
| Add repository pattern (ChatRepository, etc.) | 8h | NOT DONE |
| Migrate screens to use get_it DI (`sl<SpeechService>()`) | 4h | NOT DONE |
| Add unit tests for critical services | 12h | NOT DONE |
| Add widget tests for key components | 8h | NOT DONE |
| Add integration tests | 4h | NOT DONE |
| Migrate remaining SharedPreferences to PrefsCache | 2h | NOT DONE |

---

## 📊 PRIORITY

1. **Phase 2 remaining tasks** — Add tests, repository pattern, MVC extraction
2. **Phase 3 features** — Onboarding, i18n, accessibility, Crashlytics
3. **Phase 4 advanced** — Real-time voice, voice cloning, on-device LLM

---

## 🔧 Quick Fix Commands

```bash
# Auto-fix style issues
dart fix --apply

# Check remaining
flutter analyze
```
