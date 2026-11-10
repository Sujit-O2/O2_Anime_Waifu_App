// lib/services/backup/e2e_sync_service.dart
//
// FEAT-SEC-003 — End-to-end encrypted device-to-device sync via QR.
//
// The companion transfer flow:
//
//   1. Sender picks a passphrase (never leaves the device) and taps
//      "Generate encrypted QR". The full data archive is encrypted with
//      AES-256-CBC + HMAC-SHA256 (Encrypt-then-MAC) and a key derived from the
//      passphrase with PBKDF2-HMAC-SHA256.
//   2. The ciphertext is split into QR-sized chunks. Each chunk is rendered as
//      `O2E2E1:<transferCode>:<index>/<total>:<base64Piece>` and the sender's
//      screen cycles through them; the receiver scans each one with the camera.
//      The 6-character transfer code pairs the two devices and lets the
//      receiver reject chunks from a different session.
//   3. The receiver reassembles the chunks, enters the same passphrase and the
//      archive is decrypted and merged into local storage.
//
// The passphrase is the only secret and it is only ever typed on the two
// devices — it is never encoded in the QR payload, never written to disk and
// never sent anywhere. The QR code carries only ciphertext.
//
// QR capacity: `qr_flutter` renders with error correction level M by default.
// Version 25-M holds ~666 bytes and version 30-M ~858 bytes, so this service
// keeps every QR payload at or below [maxQrPayloadBytes] (800 bytes) to stay
// scannable by phone cameras. Larger archives are split into more chunks; the
// animated QR slideshow on the sender side shows them in order.
//
// The same encrypted payload is also written to a `.sync` file so a large
// archive can be moved with `share_plus` instead of scanning many QRs — the
// file is useless without the passphrase.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

/// Protocol tag carried by every QR payload and `.sync` file.
const String kE2eProtocolPrefix = 'O2E2E1';

/// Conservative per-QR payload ceiling in bytes (see file header).
const int kE2eMaxQrPayloadBytes = 800;

const String _kTransferAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const int _kTransferCodeLength = 6;
const int _kSaltSize = 16;
const int _kIvSize = 16;
const int _kMacSize = 32;
const int _kPbkdf2Iterations = 20000;
const int _kChunkIndexReserve = 16;

final Random _secureRandom = Random.secure();

/// Thrown for malformed payloads, wrong passphrases and incomplete chunk sets.
class E2eSyncException implements Exception {
  const E2eSyncException(this.message);

  final String message;

  @override
  String toString() => 'E2eSyncException: $message';
}

/// One decoded QR chunk.
class E2eScannedChunk {
  const E2eScannedChunk({
    required this.transferCode,
    required this.index,
    required this.total,
    required this.data,
  });

  /// 6-character pairing code shown on the sender screen.
  final String transferCode;

  /// 1-based chunk index.
  final int index;

  /// Total number of chunks in the transfer.
  final int total;

  /// Base64 slice of the encrypted payload.
  final String data;
}

/// How to resolve a key present in both the incoming archive and local data.
enum E2eMergeStrategy {
  /// Incoming archive wins (default for a device transfer).
  incomingWins,

  /// Keep the value already on this device.
  localWins,

  /// Compare `updatedAt`/`timestamp` when both sides have one, else incoming.
  keepNewest,
}

/// Outcome of [E2eSyncService.mergeArchive].
class E2eMergeResult {
  const E2eMergeResult({
    required this.merged,
    required this.profileKeysMerged,
    required this.settingsKeysMerged,
    required this.chatMessagesMerged,
    required this.chatMessagesSkipped,
    required this.affectionFieldsMerged,
    required this.conflicts,
  });

  /// The merged archive, ready to be applied to local storage.
  final Map<String, dynamic> merged;

  final int profileKeysMerged;
  final int settingsKeysMerged;
  final int chatMessagesMerged;
  final int chatMessagesSkipped;
  final int affectionFieldsMerged;

  /// Human-readable list of sections where both sides had different values.
  final List<String> conflicts;

  bool get hasConflicts => conflicts.isNotEmpty;
}

/// Result of [E2eSyncService.exportEncrypted].
class E2eExportResult {
  const E2eExportResult({
    required this.payload,
    required this.chunks,
    required this.file,
    required this.transferCode,
  });

  /// Full encrypted payload (`O2E2E1:<base64>`).
  final String payload;

  /// QR-ready chunks, each within [kE2eMaxQrPayloadBytes].
  final List<String> chunks;

  /// The `.sync` file written for the share-sheet fallback.
  final File file;

  final String transferCode;

  /// True when the whole payload fits in a single QR code.
  bool get fitsSingleQr => chunks.length <= 1;
}

/// Pure, testable core of the E2E sync feature.
///
/// Everything that touches a platform channel (temp files, share sheet,
/// SharedPreferences) is isolated in the `export*` / `import*` / `apply*`
/// methods so the crypto, chunking and merge logic can be unit tested.
abstract final class E2eSyncService {
  // ── Archive ──────────────────────────────────────────────────────────────

  /// Builds the sync archive. Mirrors `ProfileExportHandler.buildExportArchive`
  /// so a GDPR export and a device transfer carry the same sections.
  static Map<String, dynamic> buildSyncArchive({
    required Map<String, dynamic> profile,
    required List<Map<String, dynamic>> chat,
    required Map<String, dynamic> affection,
    required Map<String, dynamic> settings,
    DateTime? exportedAt,
  }) =>
      <String, dynamic>{
        'app': 'O2-Waifu',
        'syncType': 'e2e_device_transfer',
        'protocol': kE2eProtocolPrefix,
        'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
        'profile': profile,
        'chat': chat,
        'affection': affection,
        'settings': settings,
      };

  // ── Crypto ───────────────────────────────────────────────────────────────

  /// Generates the 6-character pairing code shown on the sender screen.
  static String generateTransferCode({Random? random}) {
    final rnd = random ?? _secureRandom;
    final code = StringBuffer();
    for (var i = 0; i < _kTransferCodeLength; i++) {
      code.write(_kTransferAlphabet[rnd.nextInt(_kTransferAlphabet.length)]);
    }
    return code.toString();
  }

  /// Encrypts [plaintext] with [passphrase] → `O2E2E1:<base64 envelope>`.
  ///
  /// Envelope layout: `salt(16) || iv(16) || hmac(32) || ciphertext`.
  static String encryptArchive(List<int> plaintext, String passphrase) {
    if (passphrase.isEmpty) {
      throw ArgumentError.value(passphrase, 'passphrase', 'must not be empty');
    }
    final salt = _randomBytes(_kSaltSize);
    final iv = _randomBytes(_kIvSize);
    final key = _deriveKey(passphrase, salt, _kPbkdf2Iterations);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(encrypt.Key(Uint8List.fromList(key)), mode: encrypt.AESMode.cbc),
    );
    final ciphertext =
        encrypter.encryptBytes(plaintext, iv: encrypt.IV(Uint8List.fromList(iv))).bytes;
    final mac = Hmac(sha256, key).convert(<int>[...iv, ...ciphertext]).bytes;
    final envelope = Uint8List.fromList(<int>[
      ...salt,
      ...iv,
      ...mac,
      ...ciphertext,
    ]);
    return '$kE2eProtocolPrefix:${base64Encode(envelope)}';
  }

  /// Decrypts a payload produced by [encryptArchive].
  ///
  /// Throws [E2eSyncException] on a malformed payload, wrong passphrase or
  /// tampered ciphertext — callers translate that into "check the passphrase".
  static List<int> decryptArchive(String payload, String passphrase) {
    if (!payload.startsWith('$kE2eProtocolPrefix:')) {
      throw const E2eSyncException('not an O2-Waifu sync payload');
    }
    final String body;
    try {
      body = payload.substring(kE2eProtocolPrefix.length + 1);
    } catch (_) {
      throw const E2eSyncException('malformed sync payload');
    }
    final Uint8List envelope;
    try {
      envelope = base64Decode(body);
    } on FormatException {
      throw const E2eSyncException('sync payload is not valid base64');
    }
    if (envelope.length < _kSaltSize + _kIvSize + _kMacSize + 1) {
      throw const E2eSyncException('sync payload is truncated');
    }
    final salt = envelope.sublist(0, _kSaltSize);
    final iv = envelope.sublist(_kSaltSize, _kSaltSize + _kIvSize);
    final mac = envelope.sublist(
      _kSaltSize + _kIvSize,
      _kSaltSize + _kIvSize + _kMacSize,
    );
    final ciphertext = envelope.sublist(_kSaltSize + _kIvSize + _kMacSize);
    final key = _deriveKey(passphrase, salt, _kPbkdf2Iterations);
    final expected = Hmac(sha256, key).convert(<int>[...iv, ...ciphertext]).bytes;
    if (!_constantTimeEquals(mac, expected)) {
      throw const E2eSyncException('wrong passphrase or tampered payload');
    }
    final encrypter = encrypt.Encrypter(
      encrypt.AES(encrypt.Key(Uint8List.fromList(key)), mode: encrypt.AESMode.cbc),
    );
    return encrypter.decryptBytes(
      encrypt.Encrypted(Uint8List.fromList(ciphertext)),
      iv: encrypt.IV(Uint8List.fromList(iv)),
    );
  }

  /// Decrypts and JSON-decodes a payload into an archive map.
  static Map<String, dynamic> importArchive({
    required String payload,
    required String passphrase,
  }) {
    final bytes = decryptArchive(payload, passphrase);
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const E2eSyncException('archive is not valid JSON');
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw const E2eSyncException('archive is not a JSON object');
  }

  // ── QR chunking ──────────────────────────────────────────────────────────

  /// Splits [payload] into QR-sized chunks tagged with [transferCode].
  ///
  /// Chunk format: `O2E2E1:<code>:<index>/<total>:<base64Piece>`.
  /// Every returned string is at most [maxPayloadBytes] bytes so it fits a
  /// phone-camera QR scan (see [kE2eMaxQrPayloadBytes]).
  static List<String> chunkForQr(
    String payload, {
    required String transferCode,
    int maxPayloadBytes = kE2eMaxQrPayloadBytes,
  }) {
    if (transferCode.isEmpty) {
      throw ArgumentError.value(transferCode, 'transferCode', 'must not be empty');
    }
    if (!payload.startsWith('$kE2eProtocolPrefix:')) {
      throw const E2eSyncException('payload must start with $kE2eProtocolPrefix');
    }
    final prefix = '$kE2eProtocolPrefix:$transferCode:';
    final body = payload.substring(kE2eProtocolPrefix.length + 1);
    // base64 expands 4/3 — reserve room for the "idx/total:" suffix.
    final maxChunkBytes = ((maxPayloadBytes - prefix.length - _kChunkIndexReserve) * 3) ~/ 4;
    if (maxChunkBytes <= 0) {
      throw ArgumentError.value(
        maxPayloadBytes,
        'maxPayloadBytes',
        'too small for the chunk header',
      );
    }
    final total = (body.length / maxChunkBytes).ceil();
    final chunks = <String>[];
    for (var i = 0; i < total; i++) {
      final start = i * maxChunkBytes;
      final end = min(start + maxChunkBytes, body.length);
      final piece = body.substring(start, end);
      final chunk = '$prefix${i + 1}/$total:$piece';
      if (chunk.length > maxPayloadBytes) {
        throw StateError('chunk ${i + 1}/$total exceeds QR capacity');
      }
      chunks.add(chunk);
    }
    return chunks;
  }

  /// Parses and validates one scanned QR value.
  static E2eScannedChunk parseScannedChunk(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('$kE2eProtocolPrefix:')) {
      throw const E2eSyncException('not an O2-Waifu sync code');
    }
    final rest = trimmed.substring(kE2eProtocolPrefix.length + 1);
    final parts = rest.split(':');
    if (parts.length != 3) {
      throw const E2eSyncException('malformed sync code');
    }
    final code = parts[0];
    if (code.isEmpty) {
      throw const E2eSyncException('sync code is missing the transfer code');
    }
    final indexParts = parts[1].split('/');
    if (indexParts.length != 2) {
      throw const E2eSyncException('malformed chunk index');
    }
    final index = int.tryParse(indexParts[0]);
    final total = int.tryParse(indexParts[1]);
    if (index == null || total == null || index < 1 || total < 1 || index > total) {
      throw const E2eSyncException('invalid chunk index');
    }
    if (parts[2].isEmpty) {
      throw const E2eSyncException('sync chunk has no payload');
    }
    return E2eScannedChunk(
      transferCode: code,
      index: index,
      total: total,
      data: parts[2],
    );
  }

  /// Reassembles scanned chunks into the full encrypted payload.
  ///
  /// Chunks for a different [transferCode] are ignored; duplicates are
  /// accepted (the camera can fire twice on the same code). Throws when the
  /// set is incomplete.
  static String reassembleQrChunks(
    List<String> scans, {
    required String transferCode,
  }) {
    final byIndex = <int, String>{};
    var total = 0;
    for (final raw in scans) {
      final E2eScannedChunk chunk;
      try {
        chunk = parseScannedChunk(raw);
      } on E2eSyncException {
        continue; // unrelated QR in the camera frame
      }
      if (chunk.transferCode != transferCode) continue;
      total = chunk.total;
      byIndex[chunk.index] = chunk.data;
    }
    if (total == 0) {
      throw E2eSyncException('no chunks scanned for transfer code $transferCode');
    }
    if (byIndex.length != total) {
      final missing = <int>[
        for (var i = 1; i <= total; i++)
          if (!byIndex.containsKey(i)) i,
      ];
      throw E2eSyncException('missing chunks: $missing');
    }
    final joined = StringBuffer();
    for (var i = 1; i <= total; i++) {
      joined.write(byIndex[i]);
    }
    return '$kE2eProtocolPrefix:${joined.toString()}';
  }

  /// True when [payload] fits in a single QR code.
  static bool fitsSingleQr(String payload) =>
      payload.length <= kE2eMaxQrPayloadBytes;

  // ── Merge ────────────────────────────────────────────────────────────────

  /// Merges an incoming archive into the current local archive.
  ///
  /// Pure function — no I/O — so merge semantics can be unit tested. Chat
  /// messages are de-duplicated by `id` / `messageId` / `timestamp`.
  static E2eMergeResult mergeArchive({
    required Map<String, dynamic> incoming,
    required Map<String, dynamic> current,
    E2eMergeStrategy strategy = E2eMergeStrategy.incomingWins,
  }) {
    final conflicts = <String>[];

    final incomingProfile = _asMap(incoming['profile']);
    final currentProfile = _asMap(current['profile']);
    final mergedProfile = <String, dynamic>{...currentProfile};
    final profileMerged = _mergeMapInto(
      mergedProfile,
      incomingProfile,
      strategy,
      conflicts,
      'profile',
    );

    final incomingSettings = _asMap(incoming['settings']);
    final currentSettings = _asMap(current['settings']);
    final mergedSettings = <String, dynamic>{...currentSettings};
    final settingsMerged = _mergeMapInto(
      mergedSettings,
      incomingSettings,
      strategy,
      conflicts,
      'settings',
    );

    final incomingAffection = _asMap(incoming['affection']);
    final currentAffection = _asMap(current['affection']);
    final mergedAffection = <String, dynamic>{...currentAffection};
    final affectionMerged = _mergeMapInto(
      mergedAffection,
      incomingAffection,
      strategy,
      conflicts,
      'affection',
    );

    final mergedChat = <Map<String, dynamic>>[
      for (final raw in _asList(current['chat']))
        Map<String, dynamic>.from(raw),
    ];
    final indexById = <String, int>{
      for (var i = 0; i < mergedChat.length; i++)
        if (_messageId(mergedChat[i]) case final String id) id: i,
    };
    var chatMerged = 0;
    var chatSkipped = 0;
    for (final raw in _asList(incoming['chat'])) {
      final message = Map<String, dynamic>.from(raw);
      final id = _messageId(message);
      final existingIndex = id == null ? null : indexById[id];
      if (existingIndex != null) {
        final existing = mergedChat[existingIndex];
        switch (strategy) {
          case E2eMergeStrategy.incomingWins:
            mergedChat[existingIndex] = message;
            chatMerged++;
          case E2eMergeStrategy.localWins:
            chatSkipped++;
          case E2eMergeStrategy.keepNewest:
            if (_messageTime(message) >= _messageTime(existing)) {
              mergedChat[existingIndex] = message;
              chatMerged++;
            } else {
              chatSkipped++;
            }
        }
        continue;
      }
      if (id != null) indexById[id] = mergedChat.length;
      mergedChat.add(message);
      chatMerged++;
    }
    mergedChat.sort((a, b) => _messageTime(a).compareTo(_messageTime(b)));

    return E2eMergeResult(
      merged: <String, dynamic>{
        'app': incoming['app'] ?? current['app'] ?? 'O2-Waifu',
        'syncType': 'e2e_device_transfer',
        'mergedAt': DateTime.now().toIso8601String(),
        'profile': mergedProfile,
        'chat': mergedChat,
        'affection': mergedAffection,
        'settings': mergedSettings,
      },
      profileKeysMerged: profileMerged,
      settingsKeysMerged: settingsMerged,
      chatMessagesMerged: chatMerged,
      chatMessagesSkipped: chatSkipped,
      affectionFieldsMerged: affectionMerged,
      conflicts: List.unmodifiable(conflicts),
    );
  }

  /// Builds the local "current" archive used as the merge baseline.
  static Map<String, dynamic> buildLocalArchive({
    required Map<String, dynamic> profile,
    required List<Map<String, dynamic>> chat,
    required Map<String, dynamic> affection,
    required Map<String, dynamic> settings,
  }) =>
      <String, dynamic>{
        'profile': profile,
        'chat': chat,
        'affection': affection,
        'settings': settings,
      };

  // ── File / platform I/O ──────────────────────────────────────────────────

  /// Encrypts [archive] and writes the `.sync` file used by the share sheet.
  static Future<E2eExportResult> exportEncrypted({
    required Map<String, dynamic> archive,
    required String passphrase,
    required String transferCode,
    String? directory,
  }) async {
    final plaintext = utf8.encode(jsonEncode(archive));
    final payload = encryptArchive(plaintext, passphrase);
    final chunks = chunkForQr(payload, transferCode: transferCode);
    final dir = directory ?? (await getTemporaryDirectory()).path;
    final file = File(
      p.join(dir, 'o2_waifu_e2e_${transferCode}_${DateTime.now().millisecondsSinceEpoch}.sync'),
    );
    await file.writeAsString(payload, flush: true);
    return E2eExportResult(
      payload: payload,
      chunks: chunks,
      file: file,
      transferCode: transferCode,
    );
  }

  /// Reads and decrypts a `.sync` file produced by [exportEncrypted].
  static Future<Map<String, dynamic>> importFromFile(
    File file,
    String passphrase,
  ) async {
    final payload = await file.readAsString();
    return importArchive(payload: payload, passphrase: passphrase);
  }

  /// Applies a merged archive to on-device storage.
  ///
  /// Profile and settings keys are written to SharedPreferences; chat is
  /// appended to the `local_chat_cache_v1` list; affection is stored in
  /// [AppDB] so `AffectionService` can pick it up on next launch.
  static Future<void> applyMergeToLocalStores(E2eMergeResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final merged = result.merged;

    for (final entry in _asMap(merged['profile']).entries) {
      await prefs.setString(entry.key, '${entry.value}');
    }
    for (final entry in _asMap(merged['settings']).entries) {
      await prefs.setString(entry.key, '${entry.value}');
    }

    final chat = _asList(merged['chat'])
        .map((raw) => Map<String, dynamic>.from(raw))
        .toList();
    if (chat.isNotEmpty) {
      final existing = <Map<String, dynamic>>[];
      final rawCache = prefs.getString('local_chat_cache_v1');
      if (rawCache != null && rawCache.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawCache);
          if (decoded is List) {
            existing.addAll(
              decoded.whereType<Map<String, dynamic>>(),
            );
          }
        } on FormatException {
          // Corrupt cache — start a fresh list.
        }
      }
      final seen = <String>{
        for (final message in existing)
          if (_messageId(message) case final String id) id,
      };
      for (final message in chat) {
        final id = _messageId(message);
        if (id != null && seen.contains(id)) continue;
        if (id != null) seen.add(id);
        existing.add(message);
      }
      existing.sort((a, b) => _messageTime(a).compareTo(_messageTime(b)));
      await prefs.setString('local_chat_cache_v1', jsonEncode(existing));
    }

    final affection = _asMap(merged['affection']);
    if (affection.isNotEmpty) {
      final points = int.tryParse('${affection['points'] ?? 0}') ?? 0;
      final streak = int.tryParse('${affection['streakDays'] ?? 0}') ?? 0;
      await PrefsCache.setInt('e2e_affection_points', points);
      await PrefsCache.setInt('e2e_affection_streak_days', streak);
      try {
        await AppDB.instance.setMap('e2e_affection_snapshot', affection);
      } catch (_) {
        // sqflite unavailable (tests, web) — PrefsCache already has the values.
      }
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static int _mergeMapInto(
    Map<String, dynamic> target,
    Map<String, dynamic> incoming,
    E2eMergeStrategy strategy,
    List<String> conflicts,
    String section,
  ) {
    var changed = 0;
    for (final entry in incoming.entries) {
      if (!target.containsKey(entry.key)) {
        target[entry.key] = entry.value;
        changed++;
        continue;
      }
      switch (strategy) {
        case E2eMergeStrategy.incomingWins:
          if (target[entry.key] != entry.value) {
            target[entry.key] = entry.value;
            changed++;
            conflicts.add('$section.${entry.key}');
          }
        case E2eMergeStrategy.localWins:
          break;
        case E2eMergeStrategy.keepNewest:
          if (_isNewerValue(entry.value, target[entry.key])) {
            target[entry.key] = entry.value;
            changed++;
          }
      }
    }
    return changed;
  }

  static bool _isNewerValue(dynamic incoming, dynamic current) {
    if (incoming is Map && current is Map) {
      final inTime = _asInt(incoming['updatedAt'] ?? incoming['timestamp']);
      final curTime = _asInt(current['updatedAt'] ?? current['timestamp']);
      if (inTime != null && curTime != null) return inTime > curTime;
    }
    final inTime = _asInt(incoming);
    final curTime = _asInt(current);
    if (inTime != null && curTime != null) return inTime > curTime;
    return incoming != null && incoming != current;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final raw in value)
        if (raw is Map) Map<String, dynamic>.from(raw),
    ];
  }

  static String? _messageId(Map<String, dynamic> message) {
    final id = message['id'] ?? message['messageId'];
    if (id != null && '$id'.isNotEmpty) return '$id';
    final timestamp = message['timestamp'] ?? message['createdAt'] ?? message['time'];
    if (timestamp != null && '$timestamp'.isNotEmpty) return 'ts:$timestamp';
    return null;
  }

  static int _messageTime(Map<String, dynamic> message) {
    final raw = message['timestamp'] ?? message['createdAt'] ?? message['time'];
    return _asInt(raw) ?? 0;
  }

  static Uint8List _randomBytes(int length) => Uint8List.fromList(
        List<int>.generate(length, (_) => _secureRandom.nextInt(256)),
      );

  static Uint8List _deriveKey(String passphrase, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(passphrase));
    var u = hmac.convert(<int>[
      ...salt,
      0,
      0,
      0,
      1,
    ]).bytes;
    final block = Uint8List.fromList(u);
    for (var j = 1; j < iterations; j++) {
      u = hmac.convert(u).bytes;
      for (var k = 0; k < block.length; k++) {
        block[k] ^= u[k];
      }
    }
    return block;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }
}
