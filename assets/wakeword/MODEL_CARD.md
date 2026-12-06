# Model Card — All Companions Wake Word

**Model name:** `all_companions`
**Artifact:** `assets/wakeword/all_companions.onnx` (~937 KB)
**Replaces:** `zerotwo.onnx` (single-class "Zero Two" head, removed)

## What it does

Detects each companion's wake word with one multi-class classifier head.
It is the **classifier head only**: raw audio is first converted to speech
embeddings by two frozen ONNX models bundled with the `livekit-wakeword`
package (`melspectrogram.onnx`, `embedding_model.onnx`, unchanged — the new
head consumes the same 16×96 embedding window).

```
Raw audio 16 kHz mono ──► MelSpectrogramFrontend ──► SpeechEmbedding ──► all_companions.onnx ──► score ∈ [0,1]^4
                        (frozen, bundled)           (frozen, bundled)     (trained)
```

## Interface

| | Name | Shape | Notes |
|---|---|---|---|
| **Input** | `embeddings` | `(batch, 16, 96)` | 16 timesteps × 96-dim speech embeddings |
| **Output** | `score` | `(batch, 4)` | per-class wake probability, each in [0,1] |

- ONNX metadata: `model_name=all_companions`,
  `class_names=["zero_two", "rem", "celty", "mikasa"]` (output index order).

## Runtime behaviour (this app)

- `WakeWordService` feeds the engine only the **active profile's** class
  score (`WaifuProfiles.currentId()` → class index), so "Hey Rem" wakes Rem
  only when Rem is the selected companion, and likewise for every profile.
- Saying a non-active companion's name never wakes the selected one.
- Thresholds/confirmation are unchanged from the previous head
  (default 0.86, 3 consecutive frames; fast-pass 0.96; strict 0.90/0.98).
- Verified with onnxruntime (CPU): silence embeddings score ≤ ~0.44 on every
  class, zero embeddings ≤ ~0.01 — see `integration_test/wakeword_onnx_test.dart`.

## Notes

- Training data / procedure for this head are not recorded in-repo; only the
  exported artifact and its ONNX `class_names` metadata above are the source
  of truth for the class order. Do not reorder classes without retraining.
