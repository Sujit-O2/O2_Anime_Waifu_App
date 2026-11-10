/// SmolLM-specific tokenizer implementation.
///
/// SmolLM models use a byte-level BPE tokenizer similar to GPT-2.
/// This is a simplified implementation that can handle basic tokenization.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:anime_waifu/core/ai/tokenizer/tokenizer.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// SmolLM Tokenizer - simplified BPE tokenizer for SmolLM models.
///
/// This implementation uses a pre-loaded vocabulary and merges file.
/// For production use, consider using the official SentencePiece implementation
/// via FFI or a dedicated tokenizer package.
class SmolLmTokenizer implements Tokenizer {
  static const String _tag = 'SmolLmTokenizer';
  static const String _defaultVocabAsset = 'assets/models/offline_slm/vocab.json';
  static const String _defaultMergesAsset = 'assets/models/offline_slm/merges.txt';

  // Special tokens
  int _unkTokenId = 50256;  // Standard for many models
  int _padTokenId = 50257;
  int? _bosTokenId = 50258;
  int? _eosTokenId = 50259;

  // Vocabulary: token -> id
  final Map<String, int> _vocab = {};
  
  // Reverse vocabulary: id -> token
  final Map<int, String> _idToToken = {};
  
  // BPE merges
  List<String> _merges = [];

  // Loaded state
  bool _loaded = false;

  @override
  int get vocabSize => _vocab.length;

  @override
  int get unkTokenId => _unkTokenId;

  @override
  int get padTokenId => _padTokenId;

  @override
  int? get bosTokenId => _bosTokenId;

  @override
  int? get eosTokenId => _eosTokenId;

  /// Load tokenizer from default assets.
  Future<void> load() async {
    await loadFromAssets(_defaultVocabAsset, _defaultMergesAsset);
  }

  /// Load tokenizer directly from JSON and merges strings (useful for unit tests & custom models).
  void loadFromString(String vocabJson, String mergesText) {
    try {
      final vocabData = jsonDecode(vocabJson) as Map<String, dynamic>;
      _vocab.clear();
      _idToToken.clear();

      vocabData.forEach((token, id) {
        final intId = id as int;
        _vocab[token] = intId;
        _idToToken[intId] = token;
      });

      _merges = mergesText
          .trim()
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && !line.startsWith('#'))
          .toList();

      _ensureSpecialTokens();
      _loaded = true;
      AppLogger.info(_tag, 'Loaded SmolLM tokenizer with ${_vocab.length} tokens and ${_merges.length} merges');
    } catch (e) {
      AppLogger.error(_tag, 'Failed to load SmolLM tokenizer from string: $e');
      throw TokenizerLoadException('Failed to load SmolLM tokenizer: $e');
    }
  }

  /// Load tokenizer directly from HuggingFace-style tokenizer.json.
  void loadFromJsonString(String tokenizerJson) {
    try {
      final config = jsonDecode(tokenizerJson) as Map<String, dynamic>;
      _vocab.clear();
      _idToToken.clear();

      final vocabData = config['vocab'] as Map<String, dynamic>?;
      if (vocabData != null) {
        vocabData.forEach((token, id) {
          final intId = id as int;
          _vocab[token] = intId;
          _idToToken[intId] = token;
        });
      }

      final mergesList = config['merges'] as List<dynamic>?;
      if (mergesList != null) {
        _merges = mergesList
            .map((m) => m.toString().trim())
            .where((m) => m.isNotEmpty && !m.startsWith('#'))
            .toList();
      } else {
        _merges = [];
      }

      final specialTokens = config['special_tokens'] as Map<String, dynamic>?;
      if (specialTokens != null) {
        final unk = specialTokens['unk_token'] as String?;
        if (unk != null && _vocab.containsKey(unk)) _unkTokenId = _vocab[unk]!;
        final pad = specialTokens['pad_token'] as String?;
        if (pad != null && _vocab.containsKey(pad)) _padTokenId = _vocab[pad]!;
        final bos = specialTokens['bos_token'] as String?;
        if (bos != null && _vocab.containsKey(bos)) _bosTokenId = _vocab[bos]!;
        final eos = specialTokens['eos_token'] as String?;
        if (eos != null && _vocab.containsKey(eos)) _eosTokenId = _vocab[eos]!;
      }

      _ensureSpecialTokens();
      _loaded = true;
      AppLogger.info(_tag, 'Loaded SmolLM tokenizer from tokenizer.json with ${_vocab.length} tokens and ${_merges.length} merges');
    } catch (e) {
      AppLogger.error(_tag, 'Failed to load SmolLM tokenizer from JSON: $e');
      throw TokenizerLoadException('Failed to load SmolLM tokenizer from JSON: $e');
    }
  }

  /// Load tokenizer from specified asset paths.
  Future<void> loadFromAssets(String vocabAsset, String mergesAsset) async {
    try {
      final vocabJson = await rootBundle.loadString(vocabAsset);
      final mergesText = await rootBundle.loadString(mergesAsset);
      loadFromString(vocabJson, mergesText);
    } catch (e) {
      AppLogger.error(_tag, 'Failed to load SmolLM tokenizer: $e');
      throw TokenizerLoadException('Failed to load SmolLM tokenizer: $e');
    }
  }

  /// Ensure special tokens exist and match vocabulary indices.
  void _ensureSpecialTokens() {
    if (_vocab.containsKey('<unk>')) {
      _unkTokenId = _vocab['<unk>']!;
    } else {
      _vocab['<unk>'] = _unkTokenId;
      _idToToken[_unkTokenId] = '<unk>';
    }

    if (_vocab.containsKey('<pad>')) {
      _padTokenId = _vocab['<pad>']!;
    } else {
      _vocab['<pad>'] = _padTokenId;
      _idToToken[_padTokenId] = '<pad>';
    }

    if (_vocab.containsKey('<bos>')) {
      _bosTokenId = _vocab['<bos>']!;
    } else if (_bosTokenId != null) {
      _vocab['<bos>'] = _bosTokenId!;
      _idToToken[_bosTokenId!] = '<bos>';
    }

    if (_vocab.containsKey('<eos>')) {
      _eosTokenId = _vocab['<eos>']!;
    } else if (_eosTokenId != null) {
      _vocab['<eos>'] = _eosTokenId!;
      _idToToken[_eosTokenId!] = '<eos>';
    }
  }

  @override
  List<int> encode(String text) {
    if (!_loaded) {
      throw const TokenizerLoadException('SmolLM tokenizer not loaded. Call load() first.');
    }
    
    final tokenIds = <int>[];
    if (_bosTokenId != null) {
      tokenIds.add(_bosTokenId!);
    }
    
    final segments = _preTokenize(text);
    for (final seg in segments) {
      if (seg.isEmpty) continue;
      if (_vocab.containsKey(seg)) {
        tokenIds.add(_vocab[seg]!);
        continue;
      }
      
      var segTokens = <int>[];
      for (final rune in seg.runes) {
        final char = String.fromCharCode(rune);
        if (_vocab.containsKey(char)) {
          segTokens.add(_vocab[char]!);
        } else {
          final bytes = utf8.encode(char);
          for (final b in bytes) {
            final byteChar = String.fromCharCode(b);
            segTokens.add(_vocab[byteChar] ?? _unkTokenId);
          }
        }
      }
      
      segTokens = _applyBPE(segTokens);
      tokenIds.addAll(segTokens);
    }
    
    if (_eosTokenId != null) {
      tokenIds.add(_eosTokenId!);
    }
    
    return tokenIds;
  }

  List<String> _preTokenize(String text) {
    final tokens = <String>[];
    final regex = RegExp(r'\w+|[^\w\s]');
    for (final match in regex.allMatches(text)) {
      final m = match.group(0);
      if (m != null && m.trim().isNotEmpty) {
        tokens.add(m.trim());
      }
    }
    return tokens.isNotEmpty ? tokens : (text.isNotEmpty ? [text] : []);
  }

  @override
  String decode(List<int> tokenIds) {
    if (!_loaded) {
      throw const TokenizerLoadException('SmolLM tokenizer not loaded. Call load() first.');
    }
    
    final buffer = StringBuffer();
    for (final id in tokenIds) {
      if (id == _padTokenId || id == _bosTokenId || id == _eosTokenId) continue;
      if (id == _unkTokenId) {
        if (buffer.isNotEmpty && !buffer.toString().endsWith(' ')) buffer.write(' ');
        buffer.write('<unk>');
        continue;
      }
      
      final token = _idToToken[id];
      if (token != null) {
        if (buffer.isNotEmpty && 
            !buffer.toString().endsWith(' ') && 
            RegExp(r'^\w').hasMatch(token) && 
            RegExp(r'\w$').hasMatch(buffer.toString())) {
          buffer.write(' ');
        }
        buffer.write(token);
      } else if (id >= 0 && id < 256) {
        buffer.writeCharCode(id);
      } else {
        buffer.write('<unk>');
      }
    }
    
    return buffer.toString();
  }

  /// Apply BPE merges to token IDs.
  List<int> _applyBPE(List<int> tokenIds) {
    if (_merges.isEmpty || tokenIds.length < 2) {
      return tokenIds;
    }
    
    // Build a set of merge pairs for quick lookup
    final mergePairs = <String, String>{};
    for (final merge in _merges) {
      final parts = merge.trim().split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        final pair = '${parts[0]} ${parts[1]}';
        final merged = parts.length > 2 && parts[1] == '->'
            ? parts[2]
            : parts.sublist(0, 2).join('');
        mergePairs[pair] = merged;
      }
    }
    
    // Iteratively apply merges
    List<int> currentTokens = List.from(tokenIds);
    bool changed;
    
    do {
      changed = false;
      final newTokens = <int>[];
      int i = 0;
      
      while (i < currentTokens.length) {
        if (i + 1 < currentTokens.length) {
          final token1 = _idToToken[currentTokens[i]];
          final token2 = _idToToken[currentTokens[i + 1]];
          
          if (token1 != null && token2 != null) {
            final pair = '$token1 $token2';
            if (mergePairs.containsKey(pair)) {
              final mergedToken = mergePairs[pair]!;
              final mergedId = _vocab[mergedToken];
              
              if (mergedId != null) {
                newTokens.add(mergedId);
                i += 2;
                changed = true;
                continue;
              }
            }
          }
        }
        
        newTokens.add(currentTokens[i]);
        i++;
      }
      
      currentTokens = newTokens;
    } while (changed);
    
    return currentTokens;
  }
}
