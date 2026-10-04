// Re-exports the canonical ONNX-based WakeWordService.
//
// The real implementation lives in utils/load_wakeword_code.dart.
// This file exists only to satisfy legacy imports from services that
// previously referenced the stub version here.
export 'package:anime_waifu/utils/load_wakeword_code.dart'
    show WakeWordService, WakeWordCallback;
