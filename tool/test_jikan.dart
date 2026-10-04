import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

void main() async {
  try {
    final res = await http.get(Uri.parse('https://api.jikan.moe/v4/top/anime?limit=10'));
    debugPrint('Top Anime Status: ${res.statusCode}');
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body)['data'] as List?;
      debugPrint('Top Anime Count: ${list?.length}');
    }
    
    final res2 = await http.get(Uri.parse('https://api.jikan.moe/v4/anime?q=romance&limit=10&sfw=true'));
    debugPrint('Search Romance Status: ${res2.statusCode}');
    if (res2.statusCode == 200) {
      final list2 = jsonDecode(res2.body)['data'] as List?;
      debugPrint('Search Romance Count: ${list2?.length}');
    }
  } catch (e) {
    debugPrint('Error: $e');
  }
}
