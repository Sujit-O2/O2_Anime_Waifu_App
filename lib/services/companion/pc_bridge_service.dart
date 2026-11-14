import 'dart:convert';
import 'dart:typed_data';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/io.dart';

class PcBridgeService {
  PcBridgeService._();
  static final PcBridgeService instance = PcBridgeService._();

  static const _kHost = 'o2_pc_host';
  static const _kPort = 'o2_pc_port';
  static const _kToken = 'o2_pc_token';
  static const _kScheme = 'o2_pc_scheme';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  String? _host;
  int _port = 8765;
  String? _token;
  // 'http' for local LAN; 'https' for remote TLS deployments.
  String _scheme = 'http';

  bool get isPaired => _host != null && (_token?.isNotEmpty ?? false);
  String? get host => _host;
  int get port => _port;
  String get scheme => _scheme;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _host = prefs.getString(_kHost);
    _port = prefs.getInt(_kPort) ?? 8765;
    _scheme = prefs.getString(_kScheme) ?? 'http';
    _token = await _secureStorage.read(key: _kToken);
    if (_token == null) {
      final legacyToken = prefs.getString(_kToken);
      if (legacyToken != null && legacyToken.isNotEmpty) {
        _token = legacyToken;
        await _secureStorage.write(key: _kToken, value: legacyToken);
      }
    }
    await prefs.remove(_kToken);
  }

  Future<void> pair({
    required String host,
    required int port,
    required String token,
  }) async {
    final (normalizedHost, detectedScheme) = _normalizeHost(host);
    if (port < 1 || port > 65535) {
      throw const FormatException('Port must be between 1 and 65535');
    }
    if (token.trim().length < 32) {
      throw const FormatException(
        'Daemon token must contain at least 32 characters',
      );
    }

    _host = normalizedHost;
    _port = port;
    _token = token.trim();
    _scheme = detectedScheme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kHost, normalizedHost);
    await prefs.setInt(_kPort, port);
    await prefs.setString(_kScheme, detectedScheme);
    await _secureStorage.write(key: _kToken, value: _token);
  }

  /// Pairs the app from a scanned QR payload or URI (e.g. o2waifu://pair?host=...&port=...&token=... or JSON)
  Future<void> pairFromQr(String qrData) async {
    final raw = qrData.trim();
    if (raw.startsWith('o2waifu://pair')) {
      final uri = Uri.tryParse(raw);
      if (uri == null) throw const FormatException('Invalid QR pairing URI');
      final host = uri.queryParameters['host'];
      final portStr = uri.queryParameters['port'];
      final token = uri.queryParameters['token'];
      if (host == null || portStr == null || token == null) {
        throw const FormatException('QR pairing URI missing required fields');
      }
      final port = int.tryParse(portStr);
      if (port == null) throw const FormatException('Invalid port in QR URI');
      await pair(host: host, port: port, token: token);
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final host = decoded['host']?.toString();
        final port = int.tryParse(decoded['port']?.toString() ?? '');
        final token = decoded['token']?.toString();
        if (host != null && port != null && token != null) {
          await pair(host: host, port: port, token: token);
          return;
        }
      }
    } catch (_) { /* not a match; FormatException thrown below */ }

    throw const FormatException('Unsupported QR code pairing format');
  }

  (String, String) _normalizeHost(String value) {
    final raw = value.trim();
    // Accept bare hostnames/IPs (no scheme), or explicit http:// / https://
    // since the daemon typically runs over plain HTTP on a local network.
    // bug_hunter: allow-cleartext — local-network daemon default (https:// allowed too).
    final withScheme = raw.contains('://') ? raw : 'http://$raw';
    final uri = Uri.tryParse(withScheme);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('Use a valid host (e.g. 192.168.1.5 or companion.local)');
    }
    return (uri.host, uri.scheme);
  }

  Future<void> unpair() async {
    _host = null;
    _token = null;
    _scheme = 'http';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHost);
    await prefs.remove(_kPort);
    await prefs.remove(_kToken);
    await prefs.remove(_kScheme);
    await _secureStorage.delete(key: _kToken);
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) => Uri(
    scheme: _scheme,
    host: _host!,
    port: _port,
    path: path,
    queryParameters: queryParameters,
  );

  Uri _webSocketUri() =>
      _uri('/ws').replace(scheme: _scheme == 'https' ? 'wss' : 'ws');

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $_token',
    'Content-Type': 'application/json',
  };

  Future<Map<String, dynamic>?> health() async {
    if (!isPaired) return null;
    try {
      final response = await http
          .get(_uri('/health'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      AppLogger.debug('PcBridge', 'health failed: $error');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getPairingInfo() async {
    if (!isPaired) return null;
    try {
      final response = await http
          .get(_uri('/pairing/info'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      AppLogger.debug('PcBridge', 'getPairingInfo failed: $error');
    }
    return null;
  }

  Future<bool> testConnection() async {
    if (!isPaired) return false;
    IOWebSocketChannel? channel;
    try {
      channel = IOWebSocketChannel.connect(
        _webSocketUri(),
        headers: _headers,
        connectTimeout: const Duration(seconds: 5),
      );
      await channel.ready.timeout(const Duration(seconds: 6));
      channel.sink.add(jsonEncode({'type': 'ping'}));
      final reply = await channel.stream.first.timeout(
        const Duration(seconds: 6),
      );
      final decoded = reply is String ? jsonDecode(reply) : reply;
      return decoded is Map && decoded['type'] == 'pong';
    } catch (error) {
      AppLogger.debug('PcBridge', 'WebSocket check failed: $error');
      return false;
    } finally {
      try {
        await channel?.sink.close();
      } catch (_) { /* best-effort cleanup; resource may already be gone */ }
    }
  }

  Future<Map<String, dynamic>?> submitPlan({
    required String goal,
    required List<Map<String, dynamic>> steps,
  }) async {
    if (!isPaired) return null;
    try {
      final response = await http
          .post(
            _uri('/plan/submit'),
            headers: _headers,
            body: jsonEncode({'goal': goal, 'steps': steps}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      AppLogger.debug('PcBridge', 'plan submission failed: $error');
    }
    return null;
  }

  Future<Map<String, dynamic>?> runTask(String taskId) async {
    if (!isPaired || taskId.isEmpty) return null;
    try {
      final response = await http
          .post(
            _uri('/tasks/${Uri.encodeComponent(taskId)}/run'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 40));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      AppLogger.debug('PcBridge', 'task execution failed: $error');
    }
    return null;
  }

  Future<Map<String, dynamic>?> runDesktopAction({
    String? app,
    String? mediaCommand,
  }) async {
    if ((app == null) == (mediaCommand == null)) return null;
    final step = app == null
        ? <String, dynamic>{'action': 'media_control', 'command': mediaCommand}
        : <String, dynamic>{'action': 'launch_app', 'app': app};
    final plan = await submitPlan(
      goal: app == null ? 'Control desktop media' : 'Launch $app',
      steps: [step],
    );
    final planId = plan?['plan_id']?.toString();
    if (planId == null || planId.isEmpty) return null;
    return runTask(planId);
  }

  /// Runs an allowlisted code task safely on the PC companion (e.g. git_status, git_diff, test)
  Future<Map<String, dynamic>?> runCodeTask(
    String taskType, {
    String? target,
  }) async {
    if (!isPaired || taskType.trim().isEmpty) return null;
    final step = <String, dynamic>{
      'action': 'code_task',
      'task': taskType.trim(),
    };
    final plan = await submitPlan(
      goal: 'Execute code task: $taskType',
      steps: [step],
    );
    final planId = plan?['plan_id']?.toString();
    if (planId == null || planId.isEmpty) return null;
    return runTask(planId);
  }

  Future<List<String>?> listFiles(String path) async {
    if (!isPaired) return null;
    try {
      final response = await http
          .get(
            _uri('/files', queryParameters: {'path': path}),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['entries'] is List) {
        return (decoded['entries'] as List)
            .map((entry) => entry.toString())
            .toList();
      }
    } catch (error) {
      AppLogger.debug('PcBridge', 'files failed: $error');
    }
    return null;
  }

  /// Uploads binary or text file to the PC daemon's shared directory
  Future<bool> uploadFile(String relativePath, List<int> bytes) async {
    if (!isPaired || relativePath.isEmpty) return false;
    try {
      final base64Content = base64Encode(bytes);
      final response = await http
          .post(
            _uri('/files/upload'),
            headers: _headers,
            body: jsonEncode({
              'path': relativePath,
              'content_base64': base64Content,
            }),
          )
          .timeout(const Duration(seconds: 30));
      return response.statusCode == 200;
    } catch (error) {
      AppLogger.debug('PcBridge', 'uploadFile failed: $error');
      return false;
    }
  }

  /// Downloads a file from the PC daemon's shared directory
  Future<Uint8List?> downloadFile(String relativePath) async {
    if (!isPaired || relativePath.isEmpty) return null;
    try {
      final response = await http
          .get(
            _uri('/files/download', queryParameters: {'path': relativePath}),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['content_base64'] is String) {
        return base64Decode(decoded['content_base64'] as String);
      }
    } catch (error) {
      AppLogger.debug('PcBridge', 'downloadFile failed: $error');
    }
    return null;
  }
}
