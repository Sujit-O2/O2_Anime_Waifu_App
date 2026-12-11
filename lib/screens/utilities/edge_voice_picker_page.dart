import 'dart:async';
import 'dart:io';

import 'package:anime_waifu/services/audio_voice/edge_tts_voice_catalog.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_edge_tts/flutter_edge_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Full Microsoft Edge neural-voice browser.
///
/// Tapping a row previews the voice without leaving the page. Tapping
/// **Select** saves the choice immediately (via [onVoiceSelected]) and stays
/// in the picker; **Done** returns the selection via [Navigator.pop].
class EdgeVoicePickerPage extends StatefulWidget {
  const EdgeVoicePickerPage({
    super.key,
    required this.currentVoice,
    this.onVoiceSelected,
  });

  final String currentVoice;

  /// Called immediately when the user taps Select on a voice.
  final ValueChanged<String>? onVoiceSelected;

  @override
  State<EdgeVoicePickerPage> createState() => _EdgeVoicePickerPageState();
}

class _EdgeVoicePickerPageState extends State<EdgeVoicePickerPage> {
  static String _previewTextFor(EdgeTtsVoice voice) {
    final name = voice.friendlyName.isNotEmpty
        ? voice.friendlyName
        : voice.shortName;
    return 'Hi! I am $name, made by Sujit Swain. '
        'Nice to meet you! Please select me and use me as your voice.';
  }

  final TextEditingController _searchController = TextEditingController();
  final AudioPlayer _previewPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;

  late Future<List<EdgeTtsVoice>> _voicesFuture;
  String _query = '';
  String _language = '';
  String _gender = '';
  String? _previewingVoice;
  bool _synthesizingPreview = false;
  String? _selectedVoice;

  @override
  void initState() {
    super.initState();
    _selectedVoice = EdgeTtsVoiceCatalog.resolve(widget.currentVoice);
    _voicesFuture = EdgeTtsVoiceCatalog.loadVoices();
    _playerSub = _previewPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed ||
          state.processingState == ProcessingState.idle) {
        if (_previewingVoice != null) {
          setState(() => _previewingVoice = null);
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    unawaited(_playerSub?.cancel());
    unawaited(_previewPlayer.dispose());
    super.dispose();
  }

  Future<void> _previewVoice(EdgeTtsVoice voice) async {
    if (_synthesizingPreview) return;
    if (_previewingVoice == voice.shortName) {
      await _previewPlayer.stop();
      if (mounted) setState(() => _previewingVoice = null);
      return;
    }

    setState(() {
      _synthesizingPreview = true;
      _previewingVoice = voice.shortName;
    });

    FlutterEdgeTts? client;
    try {
      client = FlutterEdgeTts(
        voice: voice.shortName,
        outputFormat: EdgeTtsOutputFormat.audio24Khz48KbitrateMonoMp3,
      );
      final result = await client.synthesize(_previewTextFor(voice));
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}${Platform.pathSeparator}edge_preview_${voice.shortName}.mp3',
      );
      await file.writeAsBytes(result.audioBytes, flush: true);
      await _previewPlayer.stop();
      await _previewPlayer.setFilePath(file.path);
      await _previewPlayer.play();
    } catch (e, st) {
      AppLogger.debug(
        'EdgeVoicePicker',
        'Preview failed for ${voice.shortName}',
        e,
        st,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not preview ${voice.shortName}')),
      );
      setState(() => _previewingVoice = null);
    } finally {
      await client?.close();
      if (mounted && _previewingVoice == voice.shortName) {
        setState(() => _synthesizingPreview = false);
      }
    }
  }

  void _selectVoice(EdgeTtsVoice voice) {
    setState(() => _selectedVoice = voice.shortName);
    widget.onVoiceSelected?.call(voice.shortName);
  }

  List<EdgeTtsVoice> _filter(List<EdgeTtsVoice> voices) {
    final q = _query.trim().toLowerCase();
    return voices
        .where((voice) {
          if (_language.isNotEmpty && !voice.locale.startsWith(_language)) {
            return false;
          }
          if (_gender.isNotEmpty && voice.gender != _gender) return false;
          if (q.isEmpty) return true;
          final haystack =
              '${voice.shortName} ${voice.friendlyName} ${voice.locale} ${voice.gender}'
                  .toLowerCase();
          return haystack.contains(q);
        })
        .toList(growable: false);
  }

  Set<String> _languagesOf(List<EdgeTtsVoice> voices) {
    final languages = <String>{};
    for (final voice in voices) {
      final locale = voice.locale;
      final dash = locale.indexOf('-');
      languages.add(dash > 0 ? locale.substring(0, dash) : locale);
    }
    return languages;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edge voices')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a Microsoft Edge voice',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Free neural voices · no API key · tap a voice to use it',
                  style: GoogleFonts.outfit(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search Aria, Japanese, Female...',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<EdgeTtsVoice>>(
                  future: _voicesFuture,
                  builder: (context, snapshot) {
                    final voices = snapshot.data ?? const <EdgeTtsVoice>[];
                    final languages = _languagesOf(voices).toList()..sort();
                    return Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _language.isEmpty ? null : _language,
                            hint: const Text('All languages'),
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              for (final language in languages)
                                DropdownMenuItem(
                                  value: language,
                                  child: Text(language),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _language = value ?? ''),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _gender.isEmpty ? null : _gender,
                            hint: const Text('All genders'),
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Female',
                                child: Text('Female'),
                              ),
                              DropdownMenuItem(
                                value: 'Male',
                                child: Text('Male'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _gender = value ?? ''),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<EdgeTtsVoice>>(
              future: _voicesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Could not load Edge voices. Check your connection.',
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () {
                              EdgeTtsVoiceCatalog.clearCache();
                              setState(() {
                                _voicesFuture = EdgeTtsVoiceCatalog.loadVoices(
                                  forceRefresh: true,
                                );
                              });
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final filtered = _filter(snapshot.data ?? const []);
                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No voices match your search.'),
                  );
                }
                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final voice = filtered[index];
                    final selected = voice.shortName == _selectedVoice;
                    final previewing = _previewingVoice == voice.shortName;
                    return ListTile(
                      selected: selected,
                      leading: CircleAvatar(
                        child: Icon(
                          voice.gender.toLowerCase() == 'female'
                              ? Icons.woman_rounded
                              : Icons.man_rounded,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        voice.friendlyName.isEmpty
                            ? voice.shortName
                            : voice.friendlyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${voice.locale} · ${voice.gender} · ${voice.shortName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: previewing
                                ? 'Stop preview'
                                : 'Preview voice',
                            icon: previewing
                                ? const Icon(Icons.stop_rounded)
                                : const Icon(Icons.play_arrow_rounded),
                            onPressed: _synthesizingPreview && !previewing
                                ? null
                                : () => unawaited(_previewVoice(voice)),
                          ),
                          if (selected)
                            const Icon(Icons.check_circle_rounded)
                          else
                            TextButton(
                              onPressed: () => _selectVoice(voice),
                              child: const Text('Select'),
                            ),
                        ],
                      ),
                      // Row tap only previews — it never leaves the page.
                      onTap: () => unawaited(_previewVoice(voice)),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedVoice == null
                          ? 'No voice selected'
                          : 'Selected: $_selectedVoice',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(_selectedVoice),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
