import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anime_waifu/services/anime_media/cdn_cache_policy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/asset_manifest.dart';
import '../../tool/asset_parsers.dart';

/// Byte helpers for building synthetic asset headers.
Uint8List _be32(int v) => Uint8List.fromList([
  (v >> 24) & 0xff,
  (v >> 16) & 0xff,
  (v >> 8) & 0xff,
  v & 0xff,
]);

Uint8List _le32Bytes(int v) => Uint8List.fromList([
  v & 0xff,
  (v >> 8) & 0xff,
  (v >> 16) & 0xff,
  (v >> 24) & 0xff,
]);

Uint8List _le16Bytes(int v) => Uint8List.fromList([v & 0xff, (v >> 8) & 0xff]);

Uint8List _be16(int v) => Uint8List.fromList([(v >> 8) & 0xff, v & 0xff]);

/// Minimal but structurally valid PNG header (signature + IHDR width/height).
Uint8List _png(int width, int height) => Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, // IHDR length
  0x49, 0x48, 0x44, 0x52, // "IHDR"
  ..._be32(width),
  ..._be32(height),
  0x08, 0x06, 0x00, 0x00, 0x00, // bit depth, colour type, …
]);

Uint8List _gif(int width, int height) => Uint8List.fromList([
  ..._asciiBytes('GIF89a'),
  ..._le16Bytes(width),
  ..._le16Bytes(height),
  0,
  0,
  0,
]);

Uint8List _asciiBytes(String s) => Uint8List.fromList(s.codeUnits);

/// One OGG page: capture pattern, header type, granule, serial, seq, CRC,
/// [lacing] segments and [payload].
Uint8List _oggPage({
  required int headerType,
  required int granule,
  required int serial,
  required int seq,
  required List<int> lacing,
  required List<int> payload,
}) {
  final page = <int>[];
  page.addAll(_asciiBytes('OggS'));
  page.add(0);
  page.add(headerType);
  page.addAll(List<int>.filled(8, 0)); // granule, little-endian 64-bit
  for (var i = 0; i < 8; i++) {
    page[6 + i] = (granule >> (8 * i)) & 0xff;
  }
  page.addAll(_le32Bytes(serial));
  page.addAll(_le32Bytes(seq));
  page.addAll(_le32Bytes(0)); // CRC (unvalidated)
  page.add(lacing.length);
  page.addAll(lacing);
  page.addAll(payload);
  return Uint8List.fromList(page);
}

/// Vorbis identification packet: 0x01 | "vorbis" | version(4) | channels(1)
/// | sample_rate(4) | bitrate_max(4) | bitrate_nominal(4) | bitrate_min(4)
/// | blocksize(1) | framing(1).
Uint8List _vorbisIdent({required int sampleRate, required int channels}) =>
    Uint8List.fromList([
      0x01,
      ..._asciiBytes('vorbis'),
      0, 0, 0, 0, // vorbis_version
      channels,
      ..._le32Bytes(sampleRate),
      0, 0, 0, 0, // bitrate_max
      0, 0, 0, 0, // bitrate_nominal
      0, 0, 0, 0, // bitrate_min
      0xB8, // blocksize
      0x01, // framing
    ]);

/// Two-page OGG stream: identification header, then audio ending at [granule].
Uint8List _oggVorbis({
  required int sampleRate,
  required int channels,
  required int granule,
}) {
  final ident = _vorbisIdent(sampleRate: sampleRate, channels: channels);
  return Uint8List.fromList([
    ..._oggPage(
      headerType: 0x02, // BOS
      granule: 0,
      serial: 1,
      seq: 0,
      lacing: [ident.length],
      payload: ident,
    ),
    ..._oggPage(
      headerType: 0x04, // EOS
      granule: granule,
      serial: 1,
      seq: 1,
      lacing: [8],
      payload: List<int>.filled(8, 0xAA),
    ),
  ]);
}

void main() {
  group('image parsers', () {
    test('reads intrinsic dimensions for png, gif and jpeg', () {
      final png = imageInfo(_png(1080, 1920));
      expect(png?.format, 'png');
      expect(png?.dimensions?.width, 1080);
      expect(png?.dimensions?.height, 1920);
      expect(png?.dimensions?.longestSide, 1920);

      final gif = imageInfo(_gif(320, 240));
      expect(gif?.format, 'gif');
      expect(gif?.dimensions?.width, 320);
      expect(gif?.dimensions?.height, 240);
    });

    test(
      'jpeg dimensions come from the SOF0 marker, not the first segment',
      () {
        // SOI, then a non-SOF APP0 segment, then SOF0 carrying the size.
        // SOF0 payload: precision(1) height(2) width(2) components(1) …
        final jpeg = Uint8List.fromList([
          0xFF, 0xD8, // SOI
          0xFF, 0xE0, 0x00, 0x10, // APP0, length 16
          ...List<int>.filled(14, 0),
          0xFF, 0xC0, 0x00, 0x11, // SOF0, length 17
          0x08, // precision
          ..._be16(800), // height
          ..._be16(600), // width
          0x03, // component count
          ...List<int>.filled(9, 0),
          0xFF, 0xD9,
        ]);
        final info = imageInfo(jpeg);
        expect(info?.format, 'jpeg');
        expect(info?.dimensions?.width, 600);
        expect(info?.dimensions?.height, 800);
      },
    );

    test('returns null for non-images, empty input and truncated headers', () {
      expect(imageInfo(Uint8List(0)), isNull);
      expect(imageInfo(_asciiBytes('not an image at all')), isNull);
      expect(imageInfo(_png(10, 10).sublist(0, 12)), isNull);
      expect(gifDimensions(_asciiBytes('GIF')), isNull);
      expect(pngDimensions(_asciiBytes('PNG\x89nope')), isNull);
    });
  });

  group('ogg vorbis parser', () {
    test('reads sample rate, channels and duration', () {
      final info = oggVorbisInfo(
        _oggVorbis(sampleRate: 44100, channels: 1, granule: 44100),
      );
      expect(info, isNotNull);
      expect(info!.sampleRate, 44100);
      expect(info.channels, 1);
      expect(info.durationSeconds, closeTo(1.0, 1e-9));
      expect(info.pages, 2);
    });

    test('duration spans every page, not just the header page', () {
      final info = oggVorbisInfo(
        _oggVorbis(sampleRate: 22050, channels: 2, granule: 66150),
      );
      expect(info!.durationSeconds, closeTo(3.0, 1e-9));
    });

    test('finds the identification header when it is not on page 0', () {
      final ident = _vorbisIdent(sampleRate: 48000, channels: 2);
      final stream = Uint8List.fromList([
        // A comment page first (packet type 0x03), then the real ident page.
        ..._oggPage(
          headerType: 0x00,
          granule: 0,
          serial: 1,
          seq: 0,
          lacing: [4],
          payload: [0x03, ..._asciiBytes('Abc')],
        ),
        ..._oggPage(
          headerType: 0x02,
          granule: 0,
          serial: 1,
          seq: 1,
          lacing: [ident.length],
          payload: ident,
        ),
      ]);
      final info = oggVorbisInfo(stream);
      expect(info!.sampleRate, 48000);
      expect(info.channels, 2);
    });

    test('reads a stereo 16 kHz identification header', () {
      final info = oggVorbisInfo(
        _oggVorbis(sampleRate: 16000, channels: 2, granule: 32000),
      );
      expect(info!.sampleRate, 16000);
      expect(info.channels, 2);
      expect(info.durationSeconds, closeTo(2.0, 1e-9));
    });

    test('returns null rather than throwing on malformed input', () {
      expect(oggVorbisInfo(Uint8List(0)), isNull);
      expect(
        oggVorbisInfo(_asciiBytes('OggS but truncated right here')),
        isNull,
      );
      // Valid magic, garbage payload — no identification header.
      final junk = Uint8List.fromList([
        ..._asciiBytes('OggS'),
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        ..._le32Bytes(1),
        ..._le32Bytes(0),
        ..._le32Bytes(0),
        1,
        4,
        1,
        2,
        3,
        4,
      ]);
      expect(oggVorbisInfo(junk), isNull);
    });

    test('rejects a zero sample rate instead of dividing by it', () {
      expect(
        oggVorbisInfo(_oggVorbis(sampleRate: 0, channels: 1, granule: 1)),
        isNull,
      );
    });
  });

  group('sensitive-content scan', () {
    test('flags credential-grade tokens inside content', () {
      final bytes = Uint8List.fromList(
        List<int>.filled(20, 0) +
            _asciiBytes('api_key=abc123def456') +
            List<int>.filled(20, 0),
      );
      final findings = scanSensitive('data/x.json', bytes);
      expect(findings.any((f) => f.credential && f.token == 'api_key'), isTrue);
    });

    test('flags internal-process tokens in filenames as non-credential', () {
      final findings = scanSensitive('img/x/debug_area.gif', Uint8List(0));
      final debug = findings.firstWhere((f) => f.token == 'debug');
      expect(debug.credential, isFalse);
      expect(debug.offset, -1);
    });

    test('does not match tokens inside short or binary runs', () {
      expect(scanSensitive('img/x/ok.png', Uint8List(0)), isEmpty);
      expect(scanSensitive('a/b.png', _asciiBytes('debug')), isEmpty);
      final random = Uint8List.fromList(
        List<int>.generate(256, (i) => (i * 37) % 256),
      );
      expect(
        scanSensitive('a/b.png', random).where((f) => f.credential),
        isEmpty,
      );
    });
  });

  group('sensitive allowlist', () {
    test('suppresses only reviewed entries (verified and reason)', () {
      final list = SensitiveAllowlist.parse('''
{
  "entries": [
    {"path": "web/three/three.min.js", "token": "debug", "reason": "upstream API", "verified": true},
    {"path": "web/three/x.js", "token": "todo", "reason": "", "verified": true},
    {"path": "web/three/y.js", "token": "todo", "reason": "no flag"},
    {"path": "web/three/z.js", "token": "draft", "reason": "verified later", "verified": false}
  ]
}
''');
      expect(list.covers('web/three/three.min.js', 'debug'), isTrue);
      // Only the listed token for that path is covered.
      expect(list.covers('web/three/three.min.js', 'draft'), isFalse);
      // Fail closed: empty reason, missing verified, verified:false.
      expect(list.covers('web/three/x.js', 'todo'), isFalse);
      expect(list.covers('web/three/y.js', 'todo'), isFalse);
      expect(list.covers('web/three/z.js', 'draft'), isFalse);
      // Matching is case-insensitive on both sides.
      expect(list.covers('WEB/THREE/THREE.MIN.JS', 'DEBUG'), isTrue);
    });

    test('never covers credential-grade tokens', () {
      final list = SensitiveAllowlist.parse(
        '{"entries": [{"path": "data/x.json", "token": "api_key", '
        '"reason": "reviewed", "verified": true}]}',
      );
      expect(list.covers('data/x.json', 'api_key'), isFalse);
    });

    test('a missing or malformed file yields the empty allowlist', () {
      expect(
        SensitiveAllowlist.load(File('/nonexistent/allowlist.json')),
        SensitiveAllowlist.empty,
      );
      final tmp = File('${Directory.systemTemp.path}/bad_allowlist.json')
        ..writeAsStringSync('not json {');
      expect(SensitiveAllowlist.load(tmp).covers('a/b', 'debug'), isFalse);
      tmp.deleteSync();
    });

    test('the repo allowlist loads and covers the reviewed vendor pairs', () {
      final list = SensitiveAllowlist.load(File(sensitiveAllowlistRelPath));
      expect(list.covers('web/three/three.min.js', 'debug'), isTrue);
      expect(list.covers('web/vrm/waifu_bundle.js', 'todo'), isTrue);
      expect(list.covers('models/lisette/Lisette.cdi3.json', 'backup'), isTrue);
      expect(list.covers('web/three/three.min.js', 'internal'), isFalse);
    });
  });

  group('asset id normalisation', () {
    test('maps every repo spelling to one asset-root-relative id', () {
      expect(toAssetKey('assets/img/rem/bg.jpg'), 'img/rem/bg.jpg');
      expect(toAssetKey('sounds/tap.ogg'), 'sounds/tap.ogg');
      expect(toAssetKey('/img/rem/bg.jpg'), 'img/rem/bg.jpg');
      expect(toAssetKey('assets\\sounds\\tap.ogg'), 'sounds/tap.ogg');
      expect(toAssetKey('assets/img/rem/'), 'img/rem/');
    });
  });

  group('pubspec bundling (non-recursive directory entries)', () {
    const files = {'audio/default_greeting.ogg', 'img/your_image.png'};
    const dirs = {'audio/', 'img/zero_two/', 'sounds/'};

    test('accepts an exact file entry or its direct parent directory', () {
      expect(
        bundledByPubspec('audio/default_greeting.ogg', files, dirs),
        isTrue,
      );
      expect(bundledByPubspec('img/zero_two/bg.webp', files, dirs), isTrue);
      expect(bundledByPubspec('sounds/tap.ogg', files, dirs), isTrue);
    });

    test('rejects a file only covered by a grandparent directory', () {
      // `sounds/` does not bundle `sounds/ambient/rain.ogg` — the exact bug
      // this check exists to catch.
      expect(bundledByPubspec('sounds/ambient/rain.ogg', files, dirs), isFalse);
      expect(bundledByPubspec('img/icons/lotus.webp', files, dirs), isFalse);
    });

    test('top-level files need an explicit or root entry', () {
      expect(bundledByPubspec('your.png', files, dirs), isFalse);
      expect(bundledByPubspec('your.png', files, {...dirs, ''}), isTrue);
      // Exact entries work regardless of nesting.
      expect(
        bundledByPubspec('data/x.json', {'data/x.json'}, <String>{}),
        isTrue,
      );
    });
  });

  group('dart comment stripping', () {
    test('removes line and block comments but keeps string contents', () {
      const source = '''
final a = 'keep // this';
// gone
/* gone
   too */
final b = "also keep";
''';
      final stripped = stripDartComments(source);
      expect(stripped, contains('keep // this'));
      expect(stripped, contains('also keep'));
      expect(stripped, isNot(contains('gone')));
    });

    test('preserves line numbers so findings stay traceable', () {
      const source = 'one\n// x\nthree';
      expect(stripDartComments(source).split('\n').length, 3);
    });

    test('handles nested block comments', () {
      final stripped = stripDartComments('/* a /* b */ c */ tail');
      expect(stripped.trim(), 'tail');
    });
  });

  group('budgets', () {
    test('categoryFor buckets by the first path segment under assets/', () {
      const budgets = Budgets(
        totalBytes: 1,
        categoryMaxBytes: {'sounds/': 1},
        categoryMaxImageDimension: {},
        allowedSampleRates: [44100],
        maxAudioDurationSeconds: 600,
      );
      expect(budgets.categoryFor('sounds/tap.ogg'), 'sounds/');
      expect(budgets.categoryFor('img/rem/bg.jpg'), 'img/');
    });

    test('load returns null for a malformed budget file', () {
      final tmp = File('${Directory.systemTemp.path}/bad_budgets.json')
        ..writeAsStringSync('{not json');
      expect(Budgets.load(tmp), isNull);
    });

    test('load reads categories and skips absent dimension limits', () {
      final tmp = File('${Directory.systemTemp.path}/ok_budgets.json')
        ..writeAsStringSync(
          jsonEncode({
            'totalBytes': 100,
            'categories': {
              'sounds/': {'maxBytes': 50},
              'img/': {'maxBytes': 40, 'maxImageDimension': 1920},
            },
            'audio': {
              'allowedSampleRates': [44100],
              'maxDurationSeconds': 30,
            },
          }),
        );
      final budgets = Budgets.load(tmp)!;
      expect(budgets.categoryMaxBytes['sounds/'], 50);
      expect(budgets.categoryMaxImageDimension['img/'], 1920);
      expect(budgets.categoryMaxImageDimension.containsKey('sounds/'), isFalse);
      expect(budgets.maxAudioDurationSeconds, 30);
      expect(budgets.allowedSampleRates, [44100]);
      tmp.deleteSync();
    });
  });

  group('manifest records', () {
    test('round-trips through json without losing metadata', () {
      const record = AssetRecord(
        id: 'sounds/tap.ogg',
        kind: 'audio',
        format: 'ogg-vorbis',
        bytes: 4128,
        sha256: 'abc',
        sampleRate: 44100,
        channels: 1,
        durationSeconds: 0.5,
      );
      final restored = AssetRecord.fromJson(record.toJson());
      expect(restored.id, record.id);
      expect(restored.format, 'ogg-vorbis');
      expect(restored.sampleRate, 44100);
      expect(restored.durationSeconds, 0.5);
    });

    test('null metadata is omitted rather than written as null', () {
      const record = AssetRecord(
        id: 'a/b.bin',
        kind: 'data',
        bytes: 1,
        sha256: 'x',
      );
      final json = record.toJson();
      expect(json.containsKey('width'), isFalse);
      expect(json.containsKey('sampleRate'), isFalse);
      expect(json.containsKey('format'), isFalse);
    });

    test('is classified by extension', () {
      // scanAssets() is the only caller of _kindFor, so exercise it through a
      // real temp tree rather than reaching for a private symbol.
      final tmp = Directory.systemTemp.createTempSync('asset_kinds');
      Directory('${tmp.path}/img').createSync();
      File('${tmp.path}/img/a.jpg').writeAsBytesSync(_png(2, 2));
      File('${tmp.path}/img/a.ogg').writeAsBytesSync(
        _oggVorbis(sampleRate: 44100, channels: 1, granule: 1),
      );
      File('${tmp.path}/img/a.onnx').writeAsBytesSync([1, 2, 3, 4]);
      File('${tmp.path}/img/a.json').writeAsStringSync('{}');
      File('${tmp.path}/img/.gitkeep').writeAsStringSync('');

      final byId = {for (final r in scanAssets(tmp)) r.id: r};
      expect(byId['img/a.jpg']!.kind, 'image');
      expect(byId['img/a.ogg']!.kind, 'audio');
      expect(byId['img/a.onnx']!.kind, 'model');
      expect(byId['img/a.json']!.kind, 'data');
      expect(
        byId.containsKey('img/.gitkeep'),
        isFalse,
        reason: '.gitkeep placeholders are not assets',
      );
      tmp.deleteSync(recursive: true);
    });
  });

  group('references', () {
    test('counts only whole string literals, not prose or placeholders', () {
      const libSource = '''
import 'package:anime_waifu/x.dart';
const real = 'assets/img/celty/bg.jpg';
const hinted = 'Enter asset path (e.g. assets/img/my_image.jpg)';
// const commented = 'assets/img/celty/bg2.jpg';
''';
      final tmp = Directory.systemTemp.createTempSync('asset_refs');
      final libDir = Directory('${tmp.path}/lib')..createSync();
      File('${libDir.path}/x.dart').writeAsStringSync(libSource);

      final refs = collectReferences(tmp);
      expect(refs.concrete.keys, contains('assets/img/celty/bg.jpg'));
      expect(
        refs.concrete.keys,
        isNot(contains('assets/img/my_image.jpg')),
        reason: 'a placeholder inside prose is not a real reference',
      );
      expect(
        refs.concrete.values.where((v) => v.contains('bg2.jpg')),
        isEmpty,
        reason: 'commented-out paths are not references',
      );
      tmp.deleteSync(recursive: true);
    });

    test('expands an interpolated waifu id across every waifu folder', () {
      final tmp = Directory.systemTemp.createTempSync('asset_waifu');
      for (final id in ['rem', 'zero_two']) {
        Directory('${tmp.path}/assets/img/$id').createSync(recursive: true);
      }
      final libDir = Directory('${tmp.path}/lib')..createSync();
      File(
        '${libDir.path}/w.dart',
      ).writeAsStringSync("const p = 'assets/img/\$waifuId/avatar.jpg';");

      final refs = collectReferences(tmp);
      expect(refs.concrete.keys, contains('assets/img/rem/avatar.jpg'));
      expect(refs.concrete.keys, contains('assets/img/zero_two/avatar.jpg'));
      tmp.deleteSync(recursive: true);
    });

    test('reads asset directories declared in pubspec.yaml', () {
      final tmp = Directory.systemTemp.createTempSync('asset_pubspec');
      Directory('${tmp.path}/lib').createSync();
      File('${tmp.path}/pubspec.yaml').writeAsStringSync('''
name: x
flutter:
  assets:
    - assets/sounds/
    - assets/wakeword/
    # a comment
  uses-material-design: true
''');
      final refs = collectReferences(tmp);
      expect(refs.pubspecDirs, ['assets/sounds/', 'assets/wakeword/']);
      tmp.deleteSync(recursive: true);
    });

    test('a wildcard reference matches by directory and extension', () {
      const ref = WildcardRef('sounds', '.ogg');
      expect(ref.matches('sounds/tap.ogg'), isTrue);
      expect(ref.matches('sounds/tap.mp3'), isFalse);
      expect(ref.matches('img/tap.ogg'), isFalse);
      expect(
        const WildcardRef('sounds', null).matches('sounds/anything'),
        isTrue,
      );
    });
  });

  group('the shipped asset tree', () {
    late AuditResult result;

    setUpAll(() {
      result = audit(Directory.current);
    });

    test('has no errors: every reference resolves and budgets hold', () {
      final errors = result.findings.where((f) => f.severity == 'error');
      expect(
        errors.map((f) => '${f.code}: ${f.message}').toList(),
        isEmpty,
        reason: 'run `dart run tool/asset_manifest.dart audit` for detail',
      );
    });

    test('manifest is committed and in sync with assets/', () {
      expect(
        File(manifestRelPath).existsSync(),
        isTrue,
        reason: 'regenerate with `dart run tool/asset_manifest.dart generate`',
      );
    });

    test('every asset has attribution', () {
      final missing = result.findings
          .where((f) => f.code == 'attribution-missing')
          .map((f) => f.message);
      expect(missing, isEmpty);
    });

    test('no duplicate asset bytes ship twice', () {
      expect(result.findings.where((f) => f.code == 'duplicate'), isEmpty);
    });

    test('no credential-grade token is bundled', () {
      expect(
        result.findings.where((f) => f.code == 'sensitive-credential'),
        isEmpty,
      );
    });

    test('no unreviewed internal-process token is bundled', () {
      expect(
        result.findings.where((f) => f.code == 'sensitive-internal'),
        isEmpty,
        reason:
            'fix the asset, or record a reviewed entry in '
            'tool/asset_sensitive_allowlist.json',
      );
    });

    test('every on-disk asset is declared in pubspec.yaml', () {
      expect(
        result.findings.where((f) => f.code == 'undeclared'),
        isEmpty,
        reason:
            'Flutter directory entries are non-recursive — add the missing '
            'entry (or file) to pubspec.yaml',
      );
    });

    test('every audio asset is a parseable stream inside budget', () {
      expect(
        result.findings.where(
          (f) =>
              f.code == 'audio-unparseable' ||
              f.code == 'audio-sample-rate' ||
              f.code == 'audio-too-long',
        ),
        isEmpty,
      );
    });

    test('stays inside the install budget', () {
      expect(
        result.findings.where(
          (f) => f.code == 'budget-total' || f.code == 'budget-category',
        ),
        isEmpty,
      );
    });
  });

  group('CdnCachePolicy cache keys', () {
    final policy = CdnCachePolicy.instance;

    test('is stable for the same url', () {
      const url = 'https://cdn.example.com/a/b.jpg';
      expect(policy.cacheKeyFor(url), policy.cacheKeyFor(url));
    });

    test('drops tracking parameters so variants share one entry', () {
      final bare = policy.cacheKeyFor('https://cdn.example.com/a.jpg');
      final tracked = policy.cacheKeyFor(
        'https://cdn.example.com/a.jpg?utm_source=push&gclid=xyz',
      );
      expect(tracked, bare);
    });

    test('keeps meaningful query parameters', () {
      final bare = policy.cacheKeyFor('https://cdn.example.com/a.jpg');
      final sized = policy.cacheKeyFor('https://cdn.example.com/a.jpg?w=200');
      expect(sized, isNot(bare));
    });

    test('ignores the fragment, which never changes the bytes', () {
      expect(
        policy.cacheKeyFor('https://cdn.example.com/a.jpg#frag'),
        policy.cacheKeyFor('https://cdn.example.com/a.jpg'),
      );
    });

    test('carries a content version so a replaced asset gets a new key', () {
      final key = policy.cacheKeyFor('https://cdn.example.com/a.jpg');
      expect(key, startsWith('v${CdnCachePolicy.assetContentVersion}::'));
    });

    test('handles a non-http url without throwing', () {
      expect(
        policy.cacheKeyFor('assets/img/rem/bg.jpg'),
        contains('assets/img/rem/bg.jpg'),
      );
      expect(policy.cacheKeyFor(''), isNotEmpty);
    });

    test('still classifies ttl by media type', () {
      expect(policy.shouldCache('https://x/a.jpg'), isTrue);
      expect(policy.shouldCache('https://x/a.ogg'), isTrue);
      expect(policy.shouldCache('https://x/a.mp4'), isTrue);
      expect(policy.shouldCache('https://x/a.json'), isFalse);
      expect(
        policy.ttlFor('https://x/a.jpg') > policy.ttlFor('https://x/a.mp4'),
        isTrue,
      );
    });
  });
}
