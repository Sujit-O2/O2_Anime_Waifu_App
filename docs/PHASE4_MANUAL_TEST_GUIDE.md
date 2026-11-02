# Phase 4 Manual Test Guide

## Test Environment Setup

### Prerequisites
- Android device or emulator (API 24+ recommended)
- Flutter SDK installed
- USB debugging enabled on device
- App installed (debug build)

### Quick Install
```bash
# Build and install
flutter build apk --debug
adb install build/app/outputs/flutter-apk/app-debug.apk

# Or run directly
flutter run
```

---

## Test Cases

### 1. VRM Overlay Basic Functionality

#### Test Case 1.1: Overlay Visibility
**Steps:**
1. Launch the app
2. Verify VRM overlay is visible (collapsed state)
3. Tap on the overlay icon

**Expected:**
- [ ] Overlay appears in collapsed state (small circular icon)
- [ ] Tap expands the overlay to show 3D model
- [ ] Header shows "O2 Companion" title
- [ ] Working indicator dot is visible

**Actual Result:** __________

---

#### Test Case 1.2: Collapse Overlay
**Steps:**
1. Expand the overlay
2. Swipe down from the top of the overlay
3. Tap the close (X) button in header

**Expected:**
- [ ] Swipe down collapses the overlay
- [ ] Close button collapses the overlay
- [ ] Overlay returns to circular icon state

**Actual Result:** __________

---

#### Test Case 1.3: Drag to Move
**Steps:**
1. Expand the overlay
2. Press and drag anywhere on the overlay
3. Try dragging to screen edges

**Expected:**
- [ ] Overlay follows finger movement
- [ ] Cannot be dragged off-screen (clamped to boundaries)
- [ ] Position persists after drag

**Actual Result:** __________

---

### 2. Full-Screen Mode

#### Test Case 2.1: Enter Full-Screen
**Steps:**
1. Expand the overlay
2. Tap the "Full Screen" button (green icon, 4 arrows)

**Expected:**
- [ ] Overlay expands to full screen
- [ ] Model takes up entire screen
- [ ] Header shows "O2 Companion" with exit button
- [ ] Drag to move is disabled
- [ ] Background is solid dark color

**Actual Result:** __________

---

#### Test Case 2.2: Exit Full-Screen
**Steps:**
1. Enter full-screen mode
2. Tap the exit full-screen button (top-right)
3. Tap the close button (X)

**Expected:**
- [ ] Exit button returns to normal overlay
- [ ] Close button returns to normal overlay
- [ ] Overlay is back to expandable size
- [ ] Drag to move is re-enabled

**Actual Result:** __________

---

#### Test Case 2.3: Full-Screen Actions
**Steps:**
1. Enter full-screen mode
2. Try tapping on the model
3. Try tapping action buttons

**Expected:**
- [ ] Model responds to taps (animations)
- [ ] Action buttons are NOT visible in full-screen
- [ ] Only header with exit/close buttons visible

**Actual Result:** __________

---

### 3. Model Selection

#### Test Case 3.1: Open Model Selection
**Steps:**
1. Expand the overlay
2. Tap the "Change Model" button (blue person icon)

**Expected:**
- [ ] Bottom sheet appears
- [ ] Shows "Select VRM Model" title
- [ ] Lists available models (at least "O2 Waifu" - bundled)
- [ ] Each model shows icon, name, and subtitle

**Actual Result:** __________

---

#### Test Case 3.2: Select Bundled Model
**Steps:**
1. Open model selection
2. Tap on "O2 Waifu" (bundled model)

**Expected:**
- [ ] Bottom sheet closes
- [ ] Loading indicator appears
- [ ] Model loads and displays in overlay
- [ ] Error message if load fails

**Actual Result:** __________

---

#### Test Case 3.3: Single Model Auto-Select
**Steps:**
1. If only one model is available
2. Tap "Change Model" button

**Expected:**
- [ ] No bottom sheet appears
- [ ] Model loads directly

**Actual Result:** __________

---

### 4. Settings Panel

#### Test Case 4.1: Open Settings
**Steps:**
1. Expand the overlay
2. Tap the "Settings" button (orange gear icon)

**Expected:**
- [ ] Bottom sheet appears
- [ ] Shows "VRM Settings" title
- [ ] Three toggle switches visible:
  - Low Performance Mode
  - Enable Animations
  - Auto-load Default Model
- [ ] Done button at bottom

**Actual Result:** __________

---

#### Test Case 4.2: Toggle Low Performance Mode
**Steps:**
1. Open settings
2. Toggle "Low Performance Mode" ON
3. Exit settings
4. Collapse and re-expand overlay

**Expected:**
- [ ] Toggle switches state immediately
- [ ] Settings persist while app is open
- [ ] Model quality may appear lower (if reloaded)

**Actual Result:** __________

---

#### Test Case 4.3: Toggle Enable Animations
**Steps:**
1. Open settings
2. Toggle "Enable Animations" OFF
3. Exit settings
4. Observe model behavior

**Expected:**
- [ ] Toggle switches state immediately
- [ ] Model stops any current animations
- [ ] Idle animations no longer play

**Actual Result:** __________

---

#### Test Case 4.4: Toggle Auto-load Default Model
**Steps:**
1. Open settings
2. Toggle "Auto-load Default Model" OFF
3. Close and reopen app

**Expected:**
- [ ] Toggle switches state immediately
- [ ] Note: Persistence across restarts not yet implemented

**Actual Result:** __________

---

### 5. Screenshot Feature

#### Test Case 5.1: Screenshot Button
**Steps:**
1. Expand the overlay
2. Tap the "Screenshot" button (purple camera icon)

**Expected:**
- [ ] SnackBar appears at bottom
- [ ] Message: "Screenshot feature coming soon!"
- [ ] No actual screenshot is taken (feature stubbed)

**Actual Result:** __________

---

### 6. Animation System

#### Test Case 6.1: Idle Animation
**Steps:**
1. Expand the overlay with model loaded
2. Wait and observe

**Expected:**
- [ ] Model plays subtle idle animation (breathing)
- [ ] Animation loops continuously

**Actual Result:** __________

---

#### Test Case 6.2: Expand Animation Trigger
**Steps:**
1. Collapse the overlay
2. Expand the overlay

**Expected:**
- [ ] Analytics tracks expand event
- [ ] Model may play a reaction animation

**Actual Result:** __________

---

#### Test Case 6.3: Model Load Success Animation
**Steps:**
1. Change to a different model
2. Wait for model to load

**Expected:**
- [ ] Model plays success/dance animation briefly
- [ ] Analytics tracks load success

**Actual Result:** __________

---

### 7. Error Handling

#### Test Case 7.1: Invalid Model Path
**Steps:**
1. Attempt to load a non-existent model path
2. Observe error handling

**Expected:**
- [ ] Error message displayed
- [ ] Retry button appears
- [ ] Analytics tracks error

**Actual Result:** __________

---

#### Test Case 7.2: WebGL Not Supported
**Steps:**
1. Test on device without WebGL support
2. Or simulate WebGL failure

**Expected:**
- [ ] Error message: "WebGL is not available"
- [ ] Retry button appears

**Actual Result:** __________

---

### 8. Edge Cases

#### Test Case 8.1: Rapid Expand/Collapse
**Steps:**
1. Rapidly tap to expand and collapse multiple times

**Expected:**
- [ ] No crashes or freezes
- [ ] State transitions smoothly
- [ ] Analytics counts each event

**Actual Result:** __________

---

#### Test Case 8.2: Small Screen Test
**Steps:**
1. Use device/emulator with small screen (< 5 inches)
2. Expand overlay

**Expected:**
- [ ] Overlay sizes appropriately
- [ ] All UI elements visible
- [ ] Action buttons fit in row

**Actual Result:** __________

---

#### Test Case 8.3: Large Screen Test
**Steps:**
1. Use tablet or large screen (> 7 inches)
2. Expand overlay

**Expected:**
- [ ] Overlay sizes appropriately
- [ ] Model displays correctly
- [ ] All UI elements visible

**Actual Result:** __________

---

#### Test Case 8.4: Device Rotation
**Steps:**
1. Expand overlay
2. Rotate device from portrait to landscape

**Expected:**
- [ ] Overlay adjusts to new dimensions
- [ ] Model maintains aspect ratio
- [ ] No layout issues

**Actual Result:** __________

---

#### Test Case 8.5: Device Rotation in Full-Screen
**Steps:**
1. Enter full-screen mode
2. Rotate device

**Expected:**
- [ ] Full-screen adjusts to new orientation
- [ ] Model fills entire screen
- [ ] Header remains at top

**Actual Result:** __________

---

## Test Summary

### Passed: ____ / 15

### Failed: ____ / 15

### Blocked: ____ / 15

---

## Known Issues (Expected)

1. **Screenshot Feature** - Shows "coming soon" message (not yet implemented)
2. **Settings Persistence** - Settings don't persist across app restarts
3. **Model Validation** - No validation for corrupt/invalid models

---

## Bug Report Template

If you find any bugs, please report:

```
Feature: [e.g., Full-Screen Mode]
Test Case: [e.g., 2.1 Enter Full-Screen]
Steps to Reproduce:
1. 
2. 
3. 

Expected Result:

Actual Result:

Device/Emulator:
- Model: 
- OS Version: 
- Flutter Version: 

Screenshots/Video:
```

---

## Performance Notes

### Memory Usage
- Bundled model: ~5-10MB cached
- Custom models: Cached in app directory
- No automatic cache cleanup

### GPU Usage
- High in full-screen mode
- Reduced in low performance mode
- Animations use GPU acceleration

### Battery Impact
- Full-screen + animations = highest power usage
- Low performance mode = reduced power usage

---

## Next Steps After Testing

1. Fix any failed test cases
2. Implement screenshot functionality
3. Add settings persistence
4. Add model validation
5. Write automated tests
6. Performance testing
7. Build release APK

---

## Files to Check for Issues

- `lib/widgets/vrm/vrm_companion_overlay.dart` - Main widget
- `lib/services/vrm/vrm_model_service.dart` - Model loading
- `lib/services/vrm/vrm_animation_service.dart` - Animations
- `lib/core/providers/vrm_overlay_settings.dart` - Settings

---

**Test Date:** __________
**Tester:** __________
**Device:** __________
