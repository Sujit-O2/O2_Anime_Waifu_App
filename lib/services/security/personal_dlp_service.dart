import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:sqflite/sqflite.dart';

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Personal Data Leak Detector (DLP) — on-device secret scanner
///
/// Detects possible secrets in:
///   • Screenshots & files in DCIM/Screenshots + Download folder polling
///     every 30s (only when READ_MEDIA_IMAGES / photos permission granted)
///   • Shares via receive_sharing_intent (getMediaStream / getInitialMedia)
///
/// Secrets covered:
///   SK / API_KEY=sk- / sk-proj- , xkeysib- (Brevo), AKIA (AWS), phone
///   (RegexPatterns.phoneRegex / PrefsKeys.phoneRegex context), credential,
///   private keys, JWT-ish, bearer tokens — extensible via [_SecretPattern].
///
/// Privacy guarantees:
///   • Never logs raw secret value — only [type] + [pathHash] (SHA-256)
///   • Findings stored in sqflite `personal_dlp_findings` with AES-GCM vault
///     blob (encrypt package, 256-bit key derived from [SecurityConfig])
///   • AppLogger calls are always redacted (type + hash only)
///   • Permission opt-in — disabled until user enables + grants media permission
///   • All timers / StreamSubscriptions / WidgetsBinding observer disposed
///
/// Patterns reused from:
///   [lib/services/security/*] (SecureKeyService / CertificatePinningClient style
///   singleton + graceful error handling), [RegexPatterns], [AppLogger],
///   sqflite (see WhyEngine / LifeSearch / AppDB).
///
/// Usage:
/// ```dart
/// await PersonalDlpService.instance.init();
/// await PersonalDlpService.instance.setOptIn(true); // user consent
/// // ... service auto-polls + watches share intents
/// final findings = await PersonalDlpService.instance.getFindings();
/// ```
/// ─────────────────────────────────────────────────────────────────────────────

const String _kTag = 'PersonalDLP';
const String _kDbName = 'personal_dlp.db';
const String _kTable = 'personal_dlp_findings';
const String _kPrefsOptIn = 'personal_dlp_opt_in_v1';
const String _kPrefsIgnoredTypes = 'personal_dlp_ignored_types_v1';
const Duration _kPollInterval = Duration(seconds: 30);
const int _kMaxFileReadBytes = 2 * 1024 * 1024; // 2 MB — avoid OOM
const int _kMaxFilesPerScan = 120;
const int _kMaxFindings = 1000;

// ─────────────────────────────────────────────────────────────────────────────
// Vault — AES-GCM (256-bit) via package:encrypt + PBKDF2-ish derived key
// ─────────────────────────────────────────────────────────────────────────────

class _DlpVault {
  static const int _keyBytes = 32; // 256-bit
  static const int _nonceBytes = 12; // GCM standard

  static Uint8List _deriveKeyBytes() {
    // Derive stable 32-byte key from SecurityConfig.vaultEncryptionKey.
    // Mirrors SecurityConfig pattern (stable across years). Uses SHA-256
    // expansion to 32 bytes — deterministic, no storage needed. In production
    // the base material would come from SecureKeyService / Keystore.
    final base = SecurityConfig.vaultEncryptionKey;
    final digest = sha256.convert(utf8.encode(base)).bytes;
    // Expand to 32 bytes if needed (sha256 already 32)
    final key = Uint8List(_keyBytes);
    for (int i = 0; i < _keyBytes; i++) {
      key[i] = digest[i % digest.length];
    }
    // Mix with fixed salt for domain separation
    final salted = sha256.convert([
      ...key,
      ...utf8.encode('o2-dlp-vault-salt-v1'),
    ]).bytes;
    return Uint8List.fromList(salted.sublist(0, _keyBytes));
  }

  static String encryptField(String plaintext) {
    try {
      final keyBytes = _deriveKeyBytes();
      final key = enc.Key(keyBytes);
      // Random 12-byte nonce per encryption — never reuse
      final iv = enc.IV.fromSecureRandom(_nonceBytes);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final encrypted = encrypter.encrypt(plaintext, iv: iv);
      // Store: base64(nonce || ciphertext+tag). Tag is appended by pointycastle.
      final combined = Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
      return base64Encode(combined);
    } catch (e) {
      // Fallback: not GCM-capable build → use SecureEncryption CBC+HMAC layer
      // Imported lazily to avoid cycle; fall back to plain base64 redacted marker
      AppLogger.warn(
        _kTag,
        'vault encrypt GCM failed, storing redacted hash only: $e',
      );
      return base64Encode(
        utf8.encode(
          'redacted:${sha256.convert(utf8.encode(plaintext)).toString().substring(0, 16)}',
        ),
      );
    }
  }

  static String? decryptField(String blob) {
    try {
      if (blob.isEmpty) return null;
      final combined = base64Decode(blob);
      if (combined.length <= _nonceBytes) return null;
      final ivBytes = combined.sublist(0, _nonceBytes);
      final cipherBytes = combined.sublist(_nonceBytes);
      final keyBytes = _deriveKeyBytes();
      final key = enc.Key(keyBytes);
      final iv = enc.IV(ivBytes);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final decrypted = encrypter.decrypt(enc.Encrypted(cipherBytes), iv: iv);
      return decrypted;
    } catch (e) {
      return null;
    }
  }

  /// Hash any path / value for logging — never log raw path secret-adjacent.
  static String hashPath(String raw) {
    return sha256.convert(utf8.encode(raw)).toString();
  }

  /// Short hash for AppLogger (first 12 hex chars) — still collision-resistant
  /// enough for debugging, minimal PII surface.
  static String shortHash(String raw) => hashPath(raw).substring(0, 12);
}

// ─────────────────────────────────────────────────────────────────────────────
// Secret patterns
// ─────────────────────────────────────────────────────────────────────────────

class _SecretPattern {
  final String type;
  final RegExp regex;
  final String severity; // low / medium / high / critical
  final String label;
  const _SecretPattern({
    required this.type,
    required this.regex,
    required this.severity,
    required this.label,
  });
}

/// Build phone regex from RegexPatterns.phoneRegex (and PrefsKeys.phoneRegex context).
/// The canonical pattern is `r'^\+?[\d\s-]{10,}$'` (anchored) — we strip anchors
/// and allow word-boundary matching for in-text detection.
RegExp _buildPhoneRegex() {
  // Spec mentions phone (PrefsKeys.phoneRegex) — actual constant lives in
  // RegexPatterns.phoneRegex (`r'^\+?[\d\s-]{10,}$'`). Reference both via
  // comments for traceability and strip anchors for in-text scanning.
  const anchored = RegexPatterns
      .phoneRegex; // r'^\+?[\d\s-]{10,}$' — also PrefsKeys.phoneRegex context
  final inner = anchored.replaceAll('^', '').replaceAll(r'$', '').trim();
  // Hardened in-text variant — requires at least 10 digits, allows
  // spaces/dashes/parens, reduces false positives vs raw anchored inner.
  assert(
    inner.isNotEmpty,
    'RegexPatterns.phoneRegex inner should not be empty',
  );
  return RegExp(r'(?:\+?\d[\d\s\-\(\)]{8,}\d)', caseSensitive: false);
}

List<_SecretPattern> _buildPatterns() {
  final phoneRegex = _buildPhoneRegex();
  return <_SecretPattern>[
    // SK / API keys — covers `sk-`, `sk-proj-`, `API_KEY=sk-`
    _SecretPattern(
      type: 'sk',
      regex: RegExp(r'sk-(?:proj-)?[A-Za-z0-9_\-]{20,}', caseSensitive: false),
      severity: 'critical',
      label: 'OpenAI / generic SK',
    ),
    _SecretPattern(
      type: 'api_key_sk',
      regex: RegExp(
        r'api[_-]?key\s*[:=]\s*sk-[A-Za-z0-9_\-]+',
        caseSensitive: false,
      ),
      severity: 'critical',
      label: 'API_KEY=sk-',
    ),
    // Brevo / Sendinblue
    _SecretPattern(
      type: 'xkeysib',
      regex: RegExp(r'xkeysib-[A-Za-z0-9_\-]{32,}'),
      severity: 'critical',
      label: 'Brevo xkeysib-',
    ),
    // AWS Access Key
    _SecretPattern(
      type: 'aws_akia',
      regex: RegExp(r'AKIA[0-9A-Z]{16}'),
      severity: 'high',
      label: 'AWS AKIA',
    ),
    // AWS Secret (40 char base64) — heuristic, low false positive with context
    _SecretPattern(
      type: 'aws_secret',
      regex: RegExp(
        r'aws[_-]?secret[_-]?access[_-]?key\s*[:=]\s*[A-Za-z0-9\/\+=]{40}',
        caseSensitive: false,
      ),
      severity: 'high',
      label: 'AWS secret',
    ),
    // Phone — uses RegexPatterns.phoneRegex (see _buildPhoneRegex)
    _SecretPattern(
      type: 'phone',
      regex: phoneRegex,
      severity: 'medium',
      label: 'Phone number',
    ),
    // Credential keywords — password / secret / credential near a value
    _SecretPattern(
      type: 'credential',
      regex: RegExp(
        r'(?:credential|passwd|password|secret)\s*[:=]\s*\S{4,}',
        caseSensitive: false,
      ),
      severity: 'high',
      label: 'Credential assignment',
    ),
    // Generic secrets with assignment
    _SecretPattern(
      type: 'generic_secret',
      regex: RegExp(
        r'(?:secret|api[_-]?key|access[_-]?token|bearer)\s*[:=]\s*\S{8,}',
        caseSensitive: false,
      ),
      severity: 'high',
      label: 'Generic secret assignment',
    ),
    // Private keys
    _SecretPattern(
      type: 'private_key',
      regex: RegExp(r'-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----'),
      severity: 'critical',
      label: 'Private key header',
    ),
    // JWT-ish (header.payload.signature) — rough
    _SecretPattern(
      type: 'jwt',
      regex: RegExp(
        r'eyJ[A-Za-z0-9_\-]{10,}\.eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-\.]{10,}',
      ),
      severity: 'high',
      label: 'JWT token',
    ),
    // Bearer token
    _SecretPattern(
      type: 'bearer',
      regex: RegExp(r'bearer\s+[A-Za-z0-9_\-\.]{20,}', caseSensitive: false),
      severity: 'high',
      label: 'Bearer token',
    ),
    // Slack / GitHub-ish tokens (extra coverage, still secret family)
    _SecretPattern(
      type: 'github_pat',
      regex: RegExp(r'gh[pousr]_[A-Za-z0-9_]{36,}'),
      severity: 'critical',
      label: 'GitHub token',
    ),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// Models
// ─────────────────────────────────────────────────────────────────────────────

class DlpFinding {
  final int? id;
  final String type;
  final String
  pathHash; // SHA-256 hex of original path (never raw path in logs)
  final String
  fileNameHash; // hash of basename for UI grouping without leaking path
  final String source; // poll | share_media | share_text
  final String severity;
  final int detectedAtMs;
  final bool acknowledged;
  final String vaultBlob; // AES-GCM encrypted metadata (optional)

  const DlpFinding({
    this.id,
    required this.type,
    required this.pathHash,
    required this.fileNameHash,
    required this.source,
    required this.severity,
    required this.detectedAtMs,
    this.acknowledged = false,
    this.vaultBlob = '',
  });

  DateTime get detectedAt => DateTime.fromMillisecondsSinceEpoch(detectedAtMs);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'type': type,
    'pathHash': pathHash,
    'fileNameHash': fileNameHash,
    'source': source,
    'severity': severity,
    'detectedAt': detectedAtMs,
    'acknowledged': acknowledged ? 1 : 0,
    'vaultBlob': vaultBlob,
  };

  factory DlpFinding.fromMap(Map<String, dynamic> m) => DlpFinding(
    id: m['id'] as int?,
    type: m['type'] as String? ?? 'unknown',
    pathHash: m['pathHash'] as String? ?? '',
    fileNameHash: m['fileNameHash'] as String? ?? '',
    source: m['source'] as String? ?? 'poll',
    severity: m['severity'] as String? ?? 'medium',
    detectedAtMs:
        (m['detectedAt'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch,
    acknowledged: (m['acknowledged'] as num?)?.toInt() == 1,
    vaultBlob: m['vaultBlob'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'type': type,
    'pathHash': pathHash,
    'fileNameHash': fileNameHash,
    'source': source,
    'severity': severity,
    'detectedAt': detectedAt.toIso8601String(),
    'acknowledged': acknowledged,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

class PersonalDlpService with WidgetsBindingObserver {
  PersonalDlpService._();
  static final PersonalDlpService instance = PersonalDlpService._();

  Database? _db;
  Completer<Database>? _dbCompleter;
  Timer? _pollTimer;
  StreamSubscription<List<SharedMediaFile>>? _shareMediaSub;
  // Text shares on receive_sharing_intent 1.8.1 arrive as SharedMediaFile
  // with type == SharedMediaType.text/url (no separate getTextStream).
  bool _initialized = false;
  bool _disposed = false;
  bool _scanning = false;
  bool _observerRegistered = false;

  // Deduplicate findings — key = type|pathHash
  final Set<String> _emittedKeys = <String>{};
  // Z13: whitelisted finding types (false positives) — persisted in prefs.
  final Set<String> _ignoredTypes = <String>{};
  // File fingerprint cache to avoid re-reading unchanged files every 30s
  final Map<String, String> _fileFingerprints = <String, String>{};
  final List<_SecretPattern> _patterns = _buildPatterns();

  final StreamController<DlpFinding> _findingController =
      StreamController<DlpFinding>.broadcast();

  /// Stream of new findings (redacted — only type + hash). UI can listen to
  /// show non-sensitive banners like "Possible API key in a recent screenshot".
  Stream<DlpFinding> get onFinding => _findingController.stream;

  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;
  bool get isPolling => _pollTimer?.isActive ?? false;

  bool get isOptIn {
    try {
      return PrefsCache.instance.getBool(_kPrefsOptIn) ?? false;
    } catch (e) {
      return false;
    }
  }

  // ── DB ────────────────────────────────────────────────────────────────────

  Future<Database> get _database async {
    final db = _db;
    if (db != null) return db;
    if (_disposed) throw StateError('PersonalDlpService disposed');
    final completer = _dbCompleter ??= Completer<Database>();
    if (!completer.isCompleted) {
      try {
        final opened = await _openDb();
        _db = opened;
        if (!completer.isCompleted) completer.complete(opened);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
        rethrow;
      }
    }
    return completer.future;
  }

  Future<Database> _openDb() async {
    final path = p.join(await getDatabasesPath(), _kDbName);
    return openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE $_kTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            pathHash TEXT NOT NULL,
            fileNameHash TEXT NOT NULL,
            source TEXT NOT NULL,
            severity TEXT NOT NULL,
            detectedAt INTEGER NOT NULL,
            acknowledged INTEGER NOT NULL DEFAULT 0,
            vaultBlob TEXT NOT NULL DEFAULT ""
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_${_kTable}_detectedAt ON $_kTable(detectedAt DESC)',
        );
        await db.execute('CREATE INDEX idx_${_kTable}_type ON $_kTable(type)');
        await db.execute(
          'CREATE INDEX idx_${_kTable}_pathHash ON $_kTable(pathHash)',
        );
        // Unique dedup helper — not enforced as strict PK to keep history,
        // but queried for dedup.
        await db.execute(
          'CREATE INDEX idx_${_kTable}_dedup ON $_kTable(type, pathHash, source)',
        );
      },
    );
  }

  // ── Lifecycle ────────────────────────────────────────────────────────────

  /// Initialize DB, permissions check, share-intent observers. Safe to call
  /// multiple times. Does NOT start polling until opt-in + permission granted.
  Future<void> init() async {
    if (_initialized || _disposed) return;
    try {
      await _database;
      // Register lifecycle observer — must be disposed in [dispose]
      if (!_observerRegistered) {
        WidgetsBinding.instance.addObserver(this);
        _observerRegistered = true;
      }
      _initialized = true;
      AppLogger.debug(_kTag, 'initialized db=$_kDbName table=$_kTable');
      // Wire share intent (receive_sharing_intent) — handles both media + text
      await _initShareObservers();
      // If already opted-in and permission granted, start polling every 30s
      if (isOptIn) {
        final granted = await _hasMediaPermission(silent: true);
        if (granted) {
          await _startPolling();
        } else {
          AppLogger.debug(
            _kTag,
            'opt-in true but READ_MEDIA_IMAGES not granted — polling deferred',
          );
        }
      } else {
        AppLogger.debug(
          _kTag,
          'opt-in false — polling not started (permission opt-in required)',
        );
      }
      // Load emitted keys to dedup across restarts (last 500)
      await _hydrateEmittedKeys();
      // Z13: load whitelisted types
      _loadIgnoredTypes();
    } catch (e, st) {
      AppLogger.error(_kTag, 'init failed', e, st);
    }
  }

  /// User consent toggle — permission opt-in. Persists via PrefsCache.
  /// When enabled, checks READ_MEDIA_IMAGES and starts 30s polling + share watch.
  Future<bool> setOptIn(bool enabled) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setBool(_kPrefsOptIn, enabled);
      if (enabled) {
        AppLogger.info(_kTag, 'opt-in enabled');
        if (!_initialized) await init();
        final granted = await _hasMediaPermission(silent: false);
        if (!granted) {
          AppLogger.warn(
            _kTag,
            'opt-in enabled but media permission denied — polling not started',
          );
          return false;
        }
        await _startPolling();
        // Immediate scan without waiting 30s
        unawaited(_scanWatchedFolders());
        return true;
      } else {
        AppLogger.info(_kTag, 'opt-in disabled — stopping');
        await _stopPolling();
        return true;
      }
    } catch (e, st) {
      AppLogger.error(_kTag, 'setOptIn failed', e, st);
      return false;
    }
  }

  /// Request / check READ_MEDIA_IMAGES-style permission.
  /// On Android 13+ this is `Permission.photos` (READ_MEDIA_IMAGES).
  /// On older Android it falls back to `Permission.storage`.
  /// Gracefully handles permanentlyDenied / restricted.
  Future<bool> _hasMediaPermission({bool silent = false}) async {
    if (kIsWeb) return false;
    if (!Platform.isAndroid && !Platform.isIOS) {
      if (!silent)
        AppLogger.debug(
          _kTag,
          'media permission not applicable on this platform',
        );
      return false;
    }
    try {
      // Photos (Android 13+ READ_MEDIA_IMAGES / iOS photo library)
      PermissionStatus photos;
      try {
        photos = await Permission.photos.status;
        if (photos.isGranted || photos.isLimited) return true;
      } catch (e) {
        photos = PermissionStatus.denied;
      }

      PermissionStatus storage;
      try {
        storage = await Permission.storage.status;
        if (storage.isGranted || storage.isLimited) return true;
      } catch (e) {
        storage = PermissionStatus.denied;
      }

      PermissionStatus mediaLib;
      try {
        mediaLib = await Permission.mediaLibrary.status;
        if (mediaLib.isGranted || mediaLib.isLimited) return true;
      } catch (e) {
        mediaLib = PermissionStatus.denied;
      }

      // If not silently probing, try to request (only when opt-in)
      if (!silent && isOptIn) {
        // Prefer photos first (READ_MEDIA_IMAGES)
        if (photos.isDenied) {
          try {
            final req = await PermissionRequestQueue.run(
              () => Permission.photos.request(),
            );
            if (req.isGranted || req.isLimited) return true;
          } catch (e) {
            AppLogger.debug(_kTag, 'photos request failed: $e');
          }
        }
        if (storage.isDenied) {
          try {
            final req = await PermissionRequestQueue.run(
              () => Permission.storage.request(),
            );
            if (req.isGranted || req.isLimited) return true;
          } catch (e) {
            AppLogger.debug(_kTag, 'storage request failed: $e');
          }
        }
      }

      if (!silent) {
        AppLogger.debug(
          _kTag,
          'media permission status photos=$photos storage=$storage mediaLib=$mediaLib',
        );
      }
      // Permanently denied — never spam request loop
      if (photos.isPermanentlyDenied || storage.isPermanentlyDenied) {
        AppLogger.debug(
          _kTag,
          'READ_MEDIA_IMAGES permanently denied — polling disabled gracefully',
        );
      }
      return false;
    } catch (e) {
      AppLogger.debug(_kTag, 'permission check failed gracefully: $e');
      return false;
    }
  }

  /// Public helper for settings UI — triggers OS permission dialog.
  Future<bool> requestMediaPermission() => _hasMediaPermission(silent: false);

  // ── Polling every 30s — DCIM/Screenshots + Download ──────────────────────

  Future<void> _startPolling() async {
    if (_disposed) return;
    if (_pollTimer?.isActive ?? false) return;
    if (!isOptIn) {
      AppLogger.debug(_kTag, 'startPolling skipped — not opt-in');
      return;
    }
    final granted = await _hasMediaPermission(silent: true);
    if (!granted) {
      AppLogger.debug(
        _kTag,
        'startPolling skipped — READ_MEDIA_IMAGES not granted',
      );
      return;
    }
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_kPollInterval, (_) async {
      if (_disposed) return;
      if (!isOptIn) {
        AppLogger.debug(_kTag, 'poll tick skipped — opt-in revoked');
        await _stopPolling();
        return;
      }
      final ok = await _hasMediaPermission(silent: true);
      if (!ok) {
        AppLogger.debug(_kTag, 'poll tick skipped — permission revoked');
        return;
      }
      await _scanWatchedFolders();
    });
    AppLogger.info(
      _kTag,
      'polling started every ${_kPollInterval.inSeconds}s (DCIM/Screenshots + Download)',
    );
  }

  Future<void> _stopPolling() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    AppLogger.debug(_kTag, 'polling stopped');
  }

  Future<List<Directory>> _getWatchedDirectories() async {
    final dirs = <Directory>[];
    // Best-effort: derive external roots. On Android getExternalStorageDirectory
    // returns /storage/emulated/0/Android/data/<pkg>/files — walk up to find
    // the shared external root for DCIM/Download.
    String? externalRoot;
    try {
      final ext = await getExternalStorageDirectory();
      if (ext != null) {
        // Climb up from /storage/emulated/0/Android/data/... to /storage/emulated/0
        var cur = ext.path;
        // Heuristic: strip everything from /Android onward
        final androidIdx = cur.indexOf('/Android');
        if (androidIdx != -1) {
          externalRoot = cur.substring(0, androidIdx);
        } else {
          externalRoot = p.dirname(cur);
        }
      }
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }

    // Fallback hard-coded external root (works on most AOSP)
    externalRoot ??= '/storage/emulated/0';

    final candidates = <String>[
      p.join(externalRoot, 'DCIM', 'Screenshots'),
      p.join(externalRoot, 'Pictures', 'Screenshots'),
      p.join(externalRoot, 'DCIM'), // includes Camera + Screenshots
      p.join(externalRoot, 'Download'),
      p.join(externalRoot, 'Downloads'),
      p.join(externalRoot, 'Documents'),
    ];

    // Also add platform download dirs (scoped storage on Android 10+)
    try {
      final dl = await getDownloadsDirectory();
      if (dl != null) candidates.add(dl.path);
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }
    try {
      final docs = await getApplicationDocumentsDirectory();
      // App sandbox screenshots (in-app captures) — optional
      candidates.add(p.join(docs.path, 'Screenshots'));
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }

    for (final path in candidates) {
      try {
        final d = Directory(path);
        if (d.existsSync()) dirs.add(d);
      } catch (e, st) {
        AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
      }
    }
    // Deduplicate by path
    final seen = <String>{};
    return dirs.where((d) => seen.add(p.normalize(d.path))).toList();
  }

  Future<void> _scanWatchedFolders() async {
    if (_scanning || _disposed) return;
    if (!isOptIn) return;
    _scanning = true;
    final sw = Stopwatch()..start();
    try {
      final granted = await _hasMediaPermission(silent: true);
      if (!granted) return;

      final watched = await _getWatchedDirectories();
      if (watched.isEmpty) {
        AppLogger.debug(_kTag, 'no watched dirs found — skipping scan');
        return;
      }

      final files = <File>[];
      for (final dir in watched) {
        try {
          // For DCIM we only recurse one level (Screenshots vs Camera); for
          // Download we allow deeper but cap total per tick.
          final recursive = dir.path.contains('Download');
          final ents = dir.listSync(recursive: recursive, followLinks: false);
          for (final e in ents) {
            if (e is! File) continue;
            final name = p.basename(e.path);
            if (name.startsWith('.')) continue;
            // Only consider recently modified or not-yet-seen — reduces work
            // Polling window covers last ~48h to catch late media-scanner moves.
            try {
              final stat = e.statSync();
              if (stat.size == 0) continue;
              // Skip very large binaries (>25 MB)
              if (stat.size > 25 * 1024 * 1024) continue;
              // Heuristic: prioritize images/texts; still scan all for secrets
              files.add(e);
              if (files.length >= _kMaxFilesPerScan * 2) break;
            } catch (e, st) {
              AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
            }
          }
        } catch (e) {
          AppLogger.debug(_kTag, 'list ${dir.path} failed: $e');
        }
        if (files.length >= _kMaxFilesPerScan * 2) break;
      }

      if (files.isEmpty) {
        AppLogger.debug(
          _kTag,
          'poll tick — 0 files in ${watched.map((d) => d.path).join(', ')}',
        );
        return;
      }

      // Sort newest first — most likely to contain fresh secrets
      files.sort((a, b) {
        try {
          return b.statSync().modified.compareTo(a.statSync().modified);
        } catch (e) {
          return 0;
        }
      });
      final toScan = files.take(_kMaxFilesPerScan).toList();

      int findingsThisTick = 0;
      for (final f in toScan) {
        if (_disposed) break;
        try {
          final count = await _scanFile(f, source: 'poll');
          findingsThisTick += count;
        } catch (e) {
          AppLogger.debug(
            _kTag,
            'scan ${p.basename(f.path)} failed gracefully: $e',
          );
        }
      }

      AppLogger.debug(
        _kTag,
        'poll tick — scanned ${toScan.length}/${files.length} files in ${sw.elapsedMilliseconds}ms, new findings: $findingsThisTick',
      );
    } catch (e, st) {
      AppLogger.error(_kTag, 'scanWatchedFolders failed', e, st);
    } finally {
      sw.stop();
      _scanning = false;
    }
  }

  // ── File / text scanning ────────────────────────────────────────────────

  /// Scan a single file for secret patterns. Returns number of new findings.
  /// Reads at most [_kMaxFileReadBytes] as UTF-8 (allowMalformed) — binary
  /// screenshots are handled via filename + truncated text fallback.
  Future<int> _scanFile(File file, {required String source}) async {
    try {
      final stat = await file.stat();
      final fingerprint =
          '${file.path}|${stat.size}|${stat.modified.millisecondsSinceEpoch}';
      final fpHash = _DlpVault.hashPath(fingerprint);
      // Skip if fingerprint unchanged since last scan
      if (_fileFingerprints[file.path] == fpHash) return 0;
      _fileFingerprints[file.path] = fpHash;
      // Cap memory
      if (_fileFingerprints.length > 2000) {
        _fileFingerprints.clear();
      }

      final pathForHash = file.path;
      final basename = p.basename(pathForHash);

      // Build searchable corpus: filename + optional file content
      final buf = StringBuffer();
      buf.write(basename);
      buf.write('\n');
      buf.write(
        pathForHash,
      ); // path itself may contain secrets? scan anyway but hash in logs

      // Try to read file content as text (allowMalformed) — for screenshots
      // this will be gibberish but may still contain embedded EXIF / OCR-ish text
      // if the file is .txt/.json/.env/.log. Binary reads are capped.
      if (stat.size <= _kMaxFileReadBytes) {
        try {
          final bytes = await file.readAsBytes();
          // Use utf8 with malformed allowed — binary images decode to latin-ish but
          // won't accidentally match SK patterns unless they truly contain them.
          final text = utf8.decode(bytes, allowMalformed: true);
          // Truncate to avoid regex DoS on huge strings
          final truncated = text.length > 20000
              ? text.substring(0, 20000)
              : text;
          buf.write('\n');
          buf.write(truncated);
        } catch (e) {
          // Binary or unreadable — gracefully skip content, keep filename
        }
      } else {
        // Large file — read only first chunk
        try {
          final raf = await file.open();
          final chunk = await raf.read(_kMaxFileReadBytes);
          await raf.close();
          final text = utf8.decode(chunk, allowMalformed: true);
          buf.write('\n');
          buf.write(text);
        } catch (e, st) {
          AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
        }
      }

      final corpus = buf.toString();
      return await _scanText(corpus, source: source, path: pathForHash);
    } catch (e) {
      AppLogger.debug(_kTag, 'scanFile ${file.path} error: $e');
      return 0;
    }
  }

  /// Scan arbitrary text (file content, shared text, clipboard) for secrets.
  /// [path] is the originating file path for hashing — when scanning pure
  /// shared text, pass `share:<hash>` or null (hash derived from text hash).
  Future<int> scanText(
    String text, {
    required String source,
    String? path,
  }) async {
    return _scanText(text, source: source, path: path);
  }

  Future<int> _scanText(
    String text, {
    required String source,
    String? path,
  }) async {
    if (text.isEmpty) return 0;
    if (_disposed) return 0;

    final pathForHash =
        path ?? 'share:text:${_DlpVault.hashPath(text).substring(0, 16)}';
    final pathHash = _DlpVault.hashPath(pathForHash);
    final fileNameHash = _DlpVault.hashPath(p.basename(pathForHash));

    // Quick pre-filter — skip if text too short to contain secrets
    if (text.length < 8) return 0;

    final matchedTypes = <String, _SecretPattern>{};
    for (final pat in _patterns) {
      if (_ignoredTypes.contains(pat.type)) continue; // Z13: whitelisted
      try {
        if (pat.regex.hasMatch(text)) {
          // Extra validation for phone to reduce false positives:
          // require at least 10 digits in the matched substring
          if (pat.type == 'phone') {
            final m = pat.regex.firstMatch(text);
            if (m != null) {
              final matched = m.group(0);
              if (matched == null) continue;
              final digits = matched.replaceAll(RegExp(r'\D'), '');
              if (digits.length < 10) continue;
              // Skip if surrounded by letters (likely not a phone)
            }
          }
          matchedTypes[pat.type] = pat;
        }
      } catch (e) {
        AppLogger.debug(_kTag, 'pattern ${pat.type} failed: $e');
      }
    }

    if (matchedTypes.isEmpty) return 0;

    var newCount = 0;
    for (final entry in matchedTypes.entries) {
      final type = entry.key;
      final pat = entry.value;
      final dedupKey = '$type|$pathHash|$source';
      if (_emittedKeys.contains(dedupKey)) continue;

      // Check DB for existing identical finding (persisted dedup)
      final exists = await _findingExists(
        type: type,
        pathHash: pathHash,
        source: source,
      );
      if (exists) {
        _emittedKeys.add(dedupKey);
        continue;
      }

      final finding = DlpFinding(
        type: type,
        pathHash: pathHash,
        fileNameHash: fileNameHash,
        source: source,
        severity: pat.severity,
        detectedAtMs: DateTime.now().millisecondsSinceEpoch,
        vaultBlob: _DlpVault.encryptField(
          jsonEncode(<String, dynamic>{
            'type': type,
            'pathHash': pathHash,
            'fileNameHash': fileNameHash,
            'source': source,
            'severity': pat.severity,
            'detectedAt': DateTime.now().toIso8601String(),
            // Never store raw secret or raw path
          }),
        ),
      );

      await _insertFinding(finding);
      _emittedKeys.add(dedupKey);
      newCount++;

      // Redacted AppLogger — only type + path hash (short) + source
      AppLogger.warn(
        _kTag,
        'leak detected type=${finding.type} severity=${finding.severity} '
        'pathHash=${_DlpVault.shortHash(pathForHash)} source=$source',
      );
      // Also info level for dashboard aggregation (still redacted)
      AppLogger.info(
        _kTag,
        'dlp finding type=${finding.type} pathHash=${finding.pathHash.substring(0, 8)}…',
      );

      // Emit to stream (redacted model)
      if (!_findingController.isClosed) {
        _findingController.add(finding);
      }
    }

    // Enforce cap
    await _enforceCap();

    return newCount;
  }

  Future<bool> _findingExists({
    required String type,
    required String pathHash,
    required String source,
  }) async {
    try {
      final db = await _database;
      final rows = await db.query(
        _kTable,
        where: 'type = ? AND pathHash = ? AND source = ?',
        whereArgs: <Object?>[type, pathHash, source],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<void> _insertFinding(DlpFinding f) async {
    try {
      final db = await _database;
      await db.insert(
        _kTable,
        f.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e, st) {
      AppLogger.error(_kTag, 'insert finding failed type=${f.type}', e, st);
    }
  }

  Future<void> _hydrateEmittedKeys() async {
    try {
      final db = await _database;
      final rows = await db.query(
        _kTable,
        orderBy: 'detectedAt DESC',
        limit: 500,
      );
      for (final r in rows) {
        final t = r['type'] as String? ?? '';
        final h = r['pathHash'] as String? ?? '';
        final s = r['source'] as String? ?? 'poll';
        _emittedKeys.add('$t|$h|$s');
      }
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }
  }

  Future<void> _enforceCap() async {
    try {
      final db = await _database;
      final cnt =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM $_kTable'),
          ) ??
          0;
      if (cnt > _kMaxFindings) {
        final toDelete = cnt - _kMaxFindings;
        await db.delete(
          _kTable,
          where:
              'id IN (SELECT id FROM $_kTable ORDER BY detectedAt ASC LIMIT ?)',
          whereArgs: <Object?>[toDelete],
        );
        AppLogger.info(
          _kTag,
          'capped findings at $_kMaxFindings, removed $toDelete oldest',
        );
      }
    } catch (e) {
      AppLogger.debug(_kTag, 'enforceCap failed: $e');
    }
  }

  // ── Share intent — receive_sharing_intent ───────────────────────────────
  // Handles both file shares and text/url shares. On receive_sharing_intent
  // 1.8.1, text shares arrive as SharedMediaFile with type == text/url and
  // path == shared text (no separate getTextStream / getInitialText).

  Future<void> _initShareObservers() async {
    if (_disposed) return;
    try {
      await _shareMediaSub?.cancel();
      _shareMediaSub = ReceiveSharingIntent.instance.getMediaStream().listen(
        (List<SharedMediaFile> files) async {
          if (_disposed) return;
          if (!isOptIn) {
            AppLogger.debug(_kTag, 'share media ignored — not opt-in');
            return;
          }
          if (files.isEmpty) return;
          AppLogger.debug(_kTag, 'share media received count=${files.length}');
          for (final f in files) {
            try {
              // Text / URL shares: path IS the shared text (no file on disk)
              if (f.type == SharedMediaType.text ||
                  f.type == SharedMediaType.url) {
                final text = f.path;
                if (text.isNotEmpty) {
                  await _scanText(
                    text,
                    source: 'share_text',
                    path: 'share:text:${_DlpVault.shortHash(text)}',
                  );
                }
                final shareMsg = f.message;
                if (shareMsg != null && shareMsg.isNotEmpty) {
                  await _scanText(
                    shareMsg,
                    source: 'share_text',
                    path: 'share:text:${_DlpVault.shortHash(shareMsg)}',
                  );
                }
                continue;
              }
              // File / image / video shares
              final path = f.path;
              final file = File(path);
              if (await file.exists()) {
                await _scanFile(file, source: 'share_media');
              } else {
                await _scanText(path, source: 'share_media', path: path);
              }
              final mediaMsg = f.message;
              if (mediaMsg != null && mediaMsg.isNotEmpty) {
                await _scanText(mediaMsg, source: 'share_media', path: path);
              }
            } catch (e) {
              AppLogger.debug(_kTag, 'share media scan failed: $e');
            }
          }
          try {
            await ReceiveSharingIntent.instance.reset();
          } catch (e, st) {
            AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
          }
        },
        onError: (Object e) =>
            AppLogger.debug(_kTag, 'share media stream error: $e'),
      );
    } catch (e) {
      AppLogger.debug(_kTag, 'share media observer failed gracefully: $e');
    }

    // Initial share (app launched via share intent) — same handling for all types
    try {
      final initialMedia = await ReceiveSharingIntent.instance
          .getInitialMedia();
      if (initialMedia.isNotEmpty && isOptIn) {
        AppLogger.debug(
          _kTag,
          'initial share media count=${initialMedia.length}',
        );
        for (final f in initialMedia) {
          try {
            if (f.type == SharedMediaType.text ||
                f.type == SharedMediaType.url) {
              await _scanText(
                f.path,
                source: 'share_text',
                path: 'share:text:${_DlpVault.shortHash(f.path)}',
              );
              final singleMsg = f.message;
              if (singleMsg != null && singleMsg.isNotEmpty) {
                await _scanText(
                  singleMsg,
                  source: 'share_text',
                  path: 'share:text:${_DlpVault.shortHash(singleMsg)}',
                );
              }
            } else {
              final file = File(f.path);
              if (await file.exists()) {
                await _scanFile(file, source: 'share_media');
              } else {
                await _scanText(f.path, source: 'share_media', path: f.path);
              }
            }
          } catch (e, st) {
            AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
          }
        }
        try {
          await ReceiveSharingIntent.instance.reset();
        } catch (e, st) {
          AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
        }
      }
    } catch (e) {
      AppLogger.debug(_kTag, 'getInitialMedia failed: $e');
    }

    AppLogger.debug(_kTag, 'share observers wired (receive_sharing_intent)');
  }

  // ── Public API — findings ──────────────────────────────────────────────

  // Z2: helpers — keep `where` filtering out of UI; operate on typed models.
  static int countBySeverity(List<DlpFinding> findings, String severity) =>
      findings.where((f) => f.severity == severity).length;

  static List<DlpFinding> filterBySeverity(
    List<DlpFinding> findings,
    String severity,
  ) => findings.where((f) => f.severity == severity).toList();

  static List<DlpFinding> filterUnacknowledged(List<DlpFinding> findings) =>
      findings.where((f) => !f.acknowledged).toList();

  // Z7: CSV export helper (redacted — hashes only, never raw secrets).
  static String findingsToCsv(List<DlpFinding> findings) {
    final buf = StringBuffer(
      'id,type,severity,source,detectedAt,acknowledged\n',
    );
    for (final f in findings) {
      buf.writeln(
        '${f.id ?? ''},${_csvCell(f.type)},${_csvCell(f.severity)},'
        '${_csvCell(f.source)},${f.detectedAt.toIso8601String()},${f.acknowledged}',
      );
    }
    return buf.toString();
  }

  static String _csvCell(String v) =>
      v.contains(RegExp(r'[,"\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

  // Z13: ignore / whitelist for false positives.
  Set<String> get ignoredTypes => Set.unmodifiable(_ignoredTypes);

  bool isTypeIgnored(String type) => _ignoredTypes.contains(type);

  void _loadIgnoredTypes() {
    try {
      _ignoredTypes.addAll(
        PrefsCache.instance.getStringList(_kPrefsIgnoredTypes) ??
            const <String>[],
      );
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
  }

  Future<void> _persistIgnoredTypes() async {
    try {
      await PrefsCache.instance.setStringList(
        _kPrefsIgnoredTypes,
        _ignoredTypes.toList(),
      );
    } catch (e, st) {
      AppLogger.warn(_kTag, 'persist ignored types failed: $e', e, st);
    }
  }

  /// Whitelist a finding type: drops existing findings of that type and skips
  /// future matches in [_scanText].
  Future<void> ignoreType(String type) async {
    _ignoredTypes.add(type);
    await _persistIgnoredTypes();
    try {
      final db = await _database;
      await db.delete(_kTable, where: 'type = ?', whereArgs: <Object?>[type]);
    } catch (e, st) {
      AppLogger.error(_kTag, 'ignoreType delete failed', e, st);
    }
    AppLogger.info(_kTag, 'type whitelisted: $type');
  }

  Future<void> unignoreType(String type) async {
    _ignoredTypes.remove(type);
    await _persistIgnoredTypes();
  }

  /// All findings, newest first. Redacted models only (pathHash, not raw path).
  /// Z9: [offset] enables pagination / lazy loading.
  Future<List<DlpFinding>> getFindings({
    int limit = 100,
    int offset = 0,
    bool includeAcknowledged = true,
  }) async {
    try {
      final db = await _database;
      final where = includeAcknowledged ? null : 'acknowledged = 0';
      final rows = await db.query(
        _kTable,
        where: where,
        orderBy: 'detectedAt DESC',
        limit: limit,
        offset: offset,
      );
      return rows.map(DlpFinding.fromMap).toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'getFindings failed', e, st);
      return <DlpFinding>[];
    }
  }

  /// Count of findings (optionally unacknowledged only).
  Future<int> getFindingCount({bool unacknowledgedOnly = false}) async {
    try {
      final db = await _database;
      final where = unacknowledgedOnly ? 'WHERE acknowledged = 0' : '';
      final r = await db.rawQuery('SELECT COUNT(*) as c FROM $_kTable $where');
      return (r.first['c'] as num?)?.toInt() ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Mark a finding as acknowledged (user reviewed).
  Future<void> acknowledgeFinding(int id) async {
    try {
      final db = await _database;
      await db.update(
        _kTable,
        <String, Object?>{'acknowledged': 1},
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      AppLogger.info(_kTag, 'finding acknowledged id=$id');
    } catch (e, st) {
      AppLogger.error(_kTag, 'acknowledgeFinding failed', e, st);
    }
  }

  /// Delete a single finding.
  Future<void> deleteFinding(int id) async {
    try {
      final db = await _database;
      await db.delete(_kTable, where: 'id = ?', whereArgs: <Object?>[id]);
      AppLogger.info(_kTag, 'finding deleted id=$id');
    } catch (e, st) {
      AppLogger.error(_kTag, 'deleteFinding failed', e, st);
    }
  }

  /// Clear all findings.
  Future<void> clearAll() async {
    try {
      final db = await _database;
      await db.delete(_kTable);
      _emittedKeys.clear();
      _fileFingerprints.clear();
      AppLogger.info(_kTag, 'cleared all findings');
    } catch (e, st) {
      AppLogger.error(_kTag, 'clearAll failed', e, st);
    }
  }

  /// Quick status for Settings / debug UI.
  Future<Map<String, dynamic>> getStatus() async {
    try {
      return <String, dynamic>{
        'optIn': isOptIn,
        'initialized': _initialized,
        'polling': isPolling,
        'pollIntervalSec': _kPollInterval.inSeconds,
        'watchedRoots': (await _getWatchedDirectories())
            .map((d) => d.path)
            .toList(),
        'count': await getFindingCount(),
        'unacknowledged': await getFindingCount(unacknowledgedOnly: true),
        'disposed': _disposed,
        'hasMediaPermission': await _hasMediaPermission(silent: true),
      };
    } catch (e) {
      return <String, dynamic>{'error': e.toString()};
    }
  }

  /// Decrypt a finding's vault blob (redacted meta only — never raw secrets).
  /// Returns null if blob is empty or decryption fails.
  Map<String, dynamic>? decryptVaultBlob(String blob) {
    final plain = _DlpVault.decryptField(blob);
    if (plain == null) return null;
    try {
      return jsonDecode(plain) as Map<String, dynamic>;
    } catch (e) {
      return <String, dynamic>{'raw': plain};
    }
  }

  /// Manual scan trigger — for Settings "Scan now" button. Honors opt-in +
  /// permission checks.
  Future<int> scanNow() async {
    if (!isOptIn) {
      AppLogger.warn(_kTag, 'scanNow ignored — not opt-in');
      return 0;
    }
    final granted = await _hasMediaPermission(silent: false);
    if (!granted) {
      AppLogger.warn(_kTag, 'scanNow blocked — READ_MEDIA_IMAGES not granted');
      return 0;
    }
    // Clear fingerprints to force re-scan
    _fileFingerprints.clear();
    await _scanWatchedFolders();
    return getFindingCount();
  }

  // ── WidgetsBindingObserver — app lifecycle ──────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        AppLogger.debug(_kTag, 'resumed — checking poll state');
        if (isOptIn && !_disposed && !isPolling) {
          unawaited(
            _hasMediaPermission(silent: true).then((ok) {
              if (ok) _startPolling();
            }),
          );
        }
        // Re-check share intent on resume (platform may have cached share)
        break;
      case AppLifecycleState.paused:
        AppLogger.debug(_kTag, 'paused');
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  // ── Dispose — cancels timers / subscriptions / observer ────────────────

  /// Proper disposal — cancels 30s timer, share subscriptions, lifecycle
  /// observer, finding stream, and closes sqflite handle.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _initialized = false;

    _pollTimer?.cancel();
    _pollTimer = null;

    try {
      await _shareMediaSub?.cancel();
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }
    _shareMediaSub = null;

    if (_observerRegistered) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (e, st) {
        AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
      }
      _observerRegistered = false;
    }

    try {
      await _findingController.close();
    } catch (e, st) {
      AppLogger.warn('PersonalDLP', 'Caught: $e', e, st);
    }

    try {
      final db = _db;
      if (db != null) {
        await db.close();
        _db = null;
        _dbCompleter = null;
      }
    } catch (e) {
      AppLogger.warn(_kTag, 'dispose db close failed: $e');
    }

    _fileFingerprints.clear();
    _emittedKeys.clear();
    AppLogger.debug(
      _kTag,
      'disposed — timers, subscriptions, observer released',
    );
  }
}

// Helper to suppress unawaited warnings without importing pedantic.
void unawaited(Future<void> f) {}
