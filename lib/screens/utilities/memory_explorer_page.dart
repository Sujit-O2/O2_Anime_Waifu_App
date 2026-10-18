import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class MemoryExplorerPage extends StatefulWidget {
  const MemoryExplorerPage({super.key});

  @override
  State<MemoryExplorerPage> createState() => _MemoryExplorerPageState();
}

class _MemoryExplorerPageState extends State<MemoryExplorerPage> {
  Map<String, String> _facts = {};
  List<String> _filteredKeys = [];
  bool _loading = true;
  bool _generatingLifeRecap = false;
  String? _lifeRecap;
  String? _lifeRecapError;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final facts = await MemoryService.getAllFacts();
    if (mounted) {
      setState(() {
        _facts = facts;
        _filteredKeys = facts.keys.toList();
        _loading = false;
      });
    }
  }

  void _filter(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredKeys = _facts.keys.toList();
      } else {
        final q = query.toLowerCase();
        _filteredKeys = _facts.entries
            .where(
              (e) =>
                  e.key.toLowerCase().contains(q) ||
                  e.value.toLowerCase().contains(q),
            )
            .map((e) => e.key)
            .toList();
      }
    });
  }

  Future<void> _deleteFact(String key) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await MemoryService.deleteFact(key);
    await _load();
  }

  Future<void> _editFact(String key) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          EditMemoryFactDialog(factKey: key, initialValue: _facts[key] ?? ''),
    );
    if (updated == null || !mounted) return;
    HapticGate.run(HapticFeedback.lightImpact);
    try {
      await MemoryService.updateFact(key, updated);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Memory updated', style: GoogleFonts.outfit()),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not update memory: $e',
              style: GoogleFonts.outfit(),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _generateLifeRecap() async {
    if (_generatingLifeRecap) return;
    final source = MemoryService.buildLifeRecapSource(_facts);
    if (source.isEmpty) {
      setState(
        () => _lifeRecapError = 'No suitable saved memories to recap yet.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create an AI life recap?'),
        content: const Text(
          'Up to 12 saved memory notes will be sent to your configured AI provider. '
          'Obvious credentials and contact or payment identifiers are excluded. '
          'Chat transcripts and companion profile details are not included. '
          'The recap appears here and is not saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _generatingLifeRecap = true;
      _lifeRecap = null;
      _lifeRecapError = null;
    });
    try {
      final recap = await ApiService()
          .sendConversation([
            {
              'role': 'system',
              'content':
                  'Write a warm, positive, grounded personal life recap from '
                  'only the saved memory notes provided by the user. Do not '
                  'invent events, achievements, relationships, motives, or '
                  'emotions. Avoid repeating contact details or identifiers. '
                  'Use encouraging but not exaggerated language, acknowledge '
                  'uncertainty where the notes are sparse, and keep it under '
                  '160 words. Do not pressure the user to engage more.',
            },
            {'role': 'user', 'content': 'Saved memory notes:\n$source'},
          ], includeCompanionContext: false)
          .timeout(const Duration(seconds: 50));

      if (!mounted) return;
      if (recap.trim().isEmpty ||
          recap.trim() == ApiService.emptyResponseSentinel) {
        setState(
          () => _lifeRecapError =
              'The AI did not return a recap. Please try again.',
        );
      } else {
        final text = recap.trim();
        setState(
          () =>
              _lifeRecap = text.length > 2400 ? text.substring(0, 2400) : text,
        );
      }
    } catch (error, stackTrace) {
      AppLogger.warn(
        'MemoryExplorer',
        'Life recap generation failed: $error',
        error,
        stackTrace,
      );
      if (mounted) {
        setState(
          () => _lifeRecapError =
              'Could not generate the recap. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _generatingLifeRecap = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLifeRecapSource =
        _facts.isNotEmpty &&
        MemoryService.buildLifeRecapSource(_facts).isNotEmpty;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Memory Explorer',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search memories...',
                hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: Colors.white.withValues(alpha: 0.38),
                  size: 20,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (!_loading && _facts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Card(
                color: Colors.white.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: ExpansionTile(
                  leading: const Icon(
                    Icons.auto_awesome_outlined,
                    color: LauncherColors.secondary,
                  ),
                  title: Text(
                    'Memory reflection',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'A private snapshot from details you saved',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        MemoryService.buildMemoryReflection(_facts),
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.78),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_loading && _facts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Card(
                color: Colors.white.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: ExpansionTile(
                  leading: const Icon(
                    Icons.auto_awesome,
                    color: LauncherColors.secondary,
                  ),
                  title: Text(
                    'AI life recap',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'A positive recap grounded in your saved memories',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    if (_lifeRecap != null)
                      SelectableText(
                        _lifeRecap!,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.86),
                          height: 1.5,
                        ),
                      ),
                    if (_lifeRecapError != null) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _lifeRecapError!,
                          style: GoogleFonts.outfit(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: _generatingLifeRecap || !hasLifeRecapSource
                            ? null
                            : _generateLifeRecap,
                        icon: _generatingLifeRecap
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.auto_awesome, size: 18),
                        label: Text(
                          _generatingLifeRecap
                              ? 'Creating recap…'
                              : _lifeRecap == null
                              ? 'Generate recap'
                              : 'Generate another',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hasLifeRecapSource
                          ? 'You will confirm before saved notes are sent to the AI provider. The result is not stored.'
                          : 'No eligible saved details are available for a recap.',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.48),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const ListSkeleton()
                : _filteredKeys.isEmpty
                ? Center(
                    child: Text(
                      _facts.isEmpty
                          ? 'No memories yet.\nTell her something to remember!'
                          : 'No results found',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredKeys.length,
                    itemBuilder: (ctx, i) {
                      final key = _filteredKeys[i];
                      final value = _facts[key]!;
                      return Dismissible(
                        key: ValueKey(key),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                        onDismissed: (_) => _deleteFact(key),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      key,
                                      style: GoogleFonts.outfit(
                                        color: LauncherColors.secondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      value,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit "$key"',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                                onPressed: () => _editFact(key),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// The edit dialog shared by [MemoryExplorerPage] rows and the personalisation
/// controls memory card: prefilled value, save blocked while the text is empty
/// or unchanged, and an inline validation error for the empty case.
///
/// Pops with the (sanitized-by-the-service) new value, or `null` when the edit
/// was cancelled.
class EditMemoryFactDialog extends StatefulWidget {
  const EditMemoryFactDialog({
    super.key,
    required this.factKey,
    required this.initialValue,
  });

  /// The stored key being edited — shown read-only so the user knows exactly
  /// which fact they are changing.
  final String factKey;
  final String initialValue;

  @override
  State<EditMemoryFactDialog> createState() => _EditMemoryFactDialogState();
}

class _EditMemoryFactDialogState extends State<EditMemoryFactDialog> {
  late final TextEditingController _valueCtrl;

  @override
  void initState() {
    super.initState();
    _valueCtrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _valueCtrl.text.trim().isNotEmpty &&
      _valueCtrl.text.trim() != widget.initialValue.trim();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF252633),
      title: Text(
        'Edit memory',
        style: GoogleFonts.outfit(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.factKey,
            style: GoogleFonts.outfit(
              color: LauncherColors.secondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _valueCtrl,
            builder: (context, value, _) {
              final empty = value.text.trim().isEmpty;
              return TextField(
                controller: _valueCtrl,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Value',
                  labelStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 12,
                  ),
                  errorText: empty ? "Memory can't be empty" : null,
                  errorStyle: GoogleFonts.outfit(fontSize: 11),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
        FilledButton(
          onPressed: _isValid
              ? () => Navigator.pop(context, _valueCtrl.text.trim())
              : null,
          child: Text(
            'Save',
            style: GoogleFonts.outfit(color: _isValid ? Colors.white : null),
          ),
        ),
      ],
    );
  }
}
