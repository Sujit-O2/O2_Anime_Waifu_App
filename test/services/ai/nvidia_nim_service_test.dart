import 'package:anime_waifu/services/ai/nvidia_nim_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NvidiaNimService', () {
    test('recognizes the NIM chat models only', () {
      expect(NvidiaNimService.isNimModel('z-ai/glm-5.3-flash'), isTrue);
      expect(NvidiaNimService.isNimModel('stepfun-ai/step-5-preview'), isTrue);
      expect(
        NvidiaNimService.isNimModel('thinkingmachines/inkling-2-small'),
        isTrue,
      );
      expect(
        NvidiaNimService.isNimModel('nvidia/nemotron-3.5-super-vl:free'),
        isFalse,
      );
      expect(NvidiaNimService.isNimModel(''), isFalse);
    });

    test('candidates put the requested model first and dedupe', () {
      final candidates = nimCandidates('thinkingmachines/inkling-2-small');
      expect(candidates.first, 'thinkingmachines/inkling-2-small');
      expect(candidates.toSet().length, NvidiaNimService.pickerModels.length);
    });

    test('unrequested or unknown models fall back to the picker order', () {
      expect(nimCandidates(null), NvidiaNimService.pickerModels);
      expect(nimCandidates('unknown/model'), NvidiaNimService.pickerModels);
    });

    test('default endpoint is the hosted NIM OpenAI-compatible API', () {
      expect(
        NvidiaNimService.defaultBaseUrl,
        'https://integrate.api.nvidia.com/v1/chat/completions',
      );
    });
  });
}
