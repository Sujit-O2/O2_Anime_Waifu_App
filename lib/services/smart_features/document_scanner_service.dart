import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/utils/api_call.dart';

class ScannedDocument {
  final String id;
  final String title;
  final String text;
  final String docType;
  final String summary;
  final String keyInfo;
  final DateTime createdAt;

  ScannedDocument({
    required this.id,
    required this.title,
    required this.text,
    required this.docType,
    this.summary = '',
    this.keyInfo = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'docType': docType,
    'summary': summary,
    'keyInfo': keyInfo,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ScannedDocument.fromJson(Map<String, dynamic> json) =>
      ScannedDocument(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
        docType: json['docType']?.toString() ?? 'other',
        summary: json['summary']?.toString() ?? '',
        keyInfo: json['keyInfo']?.toString() ?? '',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class DocumentScannerService {
  DocumentScannerService._internal();
  static final DocumentScannerService instance =
      DocumentScannerService._internal();

  static const String _storageKey = 'scanned_documents_v1';
  static const List<String> validDocTypes = [
    'note',
    'bill',
    'id',
    'form',
    'receipt',
    'screenshot',
    'other',
  ];

  Future<List<ScannedDocument>> _loadDocuments() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => ScannedDocument.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DocScanner] _loadDocuments failed: $e');
      return [];
    }
  }

  Future<void> _saveDocuments(List<ScannedDocument> documents) async {
    final prefs = PrefsCache.instance;
    final encoded = jsonEncode(documents.map((d) => d.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<ScannedDocument> addDocument({
    required String text,
    required String title,
    required String docType,
  }) async {
    final documents = await _loadDocuments();
    final doc = ScannedDocument(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      text: text,
      docType: validDocTypes.contains(docType) ? docType : 'other',
      createdAt: DateTime.now(),
    );
    documents.insert(0, doc);
    await _saveDocuments(documents);
    return doc;
  }

  Future<String> summarizeDocument(String documentText) async {
    try {
      final prompt =
          'Provide a concise summary of the following document text in 2-3 sentences. Focus on the main purpose and key points:\n\n$documentText';
      String summary = '';
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          summary = await ApiService().sendConversation([
            {'role': 'user', 'content': prompt},
          ]);
          break;
        } catch (e) {
          final errStr = e.toString();
          if (errStr.contains('SocketException') || errStr.contains('TimeoutException')) {
            if (attempt == 3) rethrow;
            await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
          } else {
            rethrow;
          }
        }
      }
      return summary;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DocScanner] summarizeDocument failed: $e');
      return 'Unable to generate summary. Please try again.';
    }
  }

  Future<String> extractKeyInfo(String documentText) async {
    try {
      final prompt =
          'Extract key information from the following document. List any dates, amounts, names, addresses, reference numbers, or other important details in a clean bulleted format. If certain types of info are not found, skip them:\n\n$documentText';
      String result = '';
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          result = await ApiService().sendConversation([
            {'role': 'user', 'content': prompt},
          ]);
          break;
        } catch (e) {
          final errStr = e.toString();
          if (errStr.contains('SocketException') || errStr.contains('TimeoutException')) {
            if (attempt == 3) rethrow;
            await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
          } else {
            rethrow;
          }
        }
      }
      return result;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DocScanner] extractKeyInfo failed: $e');
      return 'Unable to extract key information. Please try again.';
    }
  }

  Future<ScannedDocument> analyzeAndSaveDocument({
    required String text,
    required String title,
    required String docType,
  }) async {
    final documents = await _loadDocuments();

    String summary = '';
    String keyInfo = '';

    try {
      final summaryFuture = summarizeDocument(text);
      final keyInfoFuture = extractKeyInfo(text);
      final results = await Future.wait([summaryFuture, keyInfoFuture]);
      summary = results[0];
      keyInfo = results[1];
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[DocScanner] analyzeAndSaveDocument failed: $e',
        );
      summary = 'Summary pending';
      keyInfo = 'Key info pending';
    }

    final doc = ScannedDocument(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      text: text,
      docType: validDocTypes.contains(docType) ? docType : 'other',
      summary: summary,
      keyInfo: keyInfo,
      createdAt: DateTime.now(),
    );
    documents.insert(0, doc);
    await _saveDocuments(documents);
    return doc;
  }

  Future<List<ScannedDocument>> getDocuments() async {
    final documents = await _loadDocuments();
    return documents;
  }

  Future<ScannedDocument?> getDocumentById(String id) async {
    final documents = await _loadDocuments();
    try {
      return documents.firstWhere((d) => d.id == id);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DocScanner] getDocumentById failed: $e');
      return null;
    }
  }

  Future<List<ScannedDocument>> searchDocuments(String query) async {
    if (query.trim().isEmpty) return getDocuments();
    final documents = await _loadDocuments();
    final lowerQuery = query.toLowerCase();
    return documents.where((d) {
      return d.title.toLowerCase().contains(lowerQuery) ||
          d.text.toLowerCase().contains(lowerQuery) ||
          d.docType.toLowerCase().contains(lowerQuery) ||
          d.summary.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  Future<bool> deleteDocument(String id) async {
    final documents = await _loadDocuments();
    final initialLength = documents.length;
    documents.removeWhere((d) => d.id == id);
    if (documents.length < initialLength) {
      await _saveDocuments(documents);
      return true;
    }
    return false;
  }

  Future<int> getDocumentCount() async {
    final documents = await _loadDocuments();
    return documents.length;
  }

  Future<Map<String, int>> getDocTypeBreakdown() async {
    final documents = await _loadDocuments();
    final Map<String, int> breakdown = {};
    for (final doc in documents) {
      breakdown[doc.docType] = (breakdown[doc.docType] ?? 0) + 1;
    }
    return breakdown;
  }

  Future<String> scanImageFromBytes(Uint8List imageBytes) async {
    try {
      final base64Image = base64Encode(imageBytes);
      String result = '';
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          result = await ApiService().sendConversation([
            {
              'role': 'system',
              'content':
                  'You are an OCR text extraction tool. Extract ALL text visible in the image. Return only the extracted text, preserving line breaks and formatting. If no text is found, say "No text detected in this image."',
            },
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': 'Extract all text from this image:'},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
                },
              ],
            },
          ]);
          break;
        } catch (e) {
          final errStr = e.toString();
          if (errStr.contains('SocketException') || errStr.contains('TimeoutException')) {
            if (attempt == 3) rethrow;
            await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
          } else {
            rethrow;
          }
        }
      }
      return result;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DocScanner] scanImageFromBytes failed: $e');
      return 'Failed to scan image. Please try again.';
    }
  }
}
