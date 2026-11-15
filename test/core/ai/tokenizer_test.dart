import 'dart:convert';
import 'package:anime_waifu/core/ai/tokenizer/smollm_tokenizer.dart';
import 'package:anime_waifu/core/ai/tokenizer/tokenizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SmolLmTokenizer', () {
    late SmolLmTokenizer tokenizer;

    const sampleVocab = {
      '<unk>': 0,
      '<pad>': 1,
      '<bos>': 2,
      '<eos>': 3,
      '!': 4,
      'the': 5,
      'cat': 6,
      'in': 7,
      'hat': 8,
      't': 9,
      'h': 10,
      'e': 11,
      'th': 12,
    };

    const sampleMerges = '''
# Comments should be ignored
t h
th e
''';

    setUp(() {
      tokenizer = SmolLmTokenizer();
    });

    test('throws TokenizerLoadException before loading', () {
      expect(() => tokenizer.encode('hello'), throwsA(isA<TokenizerLoadException>()));
      expect(() => tokenizer.decode([1, 2, 3]), throwsA(isA<TokenizerLoadException>()));
    });

    test('loads successfully from string definitions', () {
      tokenizer.loadFromString(jsonEncode(sampleVocab), sampleMerges);
      expect(tokenizer.vocabSize, greaterThanOrEqualTo(sampleVocab.length));
      expect(tokenizer.unkTokenId, 0);
      expect(tokenizer.padTokenId, 1);
      expect(tokenizer.bosTokenId, 2);
      expect(tokenizer.eosTokenId, 3);
    });

    test('encodes known vocabulary tokens with BOS and EOS', () {
      tokenizer.loadFromString(jsonEncode(sampleVocab), sampleMerges);
      final tokens = tokenizer.encode('the cat');

      expect(tokens.first, tokenizer.bosTokenId);
      expect(tokens.last, tokenizer.eosTokenId);
      expect(tokens, contains(5)); // 'the'
      expect(tokens, contains(6)); // 'cat'
    });

    test('encodes unknown words using unkTokenId', () {
      tokenizer.loadFromString(jsonEncode(sampleVocab), sampleMerges);
      final tokens = tokenizer.encode('unknown');
      expect(tokens, contains(tokenizer.unkTokenId));
    });

    test('decodes token list back to text', () {
      tokenizer.loadFromString(jsonEncode(sampleVocab), sampleMerges);
      final text = tokenizer.decode([5, 6]); // the, cat
      expect(text, 'the cat');
    });

    test('loads from HuggingFace-style tokenizer.json string', () {
      final jsonConfig = jsonEncode({
        'tokenizer_type': 'bpe',
        'special_tokens': {
          'unk_token': '<unk>',
          'pad_token': '<pad>',
          'bos_token': '<bos>',
          'eos_token': '<eos>',
        },
        'vocab': sampleVocab,
        'merges': ['t h', 'th e'],
      });

      tokenizer.loadFromJsonString(jsonConfig);
      expect(tokenizer.vocabSize, greaterThanOrEqualTo(sampleVocab.length));
      expect(tokenizer.bosTokenId, 2);
      expect(tokenizer.eosTokenId, 3);
    });
  });

  group('RegexTokenizer', () {
    test('dynamically populates vocabulary and encodes text', () {
      final tokenizer = RegexTokenizer();
      final tokens1 = tokenizer.encode('hello world');
      expect(tokens1, isNotEmpty);
      expect(tokens1.first, tokenizer.bosTokenId);
      expect(tokens1.last, tokenizer.eosTokenId);

      final decoded = tokenizer.decode(tokens1);
      expect(decoded.toLowerCase(), contains('hello'));
      expect(decoded.toLowerCase(), contains('world'));
    });
  });
}
