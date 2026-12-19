import 'dart:convert';
import 'dart:io';

import 'package:anime_waifu/core/app_config.dart';
import 'package:http/http.dart' as http;

/// Uploads custom persona avatars through a Cloudinary unsigned upload preset.
///
/// The preset must be configured in Cloudinary to allow image uploads. No API
/// secret is used by the client. Missing configuration returns `null`, so
/// personas can still be saved with their local avatar path.
class CloudinaryPersonaAvatarService {
  CloudinaryPersonaAvatarService({
    String? cloudName,
    String? uploadPreset,
    String? folder,
    http.Client? client,
  }) : _cloudName = cloudName ?? AppConfig().cloudinaryCloudName,
       _uploadPreset = uploadPreset ?? AppConfig().cloudinaryUploadPreset,
       _folder = folder ?? AppConfig().cloudinaryFolder,
       _client = client ?? http.Client(),
       _ownsClient = client == null;

  final String _cloudName;
  final String _uploadPreset;
  final String _folder;
  final http.Client _client;
  final bool _ownsClient;
  bool _closed = false;

  bool get isConfigured =>
      _cloudName.trim().isNotEmpty && _uploadPreset.trim().isNotEmpty;

  void close() {
    if (_ownsClient && !_closed) {
      _closed = true;
      _client.close();
    }
  }

  /// Returns the secure Cloudinary URL, or `null` when upload is unavailable.
  Future<String?> uploadAvatar(String? avatarPath) async {
    if (!isConfigured || avatarPath == null || avatarPath.trim().isEmpty) {
      return null;
    }

    final file = File(avatarPath);
    if (!await file.exists()) return null;

    final uri = Uri.https(
      'api.cloudinary.com',
      '/v1_1/${Uri.encodeComponent(_cloudName.trim())}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset.trim();
    if (_folder.trim().isNotEmpty) {
      request.fields['folder'] = _folder.trim();
    }
    request.files.add(await http.MultipartFile.fromPath('file', avatarPath));

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw HttpException(
        'Cloudinary avatar upload failed (${response.statusCode})',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Cloudinary returned an invalid response.');
    }
    final secureUrl = decoded['secure_url']?.toString().trim();
    final parsedUrl = secureUrl == null ? null : Uri.tryParse(secureUrl);
    if (parsedUrl == null || parsedUrl.scheme != 'https') {
      throw const FormatException('Cloudinary returned no HTTPS avatar URL.');
    }
    return secureUrl;
  }
}
