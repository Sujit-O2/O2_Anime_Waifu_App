import 'dart:io';

import 'package:anime_waifu/services/launcher/android_bridge.dart';

enum AppResolutionStatus { found, ambiguous, notFound }

class AppRegistryEntry {
  final String label;
  final String packageName;
  final String version;
  final bool isSystemApp;
  final Set<String> aliases;

  const AppRegistryEntry({
    required this.label,
    required this.packageName,
    this.version = '',
    this.isSystemApp = false,
    this.aliases = const <String>{},
  });
}

class AppResolution {
  final AppResolutionStatus status;
  final AppRegistryEntry? entry;
  final List<AppRegistryEntry> candidates;
  final String? message;

  const AppResolution._({
    required this.status,
    this.entry,
    this.candidates = const <AppRegistryEntry>[],
    this.message,
  });

  factory AppResolution.found(AppRegistryEntry entry) {
    return AppResolution._(status: AppResolutionStatus.found, entry: entry);
  }

  factory AppResolution.ambiguous(
    List<AppRegistryEntry> candidates,
    String message,
  ) {
    return AppResolution._(
      status: AppResolutionStatus.ambiguous,
      candidates: candidates,
      message: message,
    );
  }

  factory AppResolution.notFound([
    List<AppRegistryEntry> candidates = const <AppRegistryEntry>[],
    String? message,
  ]) {
    return AppResolution._(
      status: AppResolutionStatus.notFound,
      candidates: candidates,
      message: message,
    );
  }
}

class AppRegistryService {
  AppRegistryService._();

  static final AppRegistryService instance = AppRegistryService._();

  static const Duration _cacheTtl = Duration(minutes: 10);
  static const int _maxCandidates = 3;

  static const Map<String, String> _aliasToGroup = <String, String>{
    'code': 'code',
    'cod editor': 'code',
    'codeeditor': 'code',
    'vscode': 'code',
    'vs': 'code',
    'vsc': 'code',
    'vscodium': 'code',
    'visualstudiocode': 'code',
    'visualstudio': 'code',
    'codeoss': 'code',
    'vscodeoss': 'code',
    'vscodiumfdroid': 'code',
    'androidcode': 'code',
    'microsoftvscode': 'code',
    'whatsapp': 'whatsapp',
    'whatsap': 'whatsapp',
    'whatsaapp': 'whatsapp',
    'watsapp': 'whatsapp',
    'whatsup': 'whatsapp',
    'wa': 'whatsapp',
    'whatsappmessenger': 'whatsapp',
    'whatsappbusiness': 'whatsappbusiness',
    'wabusiness': 'whatsappbusiness',
    'whatsappbiz': 'whatsappbusiness',
    'gmail': 'gmail',
    'gmain': 'gmail',
    'gmial': 'gmail',
    'googlemail': 'gmail',
    'mail': 'gmail',
    'youtube': 'youtube',
    'youtub': 'youtube',
    'yt': 'youtube',
    'instagram': 'instagram',
    'insta': 'instagram',
    'ig': 'instagram',
    'telegram': 'telegram',
    'tele': 'telegram',
    'tg': 'telegram',
    'twitter': 'twitter',
    'x': 'twitter',
    'facebook': 'facebook',
    'fb': 'facebook',
    'snapchat': 'snapchat',
    'spotify': 'spotify',
    'netflix': 'netflix',
    'maps': 'maps',
    'googlemaps': 'maps',
    'chrome': 'chrome',
    'googlechrome': 'chrome',
    'camera': 'camera',
    'gallery': 'gallery',
    'photos': 'gallery',
    'settings': 'settings',
    'calculator': 'calculator',
    'clock': 'clock',
    'playstore': 'playstore',
    'googleplay': 'playstore',
    'googleplaystore': 'playstore',
    'callofduty': 'callofduty',
    'cod': 'callofduty',
  };

  static const Map<String, List<String>> _groupPackageHints =
      <String, List<String>>{
    'code': <String>['vscodium', 'vscode', 'codeoss', 'androidcode'],
    'whatsapp': <String>['whatsapp'],
    'whatsappbusiness': <String>['whatsappw4b'],
    'gmail': <String>['googleandroidgm'],
    'youtube': <String>['youtube'],
    'instagram': <String>['instagram'],
    'telegram': <String>['telegram', 'challegram'],
    'twitter': <String>['twitter', 'androidchrome'],
    'facebook': <String>['facebook'],
    'snapchat': <String>['snapchat'],
    'spotify': <String>['spotify'],
    'netflix': <String>['netflix'],
    'maps': <String>['googleandroidappsmaps'],
    'chrome': <String>['androidchrome'],
    'camera': <String>['camera'],
    'gallery': <String>['gallery', 'photos'],
    'settings': <String>['settings'],
    'calculator': <String>['calculator'],
    'clock': <String>['deskclock', 'clock'],
    'playstore': <String>['androidvending'],
    'callofduty': <String>['callofduty', 'activision'],
  };

  List<AppRegistryEntry>? _cache;
  DateTime? _loadedAt;
  List<InstalledApp>? _testApps;
  String? _pendingQuery;
  List<AppRegistryEntry> _pendingCandidates = const <AppRegistryEntry>[];

  bool get hasPendingClarification => _pendingQuery != null;

  void setInstalledAppsForTesting(List<InstalledApp> apps) {
    _testApps = List<InstalledApp>.from(apps);
    _cache = _buildEntries(_testApps!);
    _loadedAt = DateTime.now();
  }

  void clearCache() {
    _cache = null;
    _loadedAt = null;
  }

  void clearPendingClarification() {
    _pendingQuery = null;
    _pendingCandidates = const <AppRegistryEntry>[];
  }

  Future<List<AppRegistryEntry>> _entries() async {
    final cached = _cache;
    final loadedAt = _loadedAt;
    if (cached != null &&
        loadedAt != null &&
        DateTime.now().difference(loadedAt) < _cacheTtl) {
      return cached;
    }
    final installed = _testApps ??
        (Platform.isAndroid
            ? await AndroidBridge.instance.getInstalledApps(includeSystem: true)
            : <InstalledApp>[]);
    final entries = _buildEntries(installed);
    _cache = entries;
    _loadedAt = DateTime.now();
    return entries;
  }

  Future<AppResolution> resolve(String query) async {
    final q = _canonical(query);
    if (q.isEmpty || q == 'app' || q == 'application') {
      return AppResolution.notFound();
    }
    final entries = await _entries();
    return _resolveWithin(q, entries);
  }

  Future<AppResolution> resolveClarification(String answer) async {
    final q = _canonical(answer);
    if (q.isEmpty) return AppResolution.notFound();
    if (_isCancellation(q)) {
      clearPendingClarification();
      return AppResolution.notFound(
        const <AppRegistryEntry>[],
        'Okay, cancelled.',
      );
    }
    final pending = List<AppRegistryEntry>.from(_pendingCandidates);
    final pendingQuery = _pendingQuery;
    clearPendingClarification();
    if (pending.isNotEmpty) {
      final narrowed = _rank(q, pending);
      if (narrowed.isNotEmpty) {
        final best = narrowed.first;
        return (narrowed.length > 1 &&
                narrowed[0].score - narrowed[1].score <= 5)
            ? _ambiguity(narrowed, q)
            : AppResolution.found(best.entry);
      }
    }
    final entries = await _entries();
    final result = _resolveWithin(q, entries);
    if (result.status == AppResolutionStatus.notFound && pendingQuery != null) {
      return AppResolution.notFound(
        result.candidates,
        'I still could not find that app. Say the app name again.',
      );
    }
    return result;
  }

  void rememberAmbiguity(String query, List<AppRegistryEntry> candidates) {
    _pendingQuery = _canonical(query);
    _pendingCandidates = List<AppRegistryEntry>.from(candidates);
  }

  AppResolution _resolveWithin(String q, List<AppRegistryEntry> entries) {
    final ranked = _rank(q, entries);
    if (ranked.isEmpty) return AppResolution.notFound();
    final best = ranked.first;
    final group = _aliasToGroup[q];
    final strong = best.score >= 80 ||
        (group != null && best.score >= 65 && best.entry.aliases.contains(group));
    if (strong &&
        (ranked.length == 1 || best.score - ranked[1].score > 10)) {
      return AppResolution.found(best.entry);
    }
    if (ranked.length > 1 && best.score >= 55) {
      return _ambiguity(ranked, q);
    }
    if (best.score >= 70) return AppResolution.found(best.entry);
    return AppResolution.notFound(
      ranked.take(_maxCandidates).map((e) => e.entry).toList(),
    );
  }

  AppResolution _ambiguity(List<_ScoredApp> ranked, String q) {
    final candidates = ranked
        .take(_maxCandidates)
        .map((e) => e.entry)
        .toList(growable: false);
    final names = candidates.map((e) => e.label).join(', ');
    rememberAmbiguity(q, candidates);
    return AppResolution.ambiguous(
      candidates,
      'I found a few apps for "$q": $names. Which one should I open?',
    );
  }

  List<_ScoredApp> _rank(String q, List<AppRegistryEntry> entries) {
    final group = _aliasToGroup[q];
    final scored = <_ScoredApp>[];
    for (final app in entries) {
      final label = _canonical(app.label);
      final pkg = _canonical(app.packageName);
      if (label.isEmpty && pkg.isEmpty) continue;
      var score = 0;
      if (label == q || pkg == q) {
        score = 120;
      } else if (app.aliases.contains(q) ||
          (group != null && app.aliases.contains(group))) {
        score = 115;
      } else if (group != null &&
          _groupPackageHints[group]?.any((hint) => pkg.contains(hint)) == true) {
        score = 110;
      } else if (label.startsWith(q) || pkg.startsWith(q)) {
        score = 90;
      } else if (label.contains(q) || pkg.contains(q)) {
        score = 75;
      } else if (q.contains(label) && label.length >= 3) {
        score = 65;
      } else {
        final tolerance = q.length <= 5 ? 1 : 2;
        if (_editDistance(q, label) <= tolerance ||
            _editDistance(q, pkg) <= tolerance) {
          score = 55;
        }
      }
      if (score == 0) continue;
      if (group != null && app.aliases.contains(group)) score += 10;
      if (!app.isSystemApp) score += 5;
      final lengthGap = (label.length - q.length).abs();
      if (lengthGap > 12) score -= 5;
      scored.add(_ScoredApp(app, score));
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final bySystem = (a.entry.isSystemApp ? 1 : 0).compareTo(
        b.entry.isSystemApp ? 1 : 0,
      );
      if (bySystem != 0) return bySystem;
      return a.entry.label.length.compareTo(b.entry.label.length);
    });
    return scored;
  }

  List<AppRegistryEntry> _buildEntries(List<InstalledApp> installed) {
    return installed.map((app) {
      final label = _canonical(app.name);
      final pkg = _canonical(app.packageName);
      final aliases = <String>{label, pkg};
      for (final key in <String>[label, pkg]) {
        if (key.isEmpty) continue;
        final group = _aliasToGroup[key];
        if (group != null) aliases.add(group);
      }
      for (final entry in _groupPackageHints.entries) {
        if (entry.value.any((hint) => pkg.contains(hint))) {
          aliases.add(entry.key);
        }
      }
      return AppRegistryEntry(
        label: app.name.trim().isEmpty ? app.packageName : app.name.trim(),
        packageName: app.packageName,
        version: app.version,
        isSystemApp: app.isSystemApp,
        aliases: aliases,
      );
    }).toList(growable: false);
  }

  static String _canonical(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '')
        .trim();
  }

  static bool _isCancellation(String value) {
    return value == 'cancel' ||
        value == 'none' ||
        value == 'nope' ||
        value == 'nevermind' ||
        value == 'never mind';
  }

  static int _editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = <int>[i];
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current.add(
          <int>[
            current[j - 1] + 1,
            previous[j] + 1,
            previous[j - 1] + cost,
          ].reduce((x, y) => x < y ? x : y),
        );
      }
      previous = current;
    }
    return previous[b.length];
  }
}

class _ScoredApp {
  final AppRegistryEntry entry;
  final int score;

  const _ScoredApp(this.entry, this.score);
}
