import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class RobustHttpClient {
  static final http.Client _client = http.Client();

  static Future<http.Response> get(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 15),
  }) {
    return _client.get(url, headers: headers).timeout(timeout);
  }

  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration timeout = const Duration(seconds: 15),
  }) {
    return _client
        .post(
          url,
          headers: headers,
          body: body,
          encoding: encoding,
        )
        .timeout(timeout);
  }

  static void close() => _client.close();
}
