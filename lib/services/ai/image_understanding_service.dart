import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class ImageUnderstandingService {
  static final ImageUnderstandingService _instance = ImageUnderstandingService._();
  factory ImageUnderstandingService() => _instance;
  ImageUnderstandingService._();

  /// Explicit singleton accessor for #19
  static ImageUnderstandingService get instance => _instance;

  static const String _visionApiUrl = 'https://api.openai.com/v1/chat/completions';
  
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _apiKey;

  Future<void> init(String apiKey) async {
    await _secureStorage.write(key: 'openai_api_key', value: apiKey);
    _apiKey = apiKey;
  }

  Future<String?> loadApiKey() async {
    _apiKey = await _secureStorage.read(key: 'openai_api_key');
    return _apiKey;
  }

  Future<ImageAnalysis?> analyzeImage(Uint8List imageBytes, {String? prompt}) async {
    if (_apiKey == null) {
      AppLogger.info('ImageAI', 'No API key configured');
      return null;
    }
    
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_visionApiUrl))
        ..headers['Authorization'] = 'Bearer $_apiKey'
        ..files.add(http.MultipartFile.fromBytes('file', imageBytes, filename: 'image.jpg'))
        ..fields['model'] = 'gpt-4o-mini'
        ..fields['messages'] = jsonEncode([
          {
            'role': 'user',
            'content': [
              {'type': 'text', 'text': prompt ?? 'Describe this image in detail.'},
              {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,${base64Encode(imageBytes)}'}}
            ]
          }
        ]);
      
      final response = await secureHttpClient.send(request);
      
      if (response.statusCode == 200) {
        final data = await response.stream.bytesToString();
        final decoded = jsonDecode(data) as Map<String, dynamic>?;
        // Null-safe extraction with ?. and ?? fallback (#142)
        final choices = decoded?['choices'] as List<dynamic>?;
        final content = (choices != null && choices.isNotEmpty
                ? (choices[0] as Map<String, dynamic>?)?['message']?['content'] as String?
                : null) ??
            decoded?['choices']?[0]?['message']?['content'] as String? ??
            '';
        if (content.isNotEmpty) {
          return ImageAnalysis(description: content, timestamp: DateTime.now());
        }
      }
    } catch (e) {
      AppLogger.info('ImageAI', 'Analysis error: $e');
    }
    
    return null;
  }

  Future<List<ChatMessage>> generateFromImage(Uint8List imageBytes) async {
    final analysis = await analyzeImage(imageBytes);
    if (analysis == null) return [];
    
    return [
      ChatMessage(role: 'user', content: '[Image shared]'),
      ChatMessage(role: 'assistant', content: analysis.description),
    ];
  }
}

class ImageAnalysis {
  final String description;
  final DateTime timestamp;
  final List<String> labels;

  ImageAnalysis({
    required this.description,
    required this.timestamp,
    this.labels = const [],
  });
}