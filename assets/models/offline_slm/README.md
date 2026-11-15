# Offline SLM Models

This directory contains tokenizer files for the offline Small Language Model (SLM) feature (FEAT-AI-005).

## Current Contents

### Tokenizer Files
- `tokenizer.json` - Combined vocabulary and merges for the BPE tokenizer
- `vocab.json` - Standalone vocabulary file (token -> ID mapping)
- `merges.txt` - BPE merge rules

### Model Files (To Be Added)
- `model.onnx` - Quantized ONNX model file (~135MB for SmolLM-135M)

## Supported Models

### SmolLM-135M-Instruct
- **Default URL**: https://huggingface.co/SmolLM/SmolLM-135M-Instruct/resolve/main/onnx/model_quantized.onnx
- **Tokenizer**: BPE-based, compatible with the provided tokenizer files
- **Size**: ~135M parameters, ~135MB quantized ONNX
- **Features**: Instruction-tuned, good for chat applications

## Usage

The tokenizer files are loaded automatically by `SmolLmTokenizer` in:
```dart
lib/core/ai/tokenizer/smollm_tokenizer.dart
```

The model can be:
1. **Bundled**: Place `model.onnx` in this directory
2. **Downloaded**: The app will download from the default URL on first use

## Model Download

To download the model manually:

```bash
# Create the directory
mkdir -p assets/models/offline_slm

# Download the quantized ONNX model
wget https://huggingface.co/SmolLM/SmolLM-135M-Instruct/resolve/main/onnx/model_quantized.onnx \
  -O assets/models/offline_slm/model.onnx
```

## Adding New Models

To add a new model:

1. Create a new tokenizer implementation in `lib/core/ai/tokenizer/`
2. Add model and tokenizer files to this directory
3. Update `offline_slm_service.dart` to support the new model
4. Add the model to the pubspec.yaml assets

## Performance Notes

- The current tokenizer is a simplified Dart implementation
- For production, consider using:
  - SentencePiece via FFI for better performance
  - Pre-built vocab with more tokens for better quality
  - Custom tokenizer for your specific model

## Licensing

Model files are subject to their respective licenses:
- SmolLM: Apache 2.0 (check HuggingFace for details)
- Tokenizer files: MIT or as specified by model authors

Always verify licensing before bundling models with your app.
