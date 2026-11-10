/// Tokenizer interface and implementations for offline SLM.
///
/// Provides a unified interface for tokenizing text for different model types.
/// The default implementation uses a simple regex-based tokenizer as fallback.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:anime_waifu/utils/app_logger.dart';

/// Abstract base class for all tokenizers.
abstract class Tokenizer {
  /// Tokenize text into token IDs.
  List<int> encode(String text);

  /// Convert token IDs back to text.
  String decode(List<int> tokenIds);

  /// Get the vocabulary size.
  int get vocabSize;

  /// Get the unknown token ID.
  int get unkTokenId;

  /// Get the pad token ID.
  int get padTokenId;

  /// Get the beginning of sentence token ID (if applicable).
  int? get bosTokenId;

  /// Get the end of sentence token ID (if applicable).
  int? get eosTokenId;
}

/// Exception thrown when tokenizer fails to load.
class TokenizerLoadException implements Exception {
  final String message;
  const TokenizerLoadException(this.message);
  @override
  String toString() => 'TokenizerLoadException: $message';
}

/// Simple regex-based tokenizer as fallback.
/// Uses word-level tokenization with basic punctuation handling.
class RegexTokenizer implements Tokenizer {
  // Common special tokens
  static const int _unkTokenId = 0;
  static const int _padTokenId = 1;
  static const int _bosTokenId = 2;
  static const int _eosTokenId = 3;

  // Regex pattern to split on whitespace and punctuation
  static final RegExp _pattern = RegExp(
    r'(?<=\s)|(?=\s)|(?<=\p{P})|(?=\p{P})|(?<=\p{S})|(?=\p{S})',
    unicode: true,
  );

  // Vocabulary: built dynamically from encountered tokens
  final Map<String, int> _vocab = {};
  int _nextId = 4; // Start after special tokens

  // Reverse mapping
  final Map<int, String> _idToToken = {
    _unkTokenId: '<unk>',
    _padTokenId: '<pad>',
    _bosTokenId: '<bos>',
    _eosTokenId: '<eos>',
  };

  @override
  int get vocabSize => _nextId;

  @override
  int get unkTokenId => _unkTokenId;

  @override
  int get padTokenId => _padTokenId;

  @override
  int? get bosTokenId => _bosTokenId;

  @override
  int? get eosTokenId => _eosTokenId;

  @override
  List<int> encode(String text) {
    final tokens = <int>[];
    
    // Add BOS token if we have one
    if (bosTokenId != null) {
      tokens.add(bosTokenId!);
    }
    
    // Tokenize using regex
    final splits = text.split(_pattern);
    for (final token in splits) {
      if (token.isEmpty) continue;
      
      // Get or create token ID
      final normalized = token.toLowerCase();
      final tokenId = _vocab.putIfAbsent(
        normalized,
        () {
          final id = _nextId++;
          _idToToken[id] = token;
          return id;
        },
      );
      tokens.add(tokenId);
    }
    
    // Add EOS token if we have one
    if (eosTokenId != null) {
      tokens.add(eosTokenId!);
    }
    
    return tokens;
  }

  @override
  String decode(List<int> tokenIds) {
    final buffer = StringBuffer();
    
    for (final id in tokenIds) {
      if (id == padTokenId) continue; // Skip padding
      if (id == unkTokenId) {
        buffer.write('<unk>');
        continue;
      }
      if (id == bosTokenId || id == eosTokenId) continue; // Skip BOS/EOS
      
      final token = _idToToken[id];
      if (token != null) {
        buffer.write(token);
      } else {
        buffer.write('<unk>');
      }
    }
    
    return buffer.toString();
  }

  /// Pre-populate vocabulary from a list of common tokens.
  void preloadVocab(List<String> tokens) {
    for (final token in tokens) {
      if (!_vocab.containsKey(token)) {
        _vocab[token] = _nextId++;
        _idToToken[_nextId - 1] = token;
      }
    }
  }
}

/// Tokenizer that loads from JSON files (for BPE/WordPiece models).
/// Supports the standard HuggingFace tokenizer.json format.
class JsonTokenizer implements Tokenizer {
  static const String _tag = 'JsonTokenizer';

  // Special tokens
  late final int _unkTokenId;
  late final int _padTokenId;
  late final int? _bosTokenId;
  late final int? _eosTokenId;

  // Vocabulary
  late final Map<String, int> _vocab;
  late final Map<int, String> _idToToken;

  // BPE merges (if applicable)
  List<String>? _merges;

  // Tokenizer type
  late final String _tokenizerType;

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

  /// Load tokenizer from asset path.
  Future<void> loadFromAsset(String assetPath) async {
    try {
      final jsonStr = await rootBundle.loadString(assetPath);
      await _loadFromJson(jsonStr, source: 'asset:$assetPath');
    } catch (e) {
      throw TokenizerLoadException('Failed to load tokenizer from asset: $e');
    }
  }

  /// Load tokenizer from file.
  Future<void> loadFromFile(File file) async {
    try {
      final jsonStr = await file.readAsString();
      await _loadFromJson(jsonStr, source: 'file:${file.path}');
    } catch (e) {
      throw TokenizerLoadException('Failed to load tokenizer from file: $e');
    }
  }

  /// Load tokenizer from JSON string.
  Future<void> _loadFromJson(String jsonStr, {required String source}) async {
    try {
      final config = jsonDecode(jsonStr) as Map<String, dynamic>;
      
      // Extract configuration
      _tokenizerType = config['tokenizer_type'] as String? ?? 'bpe';
      
      // Load vocabulary
      final vocabData = config['vocab'] as Map<String, dynamic>?;
      _vocab = {};
      _idToToken = {};
      
      if (vocabData != null) {
        vocabData.forEach((token, id) {
          final intId = id as int;
          _vocab[token] = intId;
          _idToToken[intId] = token;
        });
      }
      
      // Load special tokens
      final specialTokens = config['special_tokens'] as Map<String, dynamic>?;
      if (specialTokens != null) {
        _unkTokenId = _getTokenId(specialTokens['unk_token'] as String?, defaultId: 0);
        _padTokenId = _getTokenId(specialTokens['pad_token'] as String?, defaultId: 1);
        _bosTokenId = specialTokens['bos_token'] != null 
            ? _vocab[specialTokens['bos_token'] as String]
            : null;
        _eosTokenId = specialTokens['eos_token'] != null
            ? _vocab[specialTokens['eos_token'] as String]
            : null;
      } else {
        // Default special tokens
        _unkTokenId = 0;
        _padTokenId = 1;
        _bosTokenId = _vocab.containsKey('<bos>') ? _vocab['<bos>']! : null;
        _eosTokenId = _vocab.containsKey('<eos>') ? _vocab['<eos>']! : null;
      }
      
      // Load merges for BPE
      _merges = (config['merges'] as List<dynamic>?)
          ?.map((m) => m as String)
          .toList();
      
      _loaded = true;
      AppLogger.info(_tag, 'Loaded $_tokenizerType tokenizer with ${_vocab.length} tokens from $source');
    } catch (e) {
      throw TokenizerLoadException('Failed to parse tokenizer JSON: $e');
    }
  }

  int _getTokenId(String? token, {required int defaultId}) {
    if (token != null && _vocab.containsKey(token)) {
      return _vocab[token]!;
    }
    return defaultId;
  }

  @override
  List<int> encode(String text) {
    if (!_loaded) {
      throw const TokenizerLoadException('Tokenizer not loaded. Call loadFromAsset() or loadFromFile() first.');
    }
    
    switch (_tokenizerType.toLowerCase()) {
      case 'bpe':
        return _encodeBPE(text);
      case 'wordpiece':
      case 'word_piece':
        return _encodeWordPiece(text);
      default:
        // Fallback to simple whitespace tokenization
        return _encodeSimple(text);
    }
  }

  @override
  String decode(List<int> tokenIds) {
    if (!_loaded) {
      throw const TokenizerLoadException('Tokenizer not loaded. Call loadFromAsset() or loadFromFile() first.');
    }
    
    final buffer = StringBuffer();
    for (final id in tokenIds) {
      if (id == padTokenId) continue;
      if (id == unkTokenId) {
        buffer.write('<unk>');
        continue;
      }
      final token = _idToToken[id];
      if (token != null) {
        buffer.write(token);
      } else {
        buffer.write('<unk>');
      }
    }
    return buffer.toString();
  }

  /// Simple whitespace-based encoding.
  List<int> _encodeSimple(String text) {
    final tokens = <int>[];
    
    if (bosTokenId != null) {
      tokens.add(bosTokenId!);
    }
    
    final splits = text.trim().split(RegExp(r'\s+'));
    for (final token in splits) {
      if (token.isEmpty) continue;
      final tokenId = _vocab[token] ?? unkTokenId;
      tokens.add(tokenId);
    }
    
    if (eosTokenId != null) {
      tokens.add(eosTokenId!);
    }
    
    return tokens;
  }

  /// BPE encoding (simplified version).
  List<int> _encodeBPE(String text) {
    final tokens = <int>[];
    
    if (bosTokenId != null) {
      tokens.add(bosTokenId!);
    }
    
    // Pre-tokenize on whitespace and basic punctuation
    final words = _basicTokenize(text);
    
    for (final word in words) {
      // Get initial token IDs for each character
      var wordTokens = word.runes.map((rune) {
        final char = String.fromCharCode(rune);
        return _vocab[char] ?? unkTokenId;
      }).toList();
      
      // Apply BPE merges
      wordTokens = _applyBPEMerges(wordTokens);
      
      tokens.addAll(wordTokens);
    }
    
    if (eosTokenId != null) {
      tokens.add(eosTokenId!);
    }
    
    return tokens;
  }

  /// WordPiece encoding (simplified).
  List<int> _encodeWordPiece(String text) {
    final tokens = <int>[];
    
    if (bosTokenId != null) {
      tokens.add(bosTokenId!);
    }
    
    final words = _basicTokenize(text);
    
    for (final word in words) {
      final wordTokens = _wordPieceTokenize(word);
      tokens.addAll(wordTokens);
    }
    
    if (eosTokenId != null) {
      tokens.add(eosTokenId!);
    }
    
    return tokens;
  }

  /// Basic pre-tokenization on whitespace and punctuation.
  List<String> _basicTokenize(String text) {
    return text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
  }

  /// Apply BPE merges to token IDs.
  List<int> _applyBPEMerges(List<int> tokens) {
    if (_merges == null || _merges!.isEmpty) {
      return tokens;
    }
    
    // Simplified BPE: just return the tokens as-is for now
    // A full BPE implementation would merge pairs iteratively
    return tokens;
  }

  /// WordPiece tokenization using greedy longest-match-first.
  List<int> _wordPieceTokenize(String word) {
    final tokens = <int>[];
    var remaining = word;
    
    while (remaining.isNotEmpty) {
      var matched = false;
      
      // Try to find the longest matching subword starting at position 0
      var maxLen = 0;
      String? bestToken;
      
      for (var len = min(remaining.length, 100); len >= 1; len--) {
        final subword = remaining.substring(0, len);
        if (_vocab.containsKey(subword)) {
          if (len > maxLen) {
            maxLen = len;
            bestToken = subword;
          }
        }
      }
      
      if (bestToken != null) {
        tokens.add(_vocab[bestToken]!);
        remaining = remaining.substring(maxLen);
        matched = true;
      }
      
      // If no match found, use unknown token for first character
      if (!matched && remaining.isNotEmpty) {
        final firstChar = remaining.substring(0, 1);
        tokens.add(_vocab[firstChar] ?? unkTokenId);
        remaining = remaining.substring(1);
      }
    }
    
    return tokens;
  }
}

/// Factory for creating tokenizers based on model type.
class TokenizerFactory {
  static const String _tag = 'TokenizerFactory';

  /// Create a tokenizer for the given model.
  static Future<Tokenizer> createForModel(String modelName, {String? assetPath}) async {
    // If asset path is provided, try to load JSON tokenizer
    if (assetPath != null) {
      try {
        final tokenizer = JsonTokenizer();
        await tokenizer.loadFromAsset(assetPath);
        AppLogger.info(_tag, 'Loaded tokenizer from asset: $assetPath');
        return tokenizer;
      } catch (e) {
        AppLogger.warn(_tag, 'Failed to load tokenizer from $assetPath: $e');
      }
    }

    // Fallback to regex tokenizer
    AppLogger.warn(_tag, 'Using fallback RegexTokenizer for model: $modelName');
    return RegexTokenizer();
  }

  /// Create a simple regex tokenizer (always works, lower quality).
  static Tokenizer createRegexTokenizer() {
    return RegexTokenizer();
  }
}
