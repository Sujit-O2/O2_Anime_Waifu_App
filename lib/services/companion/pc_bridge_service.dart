import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PcBridgeService {
  PcBridgeService._();
  static final PcBridgeService instance = PcBridgeService._();

  static const _kHost = 'o2_pc_host';
  static const _kPort = 'o2_pc_port';
  static const _kToken = 'o2_pc_token';

  String? _host;
  int _port = 8765;
  String? _token;

  bool get isPaired => _host != null && _token != null;
  String? get host => _host;
  int get port => _port;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _host = prefs.getString(_kHost);
    _port = prefs.getInt(_kPort) ?? 8765;
    _token = prefs.getString(_kToken);
  }

  Future<void> pair({required String host, required int port, required String token}) async {
    _host = host;
    _port = port;
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kHost, host);
    await prefs.setInt(_kPort, port);
    await prefs.setString(_kToken, token);
  }

  Future<void> unpair() async {
    _host = null;
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHost);
    await prefs.remove(_kPort);
    await prefs.remove(_kToken);
  }

  Uri _uri(String path) => Uri.parse('http://$_host:$_port$path');

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
      };

  Future<Map<String, dynamic>?> health() async {
    if (!isPaired) return null;
    try {
      final r = await http.get(_uri('/health')).timeout(const Duration(seconds: 5));
      if (r.statusCode == 200) {
        final decoded = jsonDecode(r.body);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      }
      return null;
    } catch (e) {
      AppLogger.debug('PcBridge', 'health failed: $e');
      return null;
    }
  }

  Future<String?> runShell(String cmd) async {
    if (!isPaired) return null;
    try {
      final r = await http.post(_uri('/shell?cmd=${Uri.encodeComponent(cmd)}'), headers: _headers).timeout(const Duration(seconds: 30));
      if (r.statusCode == 200) {
        final d = jsonDecode(r.body);
        if (d is Map) {
          return d['stdout']?.toString() ?? d['stderr']?.toString() ?? '';
        }
        return r.body;
      }
      return 'Error: ${r.statusCode}';
    } catch (e) {
      AppLogger.debug('PcBridge', 'shell failed: $e');
      return 'Error: $e';
    }
  }

  Future<List<String>?> listFiles(String path) async {
    if (!isPaired) return null;
    try {
      final r = await http.get(_uri('/files?path=${Uri.encodeComponent(path)}'), headers: _headers).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final d = jsonDecode(r.body);
        if (d is Map && d['entries'] is List) {
          return (d['entries'] as List)
              .map((e) => e.toString())
              .toList();
        }
      }
      return null;
    } catch (e) {
      AppLogger.debug('PcBridge', 'files failed: $e');
      return null;
    }
  }
}
