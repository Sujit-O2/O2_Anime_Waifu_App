# 🎉 Release v17.0.2 — New Wake Word Engine (LiveKit 3-Stage Pipeline)

**Release Date:** August 24, 2026
**Build:** 17.0.2+5
**Branch:** w-02
**Type:** Feature Release — Wake Word Upgrade

---

## 🔊 Wake Word Engine Completely Rebuilt

The wake word detection has been upgraded from the old single-model
`zerotwo_livekit.onnx` (Dart mel pipeline) to a **3-stage LiveKit ONNX
pipeline** using the freshly trained `zerotwo.onnx` model.

### What changed

| | Old (v17.0.x) | New (v17.0.2) |
|---|---|---|
| Model | `zerotwo_livekit.onnx` (1 model) | 3 ONNX models |
| Pipeline | Dart-coded mel + delta + delta-delta | ONNX mel → embed → classify |
| Threshold | 0.55 (softmax logits) | **0.70** (direct probability) |
| Fast-pass | 0.92 | 0.90 |
| Training data | — | 6,000 positives / 37,584 negatives |
| Recall | — | **76.5%** (77.1% @ optimal 0.47) |
| False positives | — | **0.43 / hr** (≈ 1 per 2.3 h) |
| Verified live score | — | **0.992** on real "Zero Two" voice |

### New asset files (all bundled in APK)

| File | Size | Role |
|---|---|---|
| `assets/wakeword/melspectrogram.onnx` | 1.1 MB | Audio → 32-bin mel frames |
| `assets/wakeword/embedding_model.onnx` | 1.3 MB | Mel frames → 96-dim embedding |
| `assets/wakeword/zerotwo.onnx` | 3.8 MB | 16 embeddings → wake score (0–1) |

### Pipeline flow

```
Mic (16 kHz) → melspectrogram.onnx → embedding_model.onnx → zerotwo.onnx → score ≥ 0.70 → 🔊 DETECTED
```

### Detection thresholds

| Mode | Threshold | Fast-pass | Use when |
|---|---|---|---|
| **Default** | **0.70** | 0.90 | Normal use |
| `setStrictMode(true)` | 0.80 | 0.95 | Noisy environment |

Real "Zero Two" voice = **~0.99** — massive gap above both thresholds.

---

## 🧪 Tests

- **14 unit tests passing** (dart test, no device needed)
- **4 integration tests** for the 3-stage ONNX pipeline (on-device)
- **Zero analyzer errors** in wake word files

---

## 📦 Files Changed

- `pubspec.yaml` — version bumped `17.0.2+3` → `17.0.2+5`
- `assets/wakeword/` — 2 new ONNX files added, `zerotwo.onnx` replaced
- `lib/utils/load_wakeword_code.dart` — **fully rewritten** (3-stage pipeline)
- `lib/services/wake/wake_confirmation_engine.dart` — comment updated
- `integration_test/wakeword_onnx_test.dart` — **fully rewritten**
- `test/utils/wake_feature_test.dart` — **fully rewritten**
- `test/utils/_tmp_mel_dump_test.dart` — cleared (no-op)
