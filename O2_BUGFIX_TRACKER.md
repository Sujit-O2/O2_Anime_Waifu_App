# O2-WAIFU Bug Fix Tracker

| Field | Details |
|---|---|
| Branch | `w-02` |
| Started | 2026-10-29 01:38 IST |
| Updated | 2026-10-29 |
| Status | Fixes implemented; analysis and debug APK build passed |

## Issue summary

| # | Issue | Severity | Status |
|---|---|---|---|
| 1 | Chat content overflows and overlaps the navigation bar | Critical | Fixed |
| 2 | VRM overlay violates the `Stack` positioning contract | High | Fixed |
| 3 | VRM overlay shows a filename instead of a 3D model | High | Fixed in implementation; device rendering still needs a visual check |

## Fixes

### 1. Chat layout overflow

The chat tab's outer `Column` did not constrain the chat content to the available height. The caller supplies a `Column` containing the companion banner and an expanded chat list; the helper now gives that complete widget the remaining space with `Expanded`. This keeps the input area in the viewport and the messages scrollable.

**Changed:** `lib/screens/chat/chat_ui_helpers.dart`

### 2. VRM overlay positioning

The overlay now returns `Positioned` directly from its `build` method, so it is a direct child of the parent `Stack`. `ListenableBuilder` updates the companion activity indicator without wrapping or relocating the `Positioned` widget. The draggable overlay is clamped to the screen bounds.

**Changed:** `lib/widgets/vrm/vrm_companion_overlay.dart`

### 3. Actual VRM rendering

The expanded overlay now hosts an `InAppWebView` scene using Three.js and `@pixiv/three-vrm` to load the bundled VRM file. The expanded panel includes a status indicator, close control, loading state, and an unavailable/error message. The compact draggable orb remains available when collapsed.

The 3D renderer downloads its JavaScript modules from a CDN, so first render requires network access. Static analysis cannot confirm WebView/WebGL rendering on a device.

**Changed:** `lib/widgets/vrm/vrm_companion_overlay.dart`

## Verification

- [x] `flutter analyze lib/screens/chat/chat_ui_helpers.dart lib/widgets/vrm/vrm_companion_overlay.dart` — no issues found.
- [x] `flutter build apk --debug` — succeeded.
- [ ] Open chat on Android and confirm the banner, scrolling list, input, and bottom navigation do not overlap.
- [ ] Expand the VRM overlay on Android with network access and confirm the bundled model renders; check drag bounds and close control.
- [ ] Build and launch the arm64 release APK.

## Changelog

| Time | Action |
|---|---|
| 01:38 IST | Created tracker and began diagnosis. |
| 2026-10-29 | Fixed chat sizing, rewrote VRM overlay rendering and positioning, passed targeted Flutter analysis, and built the debug APK. |
