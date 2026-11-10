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
  static const int _unkTokenId = 50256;  // Standard for many models
  static const int _padTokenId = 50257;
  static const int _bosTokenId = 50258;
  static const int _eosTokenId = 50259;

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

  /// Load tokenizer from specified asset paths.
  Future<void> loadFromAssets(String vocabAsset, String mergesAsset) async {
    try {
      // Load vocabulary
      final vocabJson = await rootBundle.loadString(vocabAsset);
      final vocabData = jsonDecode(vocabJson) as Map<String, dynamic>;
      
      vocabData.forEach((token, id) {
        final intId = id as int;
        _vocab[token] = intId;
        _idToToken[intId] = token;
      });
      
      // Load merges
      final mergesText = await rootBundle.loadString(mergesAsset);
      _merges = mergesText
          .trim()
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList();
      
      // Ensure special tokens exist
      _ensureSpecialTokens();
      
      _loaded = true;
      AppLogger.info(_tag, 'Loaded SmolLM tokenizer with ${_vocab.length} tokens and ${_merges.length} merges');
    } catch (e) {
      AppLogger.error(_tag, 'Failed to load SmolLM tokenizer: $e');
      throw TokenizerLoadException('Failed to load SmolLM tokenizer: $e');
    }
  }

  /// Ensure special tokens are in the vocabulary.
  void _ensureSpecialTokens() {
    void ensureToken(String token, int id) {
      if (!_vocab.containsKey(token)) {
        _vocab[token] = id;
        _idToToken[id] = token;
      }
    }
    
    ensureToken('<unk>', _unkTokenId);
    ensureToken('<pad>', _padTokenId);
    ensureToken('<bos>', _bosTokenId);
    ensureToken('<eos>', _eosTokenId);
  }

  @override
  List<int> encode(String text) {
    if (!_loaded) {
      throw const TokenizerLoadException('SmolLM tokenizer not loaded. Call load() first.');
    }
    
    // Convert text to bytes (UTF-8)
    final bytes = utf8.encode(text);
    
    // Convert bytes to initial token IDs
    var tokenIds = bytes.map((byte) => _vocab.containsKey(String.fromCharCode(byte)) 
        ? _vocab[String.fromCharCode(byte)]!
        : _unkTokenId).toList();
    
    // Apply BPE merges
    tokenIds = _applyBPE(tokenIds);
    
    // Add special tokens
    tokenIds.insert(0, _bosTokenId);
    tokenIds.add(_eosTokenId);
    
    return tokenIds;
  }

  @override
  String decode(List<int> tokenIds) {
    if (!_loaded) {
      throw const TokenizerLoadException('SmolLM tokenizer not loaded. Call load() first.');
    }
    
    final buffer = StringBuffer();
    
    for (final id in tokenIds) {
      if (id == _padTokenId) continue;
      if (id == _unkTokenId) {
        buffer.write('<unk>');
        continue;
      }
      if (id == _bosTokenId || id == _eosTokenId) continue;
      
      final token = _idToToken[id];
      if (token != null) {
        buffer.write(token);
      } else {
        // Try to decode as byte
        if (id >= 0 && id < 256) {
          buffer.writeCharCode(id);
        } else {
          buffer.write('<unk>');
        }
      }
    }
    
    return buffer.toString();
  }

  /// Apply BPE merges to token IDs.
  List<int> _applyBPE(List<int> tokenIds) {
    if (_merges.isEmpty) {
      return tokenIds;
    }
    
    // Build a set of merge pairs for quick lookup
    final mergePairs = <String, String>{};
    for (final merge in _merges) {
      final parts = merge.trim().split(' ');
      if (parts.length == 2) {
        mergePairs['${parts[0]} ${parts[1]}'] = merge;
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
        // Check if current token and next token form a merge pair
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
