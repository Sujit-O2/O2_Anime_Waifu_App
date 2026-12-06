# Asset Attribution & Usage Terms

Machine-checkable source of truth: [`ATTRIBUTION.json`](ATTRIBUTION.json).
The asset audit (`dart run tool/asset_manifest.dart audit`) fails when an
asset has no entry and warns when a license is unverified.

| Asset | Source | License | Status |
| --- | --- | --- | --- |
| `assets/img/*` (Zero Two, Mikasa, Rem, Celty) | Third-party | Unknown | Fan art of copyrighted characters — verify usage rights before commercial distribution |
| `assets/sounds/*` | In-house | Unknown | UI SFX + BGM (OGG Vorbis 44.1 kHz mono) — confirm generation/licensing provenance |
| `assets/wakeword/all_companions.onnx` | In-house | Proprietary | Multi-companion classifier trained via livekit-wakeword pipeline — see [MODEL_CARD.md](wakeword/MODEL_CARD.md) |
| `assets/wakeword/melspectrogram.onnx` | Third-party | Unknown | Frozen frontend bundled with livekit-wakeword — confirm package license |
| `assets/wakeword/embedding_model.onnx` | Third-party | Unknown | Frozen frontend bundled with livekit-wakeword — confirm package license |
| `assets/template/*.html` | In-house | Proprietary | Email templates |
| `assets/data/*.json` | In-house | Proprietary | Offline AI response catalog |

## Release checklist

1. Run `dart run tool/asset_manifest.dart audit` — every `attribution-unverified`
   warning must be resolved or explicitly accepted by the release owner.
2. For third-party art and the livekit-wakeword frontend models, record the
   confirmed license in `ATTRIBUTION.json` and set `verified: true`.
3. Keep this file and `ATTRIBUTION.json` in sync; the audit treats the JSON as
   canonical.
