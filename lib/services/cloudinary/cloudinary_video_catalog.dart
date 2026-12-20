import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:http/http.dart' as http;

/// Dynamically lists Cloudinary video resource public IDs via the
/// Cloudinary Management API (requires the API key/secret).
///
/// Returns an empty list when configuration is incomplete or the request
/// fails; callers should fall back to explicitly configured IDs.
Future<List<String>> fetchCloudinaryVideoPublicIds() async {
  final cloudName = AppConfig().cloudinaryCloudName.trim();
  final apiKey = AppConfig().cloudinaryApiKey.trim();
  final apiSecret = AppConfig().cloudinaryApiSecret.trim();
  if (cloudName.isEmpty || apiKey.isEmpty || apiSecret.isEmpty) {
    return const [];
  }
  try {
    final auth = base64.encode(utf8.encode('$apiKey:$apiSecret'));
    final uri = Uri.https(
      'api.cloudinary.com',
      '/v1_1/$cloudName/resources/video?max_results=100',
    );
    final response = await http
        .get(uri, headers: {'Authorization': 'Basic $auth'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return const [];
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final resources = body['resources'];
    if (resources is! List) return const [];
    final ids = <String>[];
    for (final resource in resources) {
      if (resource is Map && resource['public_id'] is String) {
        ids.add(resource['public_id'].toString());
      }
    }
    return ids;
  } catch (_) {
    return const [];
  }
}
