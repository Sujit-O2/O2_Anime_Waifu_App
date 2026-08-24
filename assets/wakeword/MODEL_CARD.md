# Model Card — "Zero Two" Wake Word

**Model name:** `zerotwo`
**Artifact:** `output/zerotwo/zerotwo.onnx` (~4 MB)
**Trained:** 2026-08-24 · livekit-wakeword pipeline · CPU
**Training config:** `configs/zerotwo.yaml`

---

## 1. What it does

Detects the spoken phrase **"zero two"** (and 13 variations) in streaming audio.
It is the **classifier head only**: raw audio is first converted to speech
embeddings by two frozen ONNX models bundled with the `livekit-wakeword`
package (`melspectrogram.onnx`, `embedding_model.onnx`). This classifier maps
each embedding window to a single wake probability.

```
Raw audio 16 kHz mono ──► MelSpectrogramFrontend ──► SpeechEmbedding ──► zerotwo.onnx ──► score ∈ [0,1]
                        (frozen, bundled)           (frozen, bundled)     (trained)
```

## 2. Interface

| | Name | Shape | Notes |
|---|---|---|---|
| **Input** | `embeddings` | `(batch, 16, 96)` | 16 timesteps × 96-dim speech embeddings |
| **Output** | `score` | `(batch, 1)` | wake probability; fire when ≥ threshold |

- ONNX opset 18 · CPU ExecutionProvider
- Architecture: `conv_attention`, size `large`

## 3. Performance (held-out test set)

Test data: 6,000 positive clips + 37,584 negative clips ≈ 20.9 h of audio,
never seen during training (synthesized independently).

| Metric | @ threshold 0.50 | @ optimal 0.47 |
|---|---|---|
| **Recall** | 76.5 % | **77.1 %** |
| **False positives / hour** | 0.43 | 0.48 |
| Accuracy | 88.2 % | 88.5 % |

- Practical read: detects ~3 of 4 spoken "zero two"s with roughly one false
  wake every 2.3 hours.
- AUT: 0.0059 · DET curve: `output/zerotwo/zerotwo_det.png`
- Full numbers: `output/zerotwo/zerotwo_eval.json`,
  per-checkpoint history: `output/zerotwo/zerotwo_metrics.json`

### Threshold guide (runtime tuning)

| Threshold | Behavior |
|---|---|
| 0.47 | Recommended balance (optimal point) |
| 0.50 | Default, slightly fewer false wakes |
| 0.60–0.70 | Very quiet; misses more activations |

## 4. Training data

- **Positives (6,000 train + 2,000 test):** Piper VITS TTS across 904 speakers
  with SLERP voice blending (weights 0.1–0.9) and speed variation 0.75–1.25×.
  Phrases:
  - "zero two", "zerotwo", "zero two darling", "zero two baby",
    "zero two my love", "zero two onee san", "hey zero two", "oh zero two",
    "zero two come here", "my zero two", "darling zero two", "zero two bae",
    "zero two chan", "onee chan"
- **Adversarial negatives (22 phrases):** near-miss confusables such as
  "hero two", "zero too", "two zero", "say zero", "oh two" …
- **Generic negatives:** ACAV100M real-speech feature samples +
  MUSAN noise backgrounds (3,000 train / 500 test).
- **Augmentation:** 3 rounds of EQ, distortion, room impulse responses (RIR),
  and background mixing; positives aligned to end of 2 s window.

## 5. Training procedure

- **Schedule:** 3-phase adaptive training, 36,000 steps total (~9.1 h on CPU):
  | Phase | Steps | LR | Purpose |
  |---|---|---|---|
  | 1 Full | 30,000 | 1e-4 | warmup + cosine decay |
  | 2 Refinement | 3,000 | 1e-5 | adaptive negative weighting |
  | 3 Fine-tune | 3,000 | 1e-6 | final polish |
- **Loss:** BCE with hard-example mining and linearly increasing negative
  class weight (up to 5000×).
- **Batch mix per step:** 64 positive / 64 adversarial negative /
  1024 ACAV100M sample / 50 background noise.
- **Final model:** checkpoint-averaged over top checkpoints selected by
  high-recall / low-FPPH percentiles.
- Validation recall progressed 59 % → 76 % across training while keeping
  FPPH below the 0.5/hr target throughout refinement.

## 6. Runtime requirements (deployment)

The training YAML is **not needed** at inference time.

| Setting | Value |
|---|---|
| Sample rate | 16 kHz, mono (int16 or float32) |
| Chunk length | ~2 s (32,000 samples); listener slides every 80 ms |
| Threshold | 0.47 recommended |
| Debounce | ≥ 2 s to avoid duplicate triggers |
| Extra files | none — mel/embedding ONNX ship inside the package |

### Python — mic listener
```python
import asyncio
from livekit.wakeword.inference import WakeWordModel, WakeWordListener

model = WakeWordModel(models=["output/zerotwo/zerotwo.onnx"])

async def main():
    async with WakeWordListener(model, threshold=0.47, debounce=2.0) as listener:
        async for event in listener:
            print("ZERO TWO detected!", event)

asyncio.run(main())
```

### Python — stateless prediction
```python
scores = model.predict(audio_chunk_2s_16khz)   # {"zerotwo": 0.83}
if scores["zerotwo"] >= 0.47:
    ...  # wake!
```

### iOS / macOS (Swift package `swift/`)
Bundle/copy `zerotwo.onnx`, load it in `WakeWordModel`, set threshold 0.47 —
see `examples/ios_wakeword` demo app (threshold picker in UI).
CoreML execution provider is used automatically.

## 7. Limitations & notes

- Trained purely on synthetic TTS speech; recall on very accented or noisy
  real speech may differ from test numbers — re-evaluate in your environment.
- Optimized for far-field-ish conditions present in augmentation (RIR + noise);
  extreme distance (>3–4 m) may reduce recall.
- The phrase "onee chan" is included as an activation variant — expect it to
  also trigger the detector.
- If you need higher recall: more steps, more positive phrase/speaker variety,
  or re-run training (`livekit-wakeword train configs/zerotwo.yaml`) — all
  data/features are cached, generation is resume-safe.

## 8. Reproducibility

```bash
uv run livekit-wakeword generate configs/zerotwo.yaml   # TTS synthesis (resume-safe)
uv run livekit-wakeword augment  configs/zerotwo.yaml   # augment + extract features
uv run livekit-wakeword train    configs/zerotwo.yaml   # 3-phase training
uv run livekit-wakeword export   configs/zerotwo.yaml   # → zerotwo.onnx
uv run livekit-wakeword eval     configs/zerotwo.yaml   # DET curve + metrics
```
