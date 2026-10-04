import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Journal payload key in prefs. Unchanged so entries written by older builds
/// keep loading.
const String _journalPrefKey = 'error_memory_v2';

/// Sentinel for the "every language" filter chip.
const String _allLangsFilter = 'all';

const String _unknownLang = 'Unknown';

/// Minimum tap target for the filter chips (was ~24dp, below the 48dp
/// guideline once the chip padding was accounted for).
const double _minChipHeight = 40;

const List<String> _defaultLangs = ['Dart', 'Python', 'JS', 'Kotlin', 'Swift', 'Rust', 'Go', 'C++'];

/// Presentation data for a severity level. Typed instead of a nested
/// `Map<String, Map<String, dynamic>>`, so the UI never casts values out of a
/// const map. The palette is intentionally fixed (traffic-light semantics) and
/// is the one place this page keeps literal colours.
class _SeverityStyle {
  const _SeverityStyle({
    required this.icon,
    required this.colorValue,
    required this.label,
  });

  final String icon;
  final int colorValue;
  final String label;

  Color get color => Color(colorValue);
}

const Map<String, _SeverityStyle> _severities = <String, _SeverityStyle>{
  'critical': _SeverityStyle(icon: '🔴', colorValue: 0xFFFF1744, label: 'Critical'),
  'error': _SeverityStyle(icon: '🟠', colorValue: 0xFFFF5252, label: 'Error'),
  'warning': _SeverityStyle(icon: '🟡', colorValue: 0xFFFFD740, label: 'Warning'),
  'info': _SeverityStyle(icon: '🔵', colorValue: 0xFF40C4FF, label: 'Info'),
};

/// Used for unknown/legacy severity strings — replaces the previous `!` on a
/// map lookup.
const _SeverityStyle _fallbackSeverity =
    _SeverityStyle(icon: '🟠', colorValue: 0xFFFF5252, label: 'Error');

/// A single logged bug.
///
/// The persisted JSON shape is unchanged, but parsing goes through
/// [fromMap]/[toJson] so no `Map<String, dynamic>` access leaks into the build
/// method and a malformed field can never crash the page.
class _ErrorEntry {
  const _ErrorEntry({
    required this.error,
    required this.solution,
    required this.lang,
    required this.severity,
    required this.timestamp,
  });

  factory _ErrorEntry.fromMap(Map<String, dynamic> map) => _ErrorEntry(
        error: map['error']?.toString() ?? '',
        solution: map['solution']?.toString() ?? '',
        lang: map['lang']?.toString() ?? _unknownLang,
        severity: map['severity']?.toString() ?? 'error',
        timestamp: DateTime.tryParse(map['time']?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'error': error,
        'solution': solution,
        'lang': lang,
        'severity': severity,
        'time': timestamp?.toIso8601String() ?? '',
      };

  final String error;
  final String solution;
  final String lang;
  final String severity;
  final DateTime? timestamp;

  bool get hasSolution => solution.isNotEmpty;
}

/// Error Memory v2 — Developer's bug journal with severity levels,
/// language tags, search, solution tracking, copy-to-clipboard, and stats.
class ErrorMemoryPage extends StatefulWidget {
  const ErrorMemoryPage({super.key});
  @override
  State<ErrorMemoryPage> createState() => _ErrorMemoryPageState();
}

class _ErrorMemoryPageState extends State<ErrorMemoryPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeCtrl;
  final TextEditingController _searchCtrl = TextEditingController();

  List<_ErrorEntry> _errors = <_ErrorEntry>[];
  String _filterLang = _allLangsFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _searchCtrl.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final String query = _searchCtrl.text.trim().toLowerCase();
    if (query == _searchQuery) return;
    setState(() => _searchQuery = query);
  }

  /// Offline-first: the whole journal is a local prefs document, so the page
  /// never depends on the network. Read failures are reported, never silent.
  void _load() {
    try {
      final String? data = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(_journalPrefKey);
      if (data == null) return;
      final Object? decoded = jsonDecode(data);
      if (decoded is! List) {
        AppLogger.warn(
          'ErrorMemory',
          'journal payload was ${decoded.runtimeType}, expected a list — '
          'starting empty',
        );
        return;
      }
      final List<_ErrorEntry> entries = decoded
          .whereType<Map<String, dynamic>>()
          .map(_ErrorEntry.fromMap)
          .toList();
      if (!mounted) return;
      setState(() => _errors = entries);
    } catch (e, st) {
      AppLogger.warn('ErrorMemory', 'could not read the journal: $e', e, st);
    }
  }

  Future<void> _save() async {
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(
        _journalPrefKey,
        jsonEncode(_errors.map((_ErrorEntry e) => e.toJson()).toList()),
      );
    } catch (e, st) {
      AppLogger.warn('ErrorMemory', 'could not save the journal: $e', e, st);
    }
  }

  Set<String> get _allLangs => _errors.map((_ErrorEntry e) => e.lang).toSet();
  int get _solvedCount => _errors.where((_ErrorEntry e) => e.hasSolution).length;

  List<_ErrorEntry> get _filtered {
    final Iterable<_ErrorEntry> byLang = _filterLang == _allLangsFilter
        ? _errors
        : _errors.where((_ErrorEntry e) => e.lang == _filterLang);
    if (_searchQuery.isEmpty) return byLang.toList();
    return byLang
        .where((_ErrorEntry e) =>
            e.error.toLowerCase().contains(_searchQuery) ||
            e.solution.toLowerCase().contains(_searchQuery) ||
            e.lang.toLowerCase().contains(_searchQuery))
        .toList();
  }

  void _addError() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      // Keeps the form readable on tablets / unfolded devices.
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (BuildContext ctx) => _AddErrorSheet(
        onSubmit: (_ErrorEntry entry) {
          setState(() => _errors.insert(0, entry));
          unawaited(_save());
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<_ErrorEntry> filtered = _filtered;
    return FeaturePageV2(
      title: 'ERROR MEMORY',
      subtitle: '${_errors.length} errors • $_solvedCount solved',
      onBack: () => Navigator.pop(context),
      actions: [
        Semantics(
          button: true,
          excludeSemantics: true,
          label: 'Log a new error',
          onTap: _addError,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _addError,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
                  ),
                  child: Icon(Icons.add_rounded, color: scheme.error, size: 20),
                ),
              ),
            ),
          ),
        ),
      ],
      content: FadeTransition(
        opacity: _fadeCtrl,
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [

              // ── Search ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: tokens.panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: scheme.error.withValues(alpha: 0.15))),
                  child: TextField(
                    controller: _searchCtrl,
                    style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 13),
                    cursorColor: scheme.error,
                    decoration: InputDecoration(hintText: 'Search errors & solutions...', hintStyle: GoogleFonts.outfit(color: tokens.textSoft), border: InputBorder.none, icon: Icon(Icons.search, color: scheme.error, size: 18)),
                  ),
                ),
              ),

              // ── Language Filters ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: SizedBox(
                  height: _minChipHeight + 4,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: <Widget>[
                      _langChip(_allLangsFilter, 'All'),
                      ..._allLangs.map((String l) => _langChip(l, l)),
                    ],
                  ),
                ),
              ),

              // ── Stats Row ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(children: [
                  _statChip('🐛', '${_errors.length}', 'Total', scheme.error),
                  const SizedBox(width: 8),
                  _statChip('✅', '$_solvedCount', 'Solved', scheme.tertiary),
                  const SizedBox(width: 8),
                  _statChip('⏳', '${_errors.length - _solvedCount}', 'Open', scheme.secondary),
                  const SizedBox(width: 8),
                  _statChip('📊', _allLangs.isEmpty ? '0' : '${_allLangs.length}', 'Langs', scheme.primary),
                ]),
              ),

              const SizedBox(height: 8),

              // ── Error Cards ──
              Expanded(
                child: filtered.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      // TODO(i18n): Wrap with AppLocalizations
                      const Text('🐛', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      // TODO(i18n): Wrap with AppLocalizations
                      Text('No bugs logged yet', style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 14)),
                      const SizedBox(height: 4),
                      // TODO(i18n): Wrap with AppLocalizations
                      Text('Tap + to log an error', style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 11)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => _buildErrorCard(i, filtered[i]),
                    ),
              ),
        ]),
      ),
    );
  }

  Widget _langChip(String key, String label) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool active = _filterLang == key;
    final int count = key == _allLangsFilter
        ? _errors.length
        : _errors.where((_ErrorEntry e) => e.lang == key).length;
    void select() => setState(() => _filterLang = key);
    return Semantics(
      button: true,
      selected: active,
      excludeSemantics: true,
      label: '$label, $count entries',
      onTap: select,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: select,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: _minChipHeight),
          alignment: Alignment.center,
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: active ? scheme.error.withValues(alpha: 0.15) : tokens.panel, border: Border.all(color: active ? scheme.error : tokens.outline)),
          // TODO(i18n): Wrap with AppLocalizations
          child: Text('$label ($count)', style: GoogleFonts.sourceCodePro(color: active ? scheme.error : tokens.textMuted, fontSize: 10, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _statChip(String emoji, String value, String label, Color color) {
    final AppDesignTokens tokens = context.appTokens;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: color.withValues(alpha: 0.05), border: Border.all(color: color.withValues(alpha: 0.15))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
          // TODO(i18n): Wrap with AppLocalizations
          Text('$emoji $value', style: GoogleFonts.outfit(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
          // TODO(i18n): Wrap with AppLocalizations
          Text(label, style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 8)),
        ]),
      ),
    );
  }

  Widget _buildErrorCard(int index, _ErrorEntry entry) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final _SeverityStyle style =
        _severities[entry.severity] ?? _fallbackSeverity;
    final Color sevColor = style.color;
    final bool hasSolution = entry.hasSolution;
    final DateTime? time = entry.timestamp;
    final String timeStr = time == null ? '' : '${time.day}/${time.month}';
    final int realIndex = _errors.indexOf(entry);

    void copyToClipboard() {
      unawaited(Clipboard.setData(ClipboardData(text: entry.error)));
      HapticGate.run(HapticFeedback.lightImpact);
      // TODO(i18n): Wrap with AppLocalizations
      // TODO(i18n): Wrap with AppLocalizations
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied to clipboard', style: GoogleFonts.outfit(color: tokens.onSurface)), duration: const Duration(seconds: 1), backgroundColor: scheme.tertiary.withValues(alpha: 0.8), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + index * 50),
      curve: Curves.easeOut,
      builder: (_, val, child) => Opacity(opacity: val, child: Transform.translate(offset: Offset(0, 12 * (1 - val)), child: child)),
      child: Dismissible(
        key: Key('${entry.timestamp}_$index'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) {
          // The entry may already be gone if the list changed mid-swipe.
          if (realIndex < 0 || realIndex >= _errors.length) return;
          final _ErrorEntry removed = _errors.removeAt(realIndex);
          setState(() {});
          unawaited(_save());
          // TODO(i18n): Wrap with AppLocalizations
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            // TODO(i18n): Wrap with AppLocalizations
            content: Text('Error deleted', style: GoogleFonts.outfit(color: tokens.onSurface)),
            backgroundColor: scheme.error.withValues(alpha: 0.8),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            action: SnackBarAction(label: 'UNDO', textColor: scheme.secondary, onPressed: () {
              setState(() => _errors.insert(realIndex, removed));
              unawaited(_save());
            }),
          ));
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: scheme.error.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
          child: Icon(Icons.delete_outline, color: scheme.error),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: sevColor.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: sevColor.withValues(alpha: 0.15)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              // TODO(i18n): Wrap with AppLocalizations
              Text(style.icon, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: scheme.secondary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                // TODO(i18n): Wrap with AppLocalizations
                child: Text(entry.lang, style: GoogleFonts.sourceCodePro(color: scheme.secondary, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: sevColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                // TODO(i18n): Wrap with AppLocalizations
                child: Text(style.label, style: GoogleFonts.outfit(color: sevColor, fontSize: 8, fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              // TODO(i18n): Wrap with AppLocalizations
              Text(timeStr, style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 9)),
              const SizedBox(width: 4),
              if (hasSolution) Icon(Icons.check_circle, color: scheme.tertiary, size: 14),
            ]),
            const SizedBox(height: 8),
            // Error text — tap to copy
            Semantics(
              button: true,
              excludeSemantics: true,
              label: entry.error,
              onTap: copyToClipboard,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: copyToClipboard,
                // TODO(i18n): Wrap with AppLocalizations
                child: Text(entry.error, maxLines: 4, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.sourceCodePro(color: sevColor.withValues(alpha: 0.9), fontSize: 11, height: 1.4)),
              ),
            ),
            if (hasSolution) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: scheme.tertiary.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(10), border: Border.all(color: scheme.tertiary.withValues(alpha: 0.15))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.check_circle, color: scheme.tertiary, size: 14),
                  const SizedBox(width: 6),
                  // TODO(i18n): Wrap with AppLocalizations
                  Expanded(child: Text(entry.solution, style: GoogleFonts.sourceCodePro(color: scheme.tertiary.withValues(alpha: 0.8), fontSize: 11, height: 1.4))),
                ]),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Bottom sheet form used to log a new error.
///
/// Extracted into its own [StatefulWidget] so the two text controllers have a
/// real owner that disposes them — previously they were created in the page's
/// [_addError] and leaked for the lifetime of the app.
class _AddErrorSheet extends StatefulWidget {
  const _AddErrorSheet({required this.onSubmit});

  final void Function(_ErrorEntry entry) onSubmit;

  @override
  State<_AddErrorSheet> createState() => _AddErrorSheetState();
}

class _AddErrorSheetState extends State<_AddErrorSheet> {
  final TextEditingController _errCtrl = TextEditingController();
  final TextEditingController _solCtrl = TextEditingController();
  String _lang = _defaultLangs.first;
  String _severity = 'error';

  @override
  void dispose() {
    _errCtrl.dispose();
    _solCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_errCtrl.text.isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    widget.onSubmit(_ErrorEntry(
      error: _errCtrl.text,
      solution: _solCtrl.text,
      lang: _lang,
      severity: _severity,
      timestamp: DateTime.now(),
    ));
    Navigator.of(context).pop();
  }

  InputDecoration _inputDeco(String hint, IconData icon, Color accent) =>
      InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.outfit(color: context.appTokens.textSoft),
    prefixIcon: Icon(icon, color: accent.withValues(alpha: 0.5), size: 18),
    filled: true,
    fillColor: context.appTokens.panel,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );

  @override
  Widget build(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color accent = scheme.error;
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: tokens.outlineStrong, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        // TODO(i18n): Wrap with AppLocalizations
        Text('Log Error 🐛', style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),

        // Language selector
        SizedBox(
          height: _minChipHeight + 4,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _defaultLangs.map((String l) {
              final bool active = _lang == l;
              void select() => setState(() => _lang = l);
              return Semantics(
                button: true,
                selected: active,
                excludeSemantics: true,
                label: l,
                onTap: select,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: select,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: _minChipHeight),
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: active ? accent.withValues(alpha: 0.15) : tokens.panel,
                      border: Border.all(color: active ? accent : tokens.outline),
                    ),
                    // TODO(i18n): Wrap with AppLocalizations
                    child: Text(l, style: GoogleFonts.sourceCodePro(color: active ? accent : tokens.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // Severity
        Row(children: _severities.entries.map((MapEntry<String, _SeverityStyle> e) {
          final bool active = _severity == e.key;
          final Color c = e.value.color;
          void select() => setState(() => _severity = e.key);
          return Expanded(child: Semantics(
            button: true,
            selected: active,
            excludeSemantics: true,
            label: e.value.label,
            onTap: select,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: select,
              child: Container(
                constraints: const BoxConstraints(minHeight: _minChipHeight),
                alignment: Alignment.center,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: active ? c.withValues(alpha: 0.15) : tokens.panel,
                  border: Border.all(color: active ? c : tokens.outline),
                ),
                // TODO(i18n): Wrap with AppLocalizations
                child: Text('${e.value.icon} ${e.value.label}', style: GoogleFonts.outfit(color: active ? c : tokens.textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
            ),
          ));
        }).toList()),
        const SizedBox(height: 12),

        // Error field
        TextField(
          controller: _errCtrl,
          maxLines: 4,
          style: GoogleFonts.sourceCodePro(color: accent.withValues(alpha: 0.9), fontSize: 12),
          cursorColor: accent,
          decoration: _inputDeco('Error message / stack trace', Icons.error_outline, accent),
        ),
        const SizedBox(height: 10),

        // Solution field
        TextField(
          controller: _solCtrl,
          maxLines: 3,
          style: GoogleFonts.sourceCodePro(color: scheme.tertiary.withValues(alpha: 0.9), fontSize: 12),
          cursorColor: scheme.tertiary,
          decoration: _inputDeco('Solution / fix', Icons.check_circle_outline, scheme.tertiary),
        ),
        const SizedBox(height: 16),

        // Save button
        Semantics(
          button: true,
          excludeSemantics: true,
          label: 'Save error',
          onTap: _submit,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _submit,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(14),
              ),
              // TODO(i18n): Wrap with AppLocalizations
              child: Text('LOG ERROR', style: GoogleFonts.outfit(color: scheme.onError, fontSize: 14, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ])),
    );
  }
}