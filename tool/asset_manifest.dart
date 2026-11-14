/// ASSET-001..ASSET-012 — asset pipeline CLI.
///
///   dart run tool/asset_manifest.dart generate [out.json]
///   dart run tool/asset_manifest.dart audit [--json]
///
/// `generate` writes a machine-checkable manifest (identifiers, formats,
/// dimensions, audio metadata, SHA-256) for every file under `assets/`.
/// `audit` validates the asset tree: manifest freshness, missing /
/// duplicate / unreferenced assets, size budgets, audio encoding rules,
/// attribution coverage, and accidental sensitive content.
///
/// Exit code 0 = pass (warnings allowed), 1 = at least one error.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'asset_parsers.dart';

const String manifestRelPath = 'tool/asset_manifest.json';
const String budgetsRelPath = 'tool/asset_budgets.json';
const String attributionRelPath = 'assets/ATTRIBUTION.json';

/// One asset in the manifest.
class AssetRecord {
  final String id;
  final String kind;
  final String? format;
  final int bytes;
  final String sha256;
  final int? width;
  final int? height;
  final int? sampleRate;
  final int? channels;
  final double? durationSeconds;

  const AssetRecord({
    required this.id,
    required this.kind,
    required this.bytes,
    required this.sha256,
    this.format,
    this.width,
    this.height,
    this.sampleRate,
    this.channels,
    this.durationSeconds,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    if (format != null) 'format': format,
    'bytes': bytes,
    'sha256': sha256,
    if (width != null && height != null) ...{'width': width, 'height': height},
    if (sampleRate != null) ...{
      'sampleRate': sampleRate,
      'channels': channels,
      'durationSeconds': durationSeconds,
    },
  };

  static AssetRecord fromJson(Map<String, dynamic> json) => AssetRecord(
    id: json['id'] as String,
    kind: json['kind'] as String,
    bytes: json['bytes'] as int,
    sha256: json['sha256'] as String,
    format: json['format'] as String?,
    width: json['width'] as int?,
    height: json['height'] as int?,
    sampleRate: json['sampleRate'] as int?,
    channels: json['channels'] as int?,
    durationSeconds: (json['durationSeconds'] as num?)?.toDouble(),
  );
}

String _kindFor(String ext) {
  switch (ext) {
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'gif':
    case 'webp':
      return 'image';
    case 'ogg':
    case 'mp3':
    case 'wav':
      return 'audio';
    case 'onnx':
      return 'model';
    default:
      return 'data';
  }
}

/// Normalises a repo-relative asset path to the same id space the scanner
/// produces (relative to `assets/`, no leading slash, forward slashes).
///
/// Accepts all three spellings that appear in the repo:
///   `assets/img/x.jpg` (pubspec, code, attribution)
///   `sounds/x.ogg`     (Flutter asset key, as bundled)
///   `/img/x.jpg`       (legacy leading-slash form)
String toAssetKey(String path) {
  var p = path.replaceAll(r'\', '/').trim();
  if (p.startsWith('assets/')) p = p.substring('assets/'.length);
  p = p.replaceFirst(RegExp(r'^/+'), '');
  return p;
}

/// Whether [id] (relative to `assets/`) would actually be bundled given the
/// pubspec.yaml asset declarations.
///
/// Flutter's directory entries are **non-recursive**: a file ships only when
/// its exact path (`exactFiles`) or its *direct* parent directory
/// (`dirEntries`, keys keep the trailing slash, e.g. `sounds/`) is listed.
/// Listing `assets/sounds/` does NOT bundle `assets/sounds/ambient/rain.ogg`.
bool bundledByPubspec(
  String id,
  Set<String> exactFiles,
  Set<String> dirEntries,
) {
  if (exactFiles.contains(id)) return true;
  final slash = id.lastIndexOf('/');
  if (slash < 0) return dirEntries.contains(''); // `- assets/` root entry
  return dirEntries.contains(id.substring(0, slash + 1));
}

/// Recursively scans [assetsDir] and builds one [AssetRecord] per file.
/// `.gitkeep` placeholders are skipped. Ids are relative to [assetsDir].
List<AssetRecord> scanAssets(Directory assetsDir) {
  final records = <AssetRecord>[];
  for (final entity
      in assetsDir.listSync(recursive: true).toList()
        ..sort((a, b) => a.path.compareTo(b.path))) {
    if (entity is! File) continue;
    final id = entity.path
        .replaceFirst(assetsDir.path, '')
        .replaceFirst(RegExp(r'^[/\\]+'), '')
        .replaceAll(r'\', '/');
    final name = entity.uri.pathSegments.last;
    if (name == '.gitkeep') continue;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    final bytes = entity.readAsBytesSync();
    final record = AssetRecord(
      id: id,
      kind: _kindFor(ext),
      bytes: bytes.length,
      sha256: sha256Hex(entity),
    );
    records.add(_enrich(record, bytes));
  }
  return records;
}

AssetRecord _enrich(AssetRecord record, List<int> bytes) {
  final b = Uint8List.fromList(bytes);
  switch (record.kind) {
    case 'image':
      final info = imageInfo(b);
      if (info == null) return record;
      return AssetRecord(
        id: record.id,
        kind: record.kind,
        format: info.format,
        bytes: record.bytes,
        sha256: record.sha256,
        width: info.dimensions?.width,
        height: info.dimensions?.height,
      );
    case 'audio':
      if (record.id.endsWith('.ogg')) {
        final ogg = oggVorbisInfo(b);
        if (ogg != null) {
          return AssetRecord(
            id: record.id,
            kind: record.kind,
            format: 'ogg-vorbis',
            bytes: record.bytes,
            sha256: record.sha256,
            sampleRate: ogg.sampleRate,
            channels: ogg.channels,
            durationSeconds: ogg.durationSeconds,
          );
        }
      }
      return record;
    default:
      return record;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Manifest
// ─────────────────────────────────────────────────────────────────────────────

/// Writes [records] to [out] as deterministic JSON (sorted, no timestamps).
void writeManifest(List<AssetRecord> records, File out) {
  final sorted = [...records]..sort((a, b) => a.id.compareTo(b.id));
  final json = const JsonEncoder.withIndent(
    '  ',
  ).convert({'version': 1, 'assets': sorted.map((r) => r.toJson()).toList()});
  out.writeAsStringSync('$json\n');
}

List<AssetRecord>? loadManifest(File file) {
  if (!file.existsSync()) return null;
  try {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final assets = json['assets'] as List;
    return assets
        .map((e) => AssetRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } catch (_) {
    return null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// References
// ─────────────────────────────────────────────────────────────────────────────

final RegExp _refPattern = RegExp(
  r'(?:assets|sounds)/[A-Za-z0-9_\-./$]*[A-Za-z0-9_\-/$]',
);

final RegExp _literalPattern = RegExp(
  r'''(?:r)?('([^'\\\n]|\\.)*'|"([^"\\\n]|\\.)*")''',
);

/// `true` when `[start, end)` spans the entire body of a single-quoted or
/// double-quoted string literal on [line]. Used to distinguish a real asset
/// reference from the same characters appearing inside prose or a hint.
bool _isWholeLiteral(String line, int start, int end) {
  for (final m in _literalPattern.allMatches(line)) {
    final body = m.group(0)!;
    final prefix = body.startsWith('r') ? 1 : 0;
    final literalStart = m.start + prefix;
    final literalEnd = literalStart + body.length - prefix;
    if (literalStart + 1 > start || end > literalEnd - 1) continue;
    if (line.substring(start, end) ==
        line.substring(literalStart + 1, literalEnd - 1)) {
      return true;
    }
  }
  return false;
}

/// Replaces Dart line (`//`) and block (`/* */`) comments with spaces,
/// preserving line structure so reported line numbers stay accurate.
/// String literals are respected so `'http://x'` is not treated as a comment.
String stripDartComments(String source) {
  final out = StringBuffer();
  var i = 0;
  var quote = '';
  while (i < source.length) {
    final c = source[i];
    if (quote.isNotEmpty) {
      out.write(c);
      if (c == r'\' && i + 1 < source.length) {
        out.write(source[i + 1]);
        i += 2;
        continue;
      }
      if (c == quote) quote = '';
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
      out.write(c);
      i++;
      continue;
    }
    if (c == '/' && i + 1 < source.length) {
      final next = source[i + 1];
      if (next == '/') {
        while (i < source.length && source[i] != '\n') {
          out.write(' ');
          i++;
        }
        continue;
      }
      if (next == '*') {
        // Consume the opening `/*` here, then track nesting depth so a
        // comment only ends at its matching `*/` (depth 0 => loop exits).
        var depth = 1;
        out.write('  ');
        i += 2;
        while (i < source.length && depth > 0) {
          if (source.startsWith('/*', i)) {
            depth++;
            out.write('  ');
            i += 2;
          } else if (source.startsWith('*/', i)) {
            depth--;
            out.write('  ');
            i += 2;
          } else {
            out.write(source[i] == '\n' ? '\n' : ' ');
            i++;
          }
        }
        continue;
      }
    }
    out.write(c);
    i++;
  }
  return out.toString();
}

class WildcardRef {
  final String dir;
  final String? ext;
  const WildcardRef(this.dir, this.ext);

  bool matches(String id) {
    final suffix = ext;
    final prefix = dir.isEmpty ? '' : '$dir/';
    return id.startsWith(prefix) && (suffix == null || id.endsWith(suffix));
  }
}

class References {
  /// Concrete `assets/...` / `sounds/...` paths found in code.
  final Map<String, String> concrete = {}; // ref → first "file:line"

  /// Directory-level references with dynamic filenames (e.g. `sounds/$n.ogg`).
  final List<WildcardRef> wildcards = [];

  /// Asset directories declared in pubspec.yaml.
  final List<String> pubspecDirs = [];

  /// Known waifu folders under assets/img (used to expand `$waifuId`).
  List<String> waifuIds = [];
}

References collectReferences(Directory root) {
  final refs = References();
  final imgDir = Directory('${root.path}/assets/img');
  if (imgDir.existsSync()) {
    refs.waifuIds =
        imgDir
            .listSync()
            .whereType<Directory>()
            .map((d) => d.path.replaceAll(r'\', '/').split('/').last)
            .where((n) => n.isNotEmpty)
            .toList()
          ..sort();
  }

  final libDir = Directory('${root.path}/lib');
  if (libDir.existsSync()) {
    final entities = libDir.listSync(recursive: true).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final entity in entities) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final rel = entity.path.replaceFirst(root.path, '');
      final lines = stripDartComments(entity.readAsStringSync()).split('\n');
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        for (final m in _refPattern.allMatches(line)) {
          // Only a string literal whose entire body is the asset path counts
          // as a reference. Matches inside prose ("e.g. assets/img/x.jpg")
          // or UI placeholders would otherwise be reported as missing.
          if (!_isWholeLiteral(line, m.start, m.end)) continue;
          _expand(m.group(0)!, refs, '$rel:${i + 1}');
        }
      }
    }
  }

  final pubspec = File('${root.path}/pubspec.yaml');
  if (pubspec.existsSync()) {
    var inAssets = false;
    for (final line in pubspec.readAsLinesSync()) {
      final trimmed = line.trim();
      if (trimmed == 'assets:') {
        inAssets = true;
        continue;
      }
      if (inAssets) {
        if (trimmed.startsWith('- ')) {
          refs.pubspecDirs.add(trimmed.substring(2).trim());
        } else if (trimmed.isNotEmpty && !trimmed.startsWith('#')) {
          inAssets = false;
        }
      }
    }
  }
  return refs;
}

void _expand(String ref, References refs, String source) {
  if (!ref.contains(r'$')) {
    refs.concrete.putIfAbsent(ref, () => source);
    return;
  }
  final segments = ref.split('/');
  // assets/img/$waifuId/... → expand with every known waifu folder.
  if (segments.length >= 4 &&
      segments[0] == 'assets' &&
      segments[1] == 'img' &&
      segments[2].contains(r'$')) {
    for (final id in refs.waifuIds) {
      final expanded = [...segments]..[2] = id;
      refs.concrete.putIfAbsent(expanded.join('/'), () => source);
    }
    return;
  }
  // .../$name.ext → directory-level wildcard.
  final last = segments.last;
  if (last.contains(r'$')) {
    String? ext;
    final dot = last.lastIndexOf('.');
    if (dot > last.indexOf(r'$')) ext = last.substring(dot);
    // Wildcards are matched against asset ids that are already relative to
    // assets/ (e.g. `sounds/tap.ogg`), so drop a leading `assets/` — the
    // directory check below re-adds exactly one.
    var dir = segments.sublist(0, segments.length - 1).join('/');
    if (dir == 'assets') {
      dir = '';
    } else if (dir.startsWith('assets/')) {
      dir = dir.substring('assets/'.length);
    }
    refs.wildcards.add(WildcardRef(dir, ext));
  } else {
    refs.concrete.putIfAbsent(ref, () => source);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Findings
// ─────────────────────────────────────────────────────────────────────────────

class Finding {
  final String severity; // error | warning | info
  final String code;
  final String message;

  const Finding(this.severity, this.code, this.message);

  Map<String, dynamic> toJson() => {
    'severity': severity,
    'code': code,
    'message': message,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Budgets
// ─────────────────────────────────────────────────────────────────────────────

class Budgets {
  final int totalBytes;
  final Map<String, int> categoryMaxBytes;
  final Map<String, int> categoryMaxImageDimension;
  final List<int> allowedSampleRates;
  final int maxAudioDurationSeconds;

  const Budgets({
    required this.totalBytes,
    required this.categoryMaxBytes,
    required this.categoryMaxImageDimension,
    required this.allowedSampleRates,
    required this.maxAudioDurationSeconds,
  });

  static Budgets? load(File file) {
    if (!file.existsSync()) return null;
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final categories =
          (json['categories'] as Map<String, dynamic>?) ?? const {};
      final audio = (json['audio'] as Map<String, dynamic>?) ?? const {};
      final maxDimension = <String, int>{};
      final maxBytes = <String, int>{};
      for (final entry in categories.entries) {
        final spec = Map<String, dynamic>.from(entry.value as Map);
        maxBytes[entry.key] = spec['maxBytes'] as int;
        final dimension = spec['maxImageDimension'] as int? ?? 0;
        if (dimension > 0) maxDimension[entry.key] = dimension;
      }
      return Budgets(
        totalBytes: json['totalBytes'] as int,
        categoryMaxBytes: maxBytes,
        categoryMaxImageDimension: maxDimension,
        allowedSampleRates: ((audio['allowedSampleRates'] as List?) ?? const [])
            .map((e) => e as int)
            .toList(),
        maxAudioDurationSeconds:
            (audio['maxDurationSeconds'] as num?)?.toInt() ?? 600,
      );
    } catch (_) {
      return null;
    }
  }

  /// Bucket an asset id into its budget category.
  ///
  /// Ids are relative to `assets/`, so `sounds/tap.ogg` → `sounds/` and
  /// `img/rem/bg.jpg` → `img/`. A leading `assets/` prefix is tolerated.
  String categoryFor(String id) {
    final key = toAssetKey(id);
    final slash = key.indexOf('/');
    return slash < 0 ? key : key.substring(0, slash + 1);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Audit
// ─────────────────────────────────────────────────────────────────────────────

class AuditResult {
  final List<Finding> findings;
  final int assetCount;
  final int totalBytes;

  const AuditResult(this.findings, this.assetCount, this.totalBytes);

  int get errors => findings.where((f) => f.severity == 'error').length;
  int get warnings => findings.where((f) => f.severity == 'warning').length;
  int get infos => findings.where((f) => f.severity == 'info').length;
  bool get passed => errors == 0;
}

AuditResult audit(Directory root, {bool requireManifest = true}) {
  final findings = <Finding>[];
  final assetsDir = Directory('${root.path}/assets');
  if (!assetsDir.existsSync()) {
    return const AuditResult(
      [Finding('error', 'no-assets-dir', 'assets/ directory not found')],
      0,
      0,
    );
  }

  final records = scanAssets(assetsDir);
  final totalBytes = records.fold(0, (sum, r) => sum + r.bytes);
  final refs = collectReferences(root);
  final onDisk = records.toSet().map((r) => r.id).toSet();
  // Attribution / budget paths are repo-relative; keep both views available.
  String repoPath(String assetId) => 'assets/$assetId';

  // ── ASSET-001: manifest freshness ──────────────────────────────────────
  final manifestFile = File('${root.path}/$manifestRelPath');
  if (requireManifest) {
    final manifest = loadManifest(manifestFile);
    if (manifest == null) {
      findings.add(
        const Finding(
          'warning',
          'manifest-missing',
          'No manifest at $manifestRelPath — run `dart run tool/asset_manifest.dart generate`.',
        ),
      );
    } else {
      final known = manifest.toSet().map((r) => r.id).toSet();
      final current = onDisk;
      final stale = <String>[];
      for (final m in manifest) {
        final match = records.where((r) => r.id == m.id).firstOrNull;
        if (match == null ||
            match.bytes != m.bytes ||
            match.sha256 != m.sha256) {
          stale.add(m.id);
        }
      }
      for (final id in current.difference(known)) {
        stale.add('$id (new)');
      }
      if (stale.isNotEmpty) {
        findings.add(
          Finding(
            'error',
            'manifest-stale',
            'Manifest disagrees with assets/ (${stale.length} entry'
                '${stale.length == 1 ? '' : 'ies'}: ${stale.take(8).join(', ')}'
                '${stale.length > 8 ? ' …' : ''}). Re-run generate.',
          ),
        );
      }
    }
  }

  // ── ASSET-002: missing / duplicate / unreferenced ──────────────────────
  // References that are *expected* to be absent from the bundle. Each one
  // needs a reason so the list cannot quietly grow into a way to hide real
  // missing assets.
  const knownAbsent = <String, String>{
    'assets/.env':
        'Declared in SecretAudit._forbiddenAssets: must never be bundled.',
  };
  final declaredDirs = refs.pubspecDirs
      .map((d) => toAssetKey(d).replaceFirst(RegExp(r'/+$'), ''))
      .where((d) => d.isNotEmpty)
      .toSet();

  for (final entry in refs.concrete.entries) {
    // References to folders (e.g. `assets/models/lisette/`) must match the
    // trailing-slash-stripped pubspec dir set below.
    final key = toAssetKey(entry.key).replaceFirst(RegExp(r'/+$'), '');
    if (onDisk.contains(key)) continue;
    if (knownAbsent.containsKey(entry.key) ||
        knownAbsent.containsKey(key) ||
        knownAbsent.containsKey('assets/$key')) {
      continue;
    }
    // A reference to a folder declared in pubspec.yaml (e.g.
    // `assetFolder: 'assets/img/rem'`) is a directory reference, not a file.
    if (declaredDirs.contains(key)) continue;
    findings.add(
      Finding(
        'error',
        'missing',
        '${entry.key} does not exist (referenced in ${entry.value}).',
      ),
    );
  }
  for (final w in refs.wildcards) {
    final dir = Directory('${root.path}/assets/${w.dir}');
    if (!dir.existsSync()) {
      findings.add(
        Finding('error', 'missing', 'Directory ${w.dir}/ does not exist.'),
      );
      continue;
    }
    final any = records.any((r) => w.matches(r.id));
    if (!any) {
      findings.add(
        Finding(
          'warning',
          'empty-wildcard',
          'No asset under ${w.dir}/ matches the dynamic reference'
              '${w.ext == null ? '' : ' (ext ${w.ext})'}.',
        ),
      );
    }
  }
  final byHash = <String, List<String>>{};
  for (final r in records) {
    byHash.putIfAbsent(r.sha256, () => []).add(r.id);
  }
  for (final entry in byHash.entries) {
    if (entry.value.length > 1) {
      findings.add(
        Finding(
          'warning',
          'duplicate',
          'Identical bytes shipped twice: ${entry.value.join(' == ')}.',
        ),
      );
    }
  }
  for (final r in records) {
    if (r.id.endsWith('.md')) continue; // documentation assets
    if (r.id == 'ATTRIBUTION.json') continue; // the ledger itself
    final referenced =
        refs.concrete.containsKey(repoPath(r.id)) ||
        refs.concrete.containsKey(r.id) ||
        refs.wildcards.any((w) => w.matches(r.id));
    if (referenced) continue;
    final declared = refs.pubspecDirs.any((d) {
      final dir = toAssetKey(d).replaceFirst(RegExp(r'/+$'), '');
      return dir.isEmpty || r.id == dir || r.id.startsWith('$dir/');
    });
    if (declared) {
      findings.add(
        Finding(
          'warning',
          'declared-unreferenced',
          '${r.id} is declared in pubspec.yaml but no code references it.',
        ),
      );
    } else {
      findings.add(
        Finding(
          'error',
          'unreferenced',
          '${r.id} is not referenced by code and not declared in pubspec.yaml.',
        ),
      );
    }
  }

  // ── ASSET-012: every on-disk asset must be bundled ─────────────────────
  // ASSET-002 proves referenced files exist; this proves pubspec.yaml would
  // actually ship them. Flutter's folder entries are non-recursive, so
  // `assets/sounds/` does not bundle `assets/sounds/ambient/rain.ogg` —
  // without this check an asset can pass every other rule and still fail
  // at runtime with a load error.
  final bundledExact = <String>{};
  final bundledDirs = <String>{};
  for (final d in refs.pubspecDirs) {
    final norm = toAssetKey(d);
    if (norm.isEmpty) {
      bundledDirs.add(''); // `- assets/` covers top-level files
    } else if (norm.endsWith('/')) {
      bundledDirs.add(norm);
    } else {
      bundledExact.add(norm);
    }
  }
  for (final r in records) {
    if (r.id.endsWith('.md')) continue; // documentation assets
    if (r.id == 'ATTRIBUTION.json') continue; // the ledger itself
    if (knownAbsent.containsKey('assets/${r.id}') ||
        knownAbsent.containsKey(r.id)) {
      continue; // deliberately never bundled (e.g. assets/.env)
    }
    if (bundledByPubspec(r.id, bundledExact, bundledDirs)) continue;
    String? source;
    for (final e in refs.concrete.entries) {
      if (toAssetKey(e.key) == r.id) {
        source = e.value;
        break;
      }
    }
    final slash = r.id.lastIndexOf('/');
    final dirEntry = slash < 0
        ? 'assets/'
        : 'assets/${r.id.substring(0, slash + 1)}';
    findings.add(
      Finding(
        'error',
        'undeclared',
        'assets/${r.id} would not be bundled: add "$dirEntry" (or the file '
            'itself) to pubspec.yaml — Flutter directory entries are '
            'non-recursive.${source == null ? '' : ' (referenced at $source)'}',
      ),
    );
  }

  // ── ASSET-003 + ASSET-005: budgets, dimensions, audio rules ────────────
  final budgets = Budgets.load(File('${root.path}/$budgetsRelPath'));
  if (budgets == null) {
    findings.add(
      const Finding(
        'warning',
        'budgets-missing',
        'No $budgetsRelPath — size/audio budgets are not enforced.',
      ),
    );
  } else {
    if (totalBytes > budgets.totalBytes) {
      findings.add(
        Finding(
          'error',
          'budget-total',
          'Total asset size ${_mb(totalBytes)} exceeds the ${_mb(budgets.totalBytes)} install budget.',
        ),
      );
    }
    final perCategory = <String, int>{};
    for (final r in records) {
      final cat = budgets.categoryFor(r.id);
      perCategory[cat] = (perCategory[cat] ?? 0) + r.bytes;
    }
    for (final entry in budgets.categoryMaxBytes.entries) {
      final used = perCategory[entry.key] ?? 0;
      if (used > entry.value) {
        findings.add(
          Finding(
            'error',
            'budget-category',
            '${entry.key} uses ${_mb(used)} of the ${_mb(entry.value)} budget.',
          ),
        );
      }
    }
    for (final r in records) {
      if (r.kind != 'image' || r.width == null || r.height == null) continue;
      final max = budgets.categoryMaxImageDimension[budgets.categoryFor(r.id)];
      if (max == null) continue;
      final longest = r.width! > r.height! ? r.width! : r.height!;
      if (longest > max) {
        findings.add(
          Finding(
            'error',
            'image-oversized',
            '${r.id} is ${longest}px on its longest side; budget allows ${max}px. Re-encode with `bash optimise_assets.sh --apply`.',
          ),
        );
      }
    }
    for (final r in records) {
      if (r.kind != 'audio') continue;
      if (r.sampleRate == null) {
        findings.add(
          Finding(
            'error',
            'audio-unparseable',
            '${r.id} could not be parsed as a valid audio stream.',
          ),
        );
        continue;
      }
      if (!budgets.allowedSampleRates.contains(r.sampleRate)) {
        findings.add(
          Finding(
            'error',
            'audio-sample-rate',
            '${r.id} uses ${r.sampleRate} Hz; allowed: ${budgets.allowedSampleRates.join(', ')}.',
          ),
        );
      }
      final dur = r.durationSeconds ?? 0;
      if (dur > budgets.maxAudioDurationSeconds) {
        findings.add(
          Finding(
            'error',
            'audio-too-long',
            '${r.id} is ${dur.toStringAsFixed(1)}s; budget is ${budgets.maxAudioDurationSeconds}s.',
          ),
        );
      }
    }
  }

  // ── ASSET-006: attribution coverage ────────────────────────────────────
  final attributionFile = File('${root.path}/$attributionRelPath');
  if (!attributionFile.existsSync()) {
    findings.add(
      const Finding(
        'error',
        'attribution-missing-file',
        'No $attributionRelPath — every asset needs attribution and usage terms.',
      ),
    );
  } else {
    try {
      final json =
          jsonDecode(attributionFile.readAsStringSync())
              as Map<String, dynamic>;
      final entries = (json['entries'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final covered = <String>[];
      for (final e in entries) {
        final path = toAssetKey(e['path'] as String);
        covered.add(path);
        if (path.endsWith('/')) {
          final dir = Directory('${root.path}/assets/$path');
          if (!dir.existsSync()) {
            findings.add(
              Finding(
                'error',
                'attribution-dangling',
                'Attribution entry points at missing directory ${e['path']}.',
              ),
            );
          }
        } else if (!onDisk.contains(path)) {
          findings.add(
            Finding(
              'error',
              'attribution-dangling',
              'Attribution entry points at missing file ${e['path']}.',
            ),
          );
        }
        final license = (e['license'] as String? ?? '').toLowerCase();
        final verified = e['verified'] as bool? ?? false;
        if (!verified || license.contains('unknown')) {
          findings.add(
            Finding(
              'warning',
              'attribution-unverified',
              '${e['path']}: license "${e['license'] ?? 'unknown'}" is not verified — confirm usage rights before release.',
            ),
          );
        }
      }
      for (final r in records) {
        if (r.id.endsWith('.md')) continue; // docs
        if (r.id == 'ATTRIBUTION.json') continue; // this ledger itself
        final ok = covered.any(
          (c) => c.endsWith('/') ? r.id.startsWith(c) : r.id == c,
        );
        if (!ok) {
          findings.add(
            Finding(
              'error',
              'attribution-missing',
              '${repoPath(r.id)} has no entry in $attributionRelPath.',
            ),
          );
        }
      }
    } catch (e) {
      findings.add(
        Finding(
          'error',
          'attribution-invalid',
          'Could not parse $attributionRelPath: $e',
        ),
      );
    }
  }

  // ── ASSET-011: sensitive content in names and metadata ─────────────────
  // Reviewed vendor/prebuilt exceptions live in tool/asset_sensitive_allowlist.json
  // (see SensitiveAllowlist). Only `sensitive-internal` warnings can be
  // allowlisted; credential-grade tokens stay hard errors.
  final sensitiveAllowlist = SensitiveAllowlist.load(
    File('${root.path}/$sensitiveAllowlistRelPath'),
  );
  for (final r in records) {
    final file = File('${root.path}/assets/${r.id}');
    final findingsForFile = scanSensitive(r.id, file.readAsBytesSync());
    for (final f in findingsForFile) {
      if (f.credential) {
        findings.add(
          Finding(
            'error',
            'sensitive-credential',
            '${r.id} contains credential-grade token "${f.token}"${f.offset < 0 ? ' in the filename' : ' at byte ${f.offset}'}. Remove before shipping.',
          ),
        );
      } else if (sensitiveAllowlist.covers(r.id, f.token)) {
        continue; // reviewed: recorded in tool/asset_sensitive_allowlist.json
      } else {
        findings.add(
          Finding(
            'warning',
            'sensitive-internal',
            '${r.id} carries internal-process token "${f.token}"${f.offset < 0 ? ' in the filename' : ''} — verify it is intentional release content.',
          ),
        );
      }
    }
  }

  return AuditResult(findings, records.length, totalBytes);
}

String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

// ─────────────────────────────────────────────────────────────────────────────
// CLI
// ─────────────────────────────────────────────────────────────────────────────

void main(List<String> args) {
  final root = Directory.current;
  if (args.isEmpty || args.first == 'help') {
    _usage();
    exit(args.isEmpty ? 64 : 0);
  }
  switch (args.first) {
    case 'generate':
      final out = File(
        args.length > 1 ? args[1] : '${root.path}/$manifestRelPath',
      );
      final records = scanAssets(Directory('${root.path}/assets'));
      writeManifest(records, out);
      final total = records.fold(0, (s, r) => s + r.bytes);
      stdout.writeln(
        'Wrote ${out.path.replaceFirst('${root.path}/', '')} — ${records.length} assets, ${_mb(total)} total.',
      );
      for (final r in records.where(
        (r) => r.kind == 'audio' && r.sampleRate == null,
      )) {
        stdout.writeln('  NOTE: ${r.id} could not be parsed as audio.');
      }
    case 'audit':
      final asJson = args.contains('--json');
      final result = audit(root);
      if (asJson) {
        stdout.writeln(
          const JsonEncoder.withIndent('  ').convert({
            'assets': result.assetCount,
            'totalBytes': result.totalBytes,
            'errors': result.errors,
            'warnings': result.warnings,
            'findings': result.findings.map((f) => f.toJson()).toList(),
          }),
        );
      } else {
        stdout.writeln(
          'ASSET AUDIT — ${result.assetCount} assets, ${_mb(result.totalBytes)} total',
        );
        stdout.writeln('─' * 60);
        for (final f in result.findings) {
          final tag = switch (f.severity) {
            'error' => 'ERROR  ',
            'warning' => 'WARN   ',
            _ => 'INFO   ',
          };
          stdout.writeln('[$tag] ${f.code}: ${f.message}');
        }
        stdout.writeln('─' * 60);
        stdout.writeln(
          'Summary: ${result.errors} error(s), ${result.warnings} warning(s), ${result.infos} info — ${result.passed ? 'PASS' : 'FAIL'}',
        );
      }
      exit(result.passed ? 0 : 1);
    default:
      _usage();
      exit(64);
  }
}

void _usage() {
  stdout.writeln(
    'Usage:\n  dart run tool/asset_manifest.dart generate [out.json]\n  dart run tool/asset_manifest.dart audit [--json]',
  );
}
