/// Pure-Dart binary format parsers for the asset pipeline.
///
/// Used by `tool/asset_manifest.dart` (run via `dart run`) and by unit tests
/// under `test/`. No Flutter imports, so it stays runnable on the plain
/// Dart VM.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Width/height of a raster image in intrinsic pixels.
class ImageDimensions {
  final int width;
  final int height;

  const ImageDimensions(this.width, this.height);

  int get longestSide => width > height ? width : height;

  @override
  String toString() => '${width}x$height';
}

/// Detected image container plus its intrinsic dimensions.
/// [dimensions] is null when the container is recognised but the header
/// could not be parsed (truncated file).
class ImageInfo {
  final String format;
  final ImageDimensions? dimensions;

  const ImageInfo(this.format, this.dimensions);
}

/// Parsed metadata for an OGG Vorbis stream.
class OggVorbisInfo {
  final int sampleRate;
  final int channels;
  final double durationSeconds;
  final int pages;

  const OggVorbisInfo({
    required this.sampleRate,
    required this.channels,
    required this.durationSeconds,
    required this.pages,
  });
}

/// One accidental-leak finding from the sensitive-content scan.
class SensitiveFinding {
  /// Relative asset path the finding belongs to.
  final String path;

  /// The matched token (lowercased).
  final String token;

  /// Byte offset inside the file, or -1 when the token is in the filename.
  final int offset;

  /// `true` for credential-grade tokens (must never ship), `false` for
  /// internal-process tokens (review before shipping).
  final bool credential;

  const SensitiveFinding(this.path, this.token, this.offset, this.credential);
}

/// SHA-256 of [file] as lowercase hex.
String sha256Hex(File file) =>
    sha256.convert(file.readAsBytesSync()).toString();

int _be16(Uint8List b, int o) => (b[o] << 8) | b[o + 1];

int _be32(Uint8List b, int o) =>
    (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

int _le16(Uint8List b, int o) => b[o] | (b[o + 1] << 8);

int _le24(Uint8List b, int o) => b[o] | (b[o + 1] << 8) | (b[o + 2] << 16);

int _le32(Uint8List b, int o) =>
    b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

int _le64(Uint8List b, int o) => _le32(b, o) | (_le32(b, o + 4) << 32);

String _ascii(Uint8List b, int start, int end) =>
    String.fromCharCodes(b.sublist(start, end));

/// PNG: 8-byte signature + IHDR chunk carrying width/height (big-endian).
ImageDimensions? pngDimensions(Uint8List b) {
  if (b.length < 24) return null;
  const sig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  for (var i = 0; i < 8; i++) {
    if (b[i] != sig[i]) return null;
  }
  if (_ascii(b, 12, 16) != 'IHDR') return null;
  return ImageDimensions(_be32(b, 16), _be32(b, 20));
}

/// GIF: "GIF87a"/"GIF89a" + logical screen descriptor (little-endian).
ImageDimensions? gifDimensions(Uint8List b) {
  if (b.length < 10) return null;
  if (_ascii(b, 0, 3) != 'GIF') return null;
  return ImageDimensions(_le16(b, 6), _le16(b, 8));
}

/// JPEG: scan SOF markers (C0-CF except DHT/JPG/DAC) for width/height.
ImageDimensions? jpegDimensions(Uint8List b) {
  if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
  var offset = 2;
  while (offset + 2 <= b.length) {
    if (b[offset] != 0xFF) {
      offset++;
      continue;
    }
    var markerPos = offset;
    while (markerPos < b.length && b[markerPos] == 0xFF) {
      markerPos++;
    }
    if (markerPos >= b.length) return null;
    final marker = b[markerPos];
    offset = markerPos + 1;
    if (marker == 0xD8 || marker == 0xD9) continue; // SOI / EOI
    if (marker >= 0xD0 && marker <= 0xD7) continue; // RSTn
    if (offset + 2 > b.length) return null;
    final segLen = _be16(b, offset);
    if (marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC) {
      if (offset + 7 > b.length) return null;
      return ImageDimensions(_be16(b, offset + 5), _be16(b, offset + 3));
    }
    if (segLen < 2) return null;
    offset += segLen;
  }
  return null;
}

/// WebP: RIFF container; VP8 / VP8L / VP8X chunk carries the canvas size.
ImageDimensions? webpDimensions(Uint8List b) {
  if (b.length < 30) return null;
  if (_ascii(b, 0, 4) != 'RIFF' || _ascii(b, 8, 12) != 'WEBP') return null;
  final type = _ascii(b, 12, 16);
  const data = 20;
  if (type == 'VP8 ') {
    if (b.length < data + 10) return null;
    return ImageDimensions(
      _le16(b, data + 6) & 0x3FFF,
      _le16(b, data + 8) & 0x3FFF,
    );
  }
  if (type == 'VP8L') {
    if (b.length < data + 5) return null;
    final bits = _le32(b, data + 1);
    return ImageDimensions((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1);
  }
  if (type == 'VP8X') {
    if (b.length < data + 10) return null;
    return ImageDimensions(_le24(b, data + 4) + 1, _le24(b, data + 7) + 1);
  }
  return null;
}

/// Detects the image format and intrinsic dimensions of [bytes].
/// Returns null when the bytes are not a recognised image container.
ImageInfo? imageInfo(Uint8List bytes) {
  if (bytes.length < 12) return null;
  final png = pngDimensions(bytes);
  if (png != null) return ImageInfo('png', png);
  final gif = gifDimensions(bytes);
  if (gif != null) return ImageInfo('gif', gif);
  final jpeg = jpegDimensions(bytes);
  if (jpeg != null) return ImageInfo('jpeg', jpeg);
  final webp = webpDimensions(bytes);
  if (webp != null) return ImageInfo('webp', webp);
  return null;
}

/// Parses the OGG container for the Vorbis identification header
/// (sample rate, channels) and the last granule position (duration).
///
/// The identification packet layout is:
///   0x01 | "vorbis"(6) | vorbis_version(4 LE) | channels(1) |
///   sample_rate(4 LE) | bitrate_max(4) | bitrate_nominal(4) |
///   bitrate_min(4) | blocksize(1) | framing(1)   → 30 bytes total
///
/// Returns null when [b] is not a parseable OGG stream — callers treat
/// that as an invalid asset, not a crash.
OggVorbisInfo? oggVorbisInfo(Uint8List b) {
  if (b.length < 27) return null;
  int? sampleRate;
  int? channels;
  var lastGranule = -1;
  var pages = 0;
  var offset = 0;
  while (offset + 27 <= b.length) {
    if (b[offset] != 0x4F ||
        b[offset + 1] != 0x67 ||
        b[offset + 2] != 0x67 ||
        b[offset + 3] != 0x53) {
      break; // 'OggS'
    }
    final granule = _le64(b, offset + 6);
    if (granule >= 0) lastGranule = granule;
    final segCount = b[offset + 26];
    final tableStart = offset + 27;
    if (segCount == 0 || tableStart + segCount > b.length) break;

    // The identification header is the first complete packet whose type byte
    // is 0x01 and whose payload starts with "vorbis". It is normally on page
    // 0, but scan a few pages so streams whose first page is a BOS-less
    // comment page still resolve.
    final firstPacket = _firstPacket(b, tableStart, segCount);
    if (firstPacket != null &&
        firstPacket.length >= 16 &&
        firstPacket[0] == 0x01 &&
        _ascii(firstPacket, 1, 7) == 'vorbis') {
      channels = firstPacket[11];
      sampleRate = _le32(firstPacket, 12);
    }

    var payloadLen = 0;
    for (var i = 0; i < segCount; i++) {
      payloadLen += b[tableStart + i];
    }
    offset = tableStart + segCount + payloadLen;
    pages++;
  }
  if (sampleRate == null || sampleRate <= 0 || channels == null) return null;
  final duration = lastGranule >= 0 ? lastGranule / sampleRate : 0.0;
  return OggVorbisInfo(
    sampleRate: sampleRate,
    channels: channels,
    durationSeconds: duration,
    pages: pages,
  );
}

/// Reassembles the first packet of an OGG page. A packet ends at the first
/// lacing value < 255; returns null when the page does not complete a packet.
Uint8List? _firstPacket(Uint8List b, int tableStart, int segCount) {
  final out = <int>[];
  var cursor = tableStart + segCount;
  for (var i = 0; i < segCount; i++) {
    final lacing = b[tableStart + i];
    if (cursor + lacing > b.length) return null;
    out.addAll(b.sublist(cursor, cursor + lacing));
    cursor += lacing;
    if (lacing < 255) return Uint8List.fromList(out);
  }
  return null; // packet continues on the next page
}

/// Credential-grade tokens: never acceptable in a shipped asset.
const List<String> credentialTokens = <String>[
  'password',
  'passwd',
  'api_key',
  'apikey',
  'secret_key',
  'secretkey',
  'access_token',
  'private_key',
  'credential',
  'id_rsa',
  'begin private key',
  'begin rsa private key',
  'akia',
  'ghp_',
  'gho_',
  'xoxb-',
  'sk-ant',
  'sk-live',
];

/// Internal-process tokens: review before shipping (debug/draft leftovers).
const List<String> internalTokens = <String>[
  'debug',
  'draft',
  'todo',
  'fixme',
  'backup',
  'tmp_',
  '_tmp',
  'internal',
  'localhost',
];

/// Scans [bytes] (and optionally [fileName]) for accidental sensitive or
/// internal information. Scans printable-ASCII runs so binary entropy does
/// not produce false positives. Binary formats are excluded from the content
/// scan entirely — font/media tables routinely contain printable runs that
/// coincidentally embed token prefixes (e.g. `ghp_` inside a TTF).
const List<String> _binaryContentExtensions = <String>[
  '.ttf',
  '.otf',
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.gif',
  '.ico',
  '.ogg',
  '.oga',
  '.mp3',
  '.wav',
  '.flac',
  '.m4a',
  '.mp4',
  '.webm',
  '.onnx',
  '.moc3',
  '.zip',
  '.gz',
];

/// Whether [run] contains [token]. The bare word `credential` only counts
/// with a real assignment/quotation delimiter after it — three.js and friends
/// say `credentials:` (plural, fetch API) or prose "credential", neither of
/// which is a bundled secret.
bool _runContainsToken(String run, String token) {
  if (token != 'credential') return run.contains(token);
  var i = run.indexOf(token);
  while (i >= 0) {
    final end = i + token.length;
    final next = end < run.length ? run[end] : '';
    if (next == '=' || next == ':' || next == '"' || next == "'") return true;
    i = run.indexOf(token, end);
  }
  return false;
}

List<SensitiveFinding> scanSensitive(
  String path,
  Uint8List bytes, {
  String? fileName,
}) {
  final findings = <SensitiveFinding>[];
  final name = (fileName ?? path.split('/').last).toLowerCase();
  for (final token in <String>[...credentialTokens, ...internalTokens]) {
    if (name.contains(token)) {
      findings.add(
        SensitiveFinding(path, token, -1, credentialTokens.contains(token)),
      );
    }
  }
  if (_binaryContentExtensions.any(name.endsWith)) return findings;
  var runStart = -1;
  for (var i = 0; i <= bytes.length; i++) {
    final printable =
        i < bytes.length && (bytes[i] >= 0x20 && bytes[i] <= 0x7E);
    if (printable) {
      if (runStart < 0) runStart = i;
    } else if (runStart >= 0) {
      final run = String.fromCharCodes(
        bytes.sublist(runStart, i),
      ).toLowerCase();
      if (run.length >= 6) {
        for (final token in <String>[...credentialTokens, ...internalTokens]) {
          if (_runContainsToken(run, token)) {
            findings.add(
              SensitiveFinding(
                path,
                token,
                runStart,
                credentialTokens.contains(token),
              ),
            );
            break;
          }
        }
      }
      runStart = -1;
    }
  }
  return findings;
}

/// Repo-relative location of the reviewed sensitive-token allowlist.
const String sensitiveAllowlistRelPath = 'tool/asset_sensitive_allowlist.json';

/// Reviewed exceptions for `sensitive-internal` audit warnings.
///
/// An entry pairs an asset id (path under `assets/`) with an internal-process
/// token that a human has confirmed is intentional release content — e.g.
/// upstream three.js API names (`debug.checkShaderErrors`, `internalFormat`),
/// MToon shader debug pragmas, or the Lisette model's own morph names that
/// must stay in sync with its `.moc3` binary. These files are vendor or
/// prebuilt content: renaming tokens inside them would corrupt the library or
/// the model rather than remove anything sensitive.
///
/// Entries are honoured only with both a non-empty `reason` and
/// `"verified": true`, so a half-filled entry fails closed and the warning is
/// still reported. Credential-grade tokens are never covered here — `audit`
/// keeps those as hard errors regardless.
class SensitiveAllowlist {
  final Set<String> _covered;

  const SensitiveAllowlist._(this._covered);

  /// No reviewed entries — every `sensitive-internal` hit is reported.
  static const SensitiveAllowlist empty = SensitiveAllowlist._(<String>{});

  /// Parses the allowlist document. Malformed entries are skipped (fail-closed).
  factory SensitiveAllowlist.parse(String json) {
    final covered = <String>{};
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) {
        final entries = decoded['entries'];
        if (entries is List) {
          for (final e in entries) {
            if (e is! Map) continue;
            final path = (e['path'] as String? ?? '').toLowerCase();
            final token = (e['token'] as String? ?? '').toLowerCase();
            final reason = (e['reason'] as String? ?? '').trim();
            final verified = e['verified'] == true;
            if (path.isEmpty ||
                token.isEmpty ||
                reason.isEmpty ||
                !verified ||
                credentialTokens.contains(token)) {
              continue;
            }
            covered.add('$path\u0000$token');
          }
        }
      }
    } catch (_) {
      return SensitiveAllowlist.empty;
    }
    return SensitiveAllowlist._(covered);
  }

  /// Loads the allowlist from disk; a missing or unreadable file yields
  /// [empty] so the audit keeps reporting every hit.
  static SensitiveAllowlist load(File file) {
    try {
      if (!file.existsSync()) return SensitiveAllowlist.empty;
      return SensitiveAllowlist.parse(file.readAsStringSync());
    } catch (_) {
      return SensitiveAllowlist.empty;
    }
  }

  /// Whether the (asset id, token) pair was reviewed as safe to ship.
  bool covers(String path, String token) =>
      _covered.contains('${path.toLowerCase()}\u0000${token.toLowerCase()}');
}
