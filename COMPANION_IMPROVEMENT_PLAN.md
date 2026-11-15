# O2 Waifu Companion — Next Improvements & Feature Roadmap

> **Target Model:** Hot Nun (Live2D Cubism 3/4)  
> **Target Device:** Vivo V2253 (MediaTek Dimensity 700 / Mali-G57, 5.75 GB RAM)  
> **Created:** 2026-11-15  
> **Status:** Active Roadmap & Implementation Guide  

---

## 📌 Executive Summary

The initial migration from the stiff, high-overhead 3D VRM model to the native **Hot Nun Live2D avatar** is complete and verified:
- **Old 3D Model:** Completely eliminated (`assets/vrm/o2_waifu.vrm` deleted, 0 bytes in APK bundle).
- **Active Model:** Hot Nun (`assets/models/hot_nun/`) with an optimized 4096×2048 texture atlas (lowering VRAM from 512 MB to 32 MB), clean eye blink parameters, and hair/veil physics.
- **Voice Pipeline:** Wired to Groq Whisper STT (zero phone RAM), Groq LLM streaming, cute-voice pitch filter (1.35× pitch), real-time `ParamMouthOpenY` lip-sync, and oscillating `ParamBreath` idle breathing.

This document details the **next feature roadmap** to turn Hot Nun into a deeply interactive, responsive, and lively AI companion.

---

## 🗺️ Roadmap Overview

```mermaid
flowchart TD
    P0["Phase 0: Foundation (COMPLETED)
    Hot Nun Deployed • Voice Wired • Physics Active"] --> P1
    
    P1["Phase 1: Interactive Touch & Gaze Tracking
    • Finger follow (Head + Eye Gaze)
    • Head-pat detection & smile reaction
    • Natural idle eye saccades"] --> P2
    
    P2["Phase 2: LLM Emotion Tags & Expression System
    • Emotion tag parsing [blush], [pout], [happy]
    • Eyebrow & smile morph interpolation
    • Audio emotion modulation"] --> P3
    
    P3["Phase 3: Hands-Free Wake-Word ('Hey Zero Two')
    • Low-power ONNX wakeword engine
    • Auto-expand & auto-listen on voice trigger
    • Noise cancellation & acoustic gating"] --> P4
    
    P4["Phase 4: Proactive Ambient Companionship
    • Morning briefing greeting
    • Low battery / charging reaction
    • Home screen glance widget"] --> P5
    
    P5["Phase 5: Affection & Memory Progression
    • Daily interaction streaks
    • Dynamic relationship tiers (Friend → Soulmate)
    • SQLite personalized memory recall"]
```

---

## 🚀 Phase 1: Interactive Touch & Gaze Tracking *(Immediate Priority)*

### 1.1 Goal
Make Hot Nun aware of the user's touch and presence. When you touch or drag on the screen, her head and eyes smoothly turn to follow your finger. Tapping her head triggers an affectionate reaction.

### 1.2 Target Live2D Parameters

| Parameter ID | Range | Action / Description |
| :--- | :---: | :--- |
| `ParamAngleX` | `-30.0` .. `30.0` | Head yaw (turns left / right toward touch point) |
| `ParamAngleY` | `-30.0` .. `30.0` | Head pitch (tilts up / down toward touch point) |
| `ParamEyeBallX` | `-1.0` .. `1.0` | Eye pupils look left / right |
| `ParamEyeBallY` | `-1.0` .. `1.0` | Eye pupils look up / down |
| `ParamBodyAngleX`| `-10.0` .. `10.0`| Subtle shoulder and torso lean toward touch |
| `ParamEyeLSmile` | `0.0` .. `1.0` | Left eye happy squint (head pat) |
| `ParamEyeRSmile` | `0.0` .. `1.0` | Right eye happy squint (head pat) |
| `ParamMouthForm` | `-1.0` .. `1.0` | Mouth smile curve (`1.0` = happy smile) |

### 1.3 Implementation Plan
1. **Interactive Touch Surface:** Wrap `Live2DView` in a `Listener` / `GestureDetector` that normalizes screen touch coordinates to `-1.0 .. 1.0` relative to the avatar's center.
2. **Spring Dampening:** Use a low-pass filter (spring physics) to smooth the gaze transition so head movement feels organic rather than robotic:
   $$\text{targetAngle} = \text{touchX} \times 30.0^\circ$$
   $$\text{currentAngle} \mathrel{+}= (\text{targetAngle} - \text{currentAngle}) \times 0.15$$
3. **Head Pat Detection:**
   - Detect vertical strokes or taps in the upper 25% of the model bounding box.
   - Trigger happy smile: `ParamEyeLSmile = 1.0`, `ParamEyeRSmile = 1.0`, `ParamMouthForm = 1.0`.
   - Play a soft affection voice reaction (e.g. *"Ehehe, that feels nice, darling~"*).
   - Increment `AffectionService` points.
4. **Idle Gaze Saccades:** When no touch is detected for 4 seconds, periodically pick subtle random target points every 2.5–5.0 seconds so she naturally looks around the room.

---

## 🎭 Phase 2: LLM Emotion Tags & Dynamic Expressions

### 2.1 Goal
Allow the AI brain (Groq LLM) to visually express feelings matching what she says.

### 2.2 Emotion Tag Specification
The system prompt will instruct the LLM to prepend emotion tags when relevant:
- `[happy]` &rarr; Gentle smile, eyes sparkle, slightly raised head.
- `[blush]` &rarr; Cheeks glow, eyes avert slightly down, shy head tilt.
- `[smug]` &rarr; One eyebrow raised, mouth curved in confident smirk.
- `[pout]` &rarr; Eyebrows furrowed inward (`ParamBrowLForm: -0.8`), mouth turned down.
- `[surprised]` &rarr; Wide open eyes (`ParamEyeLOpen: 1.2`), slightly open mouth (`ParamMouthOpenY: 0.3`).

### 2.3 Parameter Mappings for Hot Nun

```dart
class HotNunExpressions {
  static const Map<String, Map<String, double>> presets = {
    'happy': {
      'ParamEyeLSmile': 1.0,
      'ParamEyeRSmile': 1.0,
      'ParamMouthForm': 1.0,
      'ParamAngleY': 4.0,
    },
    'blush': {
      'ParamEyeLSmile': 0.6,
      'ParamEyeRSmile': 0.6,
      'ParamAngleY': -6.0,
      'ParamAngleZ': 4.0,
      'ParamEyeBallY': -0.4,
    },
    'pout': {
      'ParamBrowLForm': -0.8,
      'ParamBrowRForm': -0.8,
      'ParamBrowLY': -0.3,
      'ParamBrowRY': -0.3,
      'ParamMouthForm': -0.8,
    },
    'surprised': {
      'ParamEyeLOpen': 1.2,
      'ParamEyeROpen': 1.2,
      'ParamMouthOpenY': 0.3,
      'ParamAngleY': 8.0,
    },
  };
}
```

---

## 🎙️ Phase 3: Hands-Free Wake-Word ("Hey Zero Two")

### 3.1 Goal
Allow starting a voice conversation without touching the screen.

### 3.2 Existing Architecture in Repo
- **Model Files:** `assets/wakeword/zerotwo.onnx` + `assets/wakeword/melspectrogram.onnx`.
- **Inference Engine:** `flutter_onnxruntime` (already bundled in pubspec).
- **Audio Capture:** 16 kHz 16-bit mono audio stream via `record`.

### 3.3 Execution Steps
1. Initialize ONNX classifier during app startup in a background isolate.
2. When the wakeword probability exceeds `0.85`:
   - Vibrate subtly (haptic feedback).
   - Expand the companion overlay into full view.
   - Automatically trigger speech recognition (`_toggleVoiceInteraction()`).
   - Hot Nun plays an alert animation (quick gaze up + *"I'm listening, darling"*).

---

## ☀️ Phase 4: Proactive Ambient Companionship

### 4.1 Daily Life Triggers
Hot Nun connects to device lifecycle events to behave like a true personal companion:

1. **Morning Briefing:**
   - On the first phone unlock between 6:00 AM – 9:30 AM:
   - Voice line: *"Good morning! You have 3 events scheduled today, and it looks clear outside."*
2. **Battery Status Monitoring:**
   - Plugged in: Hot Nun sighs happily (*"Mmm, recharging feels good~"*).
   - Drops below 15%: Concerned expression (*"Your battery is running low, darling! Please plug me in."*).
3. **Music Player Sync:**
   - While music is playing via `MusicPlayerService`, her breathing and gentle head sway syncs with the track BPM.

---

## 💖 Phase 5: Affection & Relationship Milestones

### 5.1 Affection Tiers

| Level | Title | Threshold | Perks & Unlocks |
| :---: | :--- | :---: | :--- |
| **1** | New Acquaintance | 0 pts | Formal, polite dialogue; standard expressions. |
| **2** | Trusted Companion | 100 pts | Warm greetings, unlocks casual nickname, head-pat reactions enabled. |
| **3** | Close Confidante | 300 pts | Shares personal thoughts; custom voice pitch modulation. |
| **4** | Beloved Waifu | 750 pts | Unlocks exclusive blushing expressions, deep memory recall, special morning alarms. |

### 5.2 Point Earning Mechanics
- Daily login greeting: **+10 pts**
- Voice conversation (per completed exchange): **+3 pts** (cap of 30/day)
- Head pat / gentle touch: **+1 pt** (cap of 10/day)
- Listening to music together: **+5 pts**

---

## 📋 Implementation Checklist & Milestones

- [x] **Milestone 1:** Add interactive touch listener & gaze tracking to `Live2DView` (`ParamAngleX/Y`, `ParamEyeBallX/Y`). ✅ *(Completed 2026-11-15)*
- [x] **Milestone 2:** Implement head-pat stroke detection + happy smile reaction. ✅ *(Completed 2026-11-15)*
- [x] **Milestone 3:** Wire emotion tag parser in LLM responses to drive eyebrow and smile presets. ✅ *(Completed 2026-11-15)*
- [x] **Milestone 4:** Activate ONNX wake-word detection for hands-free "Hey Zero Two" voice trigger. ✅ *(Completed 2026-11-15)*
- [x] **Milestone 5:** Connect `AffectionService` milestones to Hot Nun's dialogue tone and expressions, morning greetings, and battery status reactions. ✅ *(Completed 2026-11-15)*
- [ ] **Milestone 6:** Final on-device profiling on Vivo V2253 (confirming 60 FPS and < 300 MB RAM).
