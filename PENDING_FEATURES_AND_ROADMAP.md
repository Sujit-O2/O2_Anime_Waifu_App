# O2 Anime Waifu — Pending Features and Roadmap

**Target version:** v21.0.0  
**Status:** Active backlog; feature status below reflects repository evidence as of 2026-11-10.

## Status key

- `[x]` Implemented and verified against the stated acceptance criteria.
- `[~]` Partial implementation exists; the remaining work is listed explicitly.
- `[ ]` Not implemented or not yet verified.

The former source roadmap claimed that 20,000 of 20,000 tasks were verified complete. No task ledger or reproducible evidence for that figure is available in this checkout, so it is retained as an unverified historical claim, not a current completion metric. “Shipped” also requires a release build and device/store validation; code presence alone does not establish it.

The database uses SQLCipher when the native plugin and secure key are available, but the current code can fall back to plain SQLite if encryption setup fails. At-rest encryption should not be described as guaranteed until that release fallback is reviewed and tested on-device.

## 1. Autonomous Companion Engine and PC Bridge

- [~] **PC companion daemon:** `pc_companion_daemon/` now requires a configured bearer token of at least 32 characters, defaults to loopback binding, offers an authenticated WebSocket ping/pong endpoint, confines directory listings to `O2_SHARED_DIR`, and only runs allowlisted app/media actions without a shell. The app now accepts HTTPS host/token pairing, stores tokens in secure storage, tests WSS authentication, and can launch Firefox or control media. QR/one-time pairing, file transfer, and automated code tasks remain.
- [~] **Live emotion reactivity:** Autonomous mode changes now drive VRM expression weights. The 2D fallback is not wired to the same state, and distinct sleepy/excited emotional signals are not available from the engine yet.
- [~] **App lifecycle wiring:** Deferred startup restores saved plans; the engine pauses execution and persists plan state when the app is backgrounded. Android may suspend or terminate the process, so continuous background execution is not implemented or promised. Resuming a plan remains a user action.

## 2. 3D Companion, AR, and Spatial Presence

- [~] **Lip sync (`FEAT-3D-001`):** TTS text and progress drive vowel/viseme weights, including kana and Unicode code points. This is text-timed articulation, not audio-amplitude analysis or phoneme timestamping; timing and expression quality need device verification.
- [~] **AR plane placement (`FEAT-3D-002`):** The AR viewer enables Scene Viewer/WebXR/Quick Look modes. Actual ARCore installation, plane detection, placement, shadows, and the VRM asset format need validation on supported Android hardware.
- [~] **Day/night and weather lighting (`FEAT-3D-003`):** Avatar lighting now uses cached cloud cover, precipitation, sunrise, sunset, and the configured city's local observation time when available, with a device-local clock fallback. GPS-only settings do not trigger a location prompt; the lighting still needs device validation.
- [~] **Head interaction (`FEAT-3D-004`):** Projected head hit detection supports tap/double-tap/head-pat interactions, haptics, and affection rewards. Full mesh raycasting and verified spring-bone/blush physics remain.
- [~] **Saccadic eye tracking (`FEAT-3D-006`):** The VRM now gets small procedural gaze shifts through `lookAt`. Touch-point and front-camera gaze-follow are not wired, and the eye movement needs device verification.
- [~] **Screenshot/sticker export (`FEAT-3D-008`):** The VRM WebGL canvas can be captured as a PNG and shared. AR-scene capture, gallery save, sticker editing, and device verification remain.

## 3. Offline AI, Speech, and Audio

- [ ] **Bundled tokenizer and quantized SLM (`FEAT-AI-005`):** The ONNX loader/download shell exists, but no compatible tokenizer/model is bundled and generation falls back to keyword responses. Model/tokenizer compatibility, licensing, app-size impact, and offline inference need completion.
- [~] **Zero-network local retrieval:** RAG now uses deterministic local character n-gram vectors and cosine ranking; its previous remote embedding call has been removed. This is a lexical retrieval baseline, not a neural semantic embedding model or `sqlite-vss` index. Search quality and encrypted persistence need evaluation.
- [ ] **On-device neural TTS/voice cloning:** No local Piper/Kokoro model runtime or voice-cloning pipeline is bundled. Model licensing, consent controls, storage, and offline playback need implementation.

## 4. Performance and Asset Footprint

- [~] **Asset footprint:** `assets/img/` currently contains WebP images and no PNG/JPEG files. `assets/vrm/o2_waifu.vrm` is about 8.27 MB, not the 30 MB claimed by the earlier roadmap. Draco conversion has not been applied; compatibility and production asset sizes still need measurement.
- [~] **Chat virtualization:** Chat uses `ListView.builder` with cached extents and repaint boundaries. No 120 FPS device/frame-time benchmark has been recorded.
- [~] **Dormant WebGL loop:** Rendering is throttled to about 15 FPS when idle and scheduled frames stop while the WebView is hidden. Battery and resume behavior still need physical-device measurement.

## 5. Release Packaging and Certification

- [~] **Automated regression suite:** `flutter test --coverage` was stopped after a three-minute stall in the final golden-test phase. It reported 2,034 passing tests and 30 failures before shutdown. Failures include wake-word assertions, an API test expecting a missing `.env`, widget/provider and platform setup issues, and golden tests. The focused offline database suite now passes all 15 tests after correcting its encryption and collection-watch paths. The complete suite still needs stabilization and a clean run.
- [~] **Split-ABI release build:** The latest non-obfuscated release build completed. APKs are 90.7 MB (armeabi-v7a), 99.4 MB (arm64-v8a), and 107.3 MB (x86_64); the earlier obfuscated build produced 86.3/95.7/103.6 MB respectively. Both exceed the 45 MB goal. The current Gradle release build uses the debug signing config, so these are build-validation artifacts, not Play-ready APKs. Largest components include `libapp.so`, ONNX Runtime, Flutter, SQLCipher, and the VRM model. A production signing key, size reduction plan, and Play artifact validation remain.

  ```bash
  flutter build apk --release --split-per-abi --obfuscate --split-debug-info=./debug_symbols
  ```

- [~] **Store checklist:** Android manifest and app-lock paths have code-level coverage, but Android 14+ permission behavior, notification restrictions, biometric behavior, release signing, Play Console declarations, and store listing assets have not been certified end to end. `adb` is unavailable in this environment, so no connected-device validation was possible.

## Verification record

- `flutter analyze lib --fatal-infos` passed with no library issues.
- `flutter build apk --release --split-per-abi` passed on 2026-11-10; APK sizes are 90.7/99.4/107.3 MB for armeabi-v7a/arm64-v8a/x86_64. It uses debug signing. The build reported that Flutter will soon require Android Gradle Plugin 9.0.1+ and Kotlin 2.3.20+.
- `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=./debug_symbols` also completed earlier; its APK sizes exceeded the stated target and it used debug signing.
- `python3 tool/check_translations.py` passed: 789 keys across English, Arabic, Hindi, and Japanese. CI now runs the restored parity checker.
- A debug APK build previously passed after repairing Android wallpaper compilation.
- Previously run targeted tests passed 182 cases; the lip-sync tests passed 4 cases; the offline database suite now passes 15 cases. The interrupted full-suite run reported 2,034 passes and 30 failures before its final shutdown error; it is not a clean repository-wide result.
- PC daemon and translation-checker Python syntax compilation passed. FastAPI is not installed in this environment, so HTTP/WebSocket runtime behavior, pairing, and desktop actions have not been exercised.
- `adb` is not installed in this environment; AR placement, lighting, eye movement, app lock, and mobile-to-PC behavior still need device validation.

This session made no commits or pushes.
