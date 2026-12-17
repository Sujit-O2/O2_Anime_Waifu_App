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
  Future<void> _playerOperations = Future<void>.value();
  FlutterEdgeTts? _activePreviewClient;

  late Future<List<EdgeTtsVoice>> _voicesFuture;
  String _query = '';
  String _language = '';
  String _gender = '';
  String? _previewingVoice;
  bool _synthesizingPreview = false;
  int _previewRequestId = 0;
  String? _selectedVoice;

  @override
  void initState() {
    super.initState();
    _selectedVoice = EdgeTtsVoiceCatalog.resolve(widget.currentVoice);
    _voicesFuture = EdgeTtsVoiceCatalog.loadVoices();
    _playerSub = _previewPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed &&
          _previewPlayer.processingState == ProcessingState.completed &&
          !_synthesizingPreview &&
          _previewingVoice != null) {
        setState(() => _previewingVoice = null);
      }
    });
  }

  @override
  void dispose() {
    ++_previewRequestId;
    final client = _activePreviewClient;
    _activePreviewClient = null;
    if (client != null) _closePreviewClient(client);
    _searchController.dispose();
    unawaited(_playerSub?.cancel());
    unawaited(_previewPlayer.dispose());
    super.dispose();
  }

  Future<void> _previewVoice(EdgeTtsVoice voice) async {
    if (_previewingVoice == voice.shortName) {
      ++_previewRequestId;
      final client = _activePreviewClient;
      _activePreviewClient = null;
      if (client != null) _closePreviewClient(client);
      await _queuePlayerOperation(() => _previewPlayer.stop());
      if (mounted) {
        setState(() {
          _previewingVoice = null;
          _synthesizingPreview = false;
        });
      }
      return;
    }

    final requestId = ++_previewRequestId;
    final previousClient = _activePreviewClient;
    _activePreviewClient = null;
    if (previousClient != null) _closePreviewClient(previousClient);
    setState(() {
      _synthesizingPreview = true;
      _previewingVoice = voice.shortName;
    });
    unawaited(_queuePlayerOperation(() => _previewPlayer.stop()));

    FlutterEdgeTts? client;
    try {
      client = FlutterEdgeTts(
        voice: voice.shortName,
        outputFormat: EdgeTtsOutputFormat.audio24Khz48KbitrateMonoMp3,
      );
      if (requestId != _previewRequestId) {
        await client.close();
        return;
      }
      _activePreviewClient = client;
      final result = await client.synthesize(_previewTextFor(voice));
      if (!mounted || requestId != _previewRequestId) return;
      final dir = await getTemporaryDirectory();
      if (!mounted || requestId != _previewRequestId) return;
      final file = File(
        '${dir.path}${Platform.pathSeparator}edge_preview_${voice.shortName}.mp3',
      );
      await file.writeAsBytes(result.audioBytes, flush: true);
      if (!mounted || requestId != _previewRequestId) return;
      await _queuePlayerOperation(() async {
        if (!mounted || requestId != _previewRequestId) return;
        await _previewPlayer.stop();
        if (!mounted || requestId != _previewRequestId) return;
        await _previewPlayer.setFilePath(file.path);
        if (!mounted || requestId != _previewRequestId) {
          await _previewPlayer.stop();
          return;
        }
        setState(() => _synthesizingPreview = false);
        unawaited(
          _previewPlayer.play().catchError((Object error, StackTrace stack) {
            AppLogger.debug(
              'EdgeVoicePicker',
              'Preview playback failed for ${voice.shortName}',
              error,
              stack,
            );
            if (mounted && requestId == _previewRequestId) {
              setState(() => _previewingVoice = null);
            }
          }),
        );
      });
    } catch (e, st) {
      AppLogger.debug(
        'EdgeVoicePicker',
        'Preview failed for ${voice.shortName}',
        e,
        st,
      );
      if (mounted && requestId == _previewRequestId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not preview ${voice.shortName}')),
        );
        setState(() => _previewingVoice = null);
      }
    } finally {
      try {
        await client?.close();
      } catch (e, st) {
        AppLogger.debug(
          'EdgeVoicePicker',
          'Preview client close failed',
          e,
          st,
        );
      } finally {
        if (identical(_activePreviewClient, client)) {
          _activePreviewClient = null;
        }
        if (mounted && requestId == _previewRequestId) {
          setState(() => _synthesizingPreview = false);
        }
      }
    }
  }

  Future<void> _queuePlayerOperation(Future<void> Function() operation) {
    final completed = Completer<void>();
    _playerOperations = _playerOperations.then((_) async {
      try {
        await operation();
      } catch (error, stack) {
        AppLogger.debug(
          'EdgeVoicePicker',
          'Preview player operation failed',
          error,
          stack,
        );
      } finally {
        completed.complete();
      }
    });
    return completed.future;
  }

  void _closePreviewClient(FlutterEdgeTts client) {
    unawaited(
      client.close().catchError((Object error, StackTrace stack) {
        AppLogger.debug(
          'EdgeVoicePicker',
          'Preview client close failed',
          error,
          stack,
        );
      }),
    );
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
                    final accent = Theme.of(context).colorScheme.primary;
                    final displayName = voice.friendlyName.isNotEmpty
                        ? voice.friendlyName
                        : voice.shortName;

                    return InkWell(
                      onTap: () => unawaited(_previewVoice(voice)),
                      child: Container(
                        decoration: selected
                            ? BoxDecoration(
                                color: accent.withValues(alpha: 0.08),
                                border: Border(
                                  left: BorderSide(
                                    color: accent,
                                    width: 3,
                                  ),
                                ),
                              )
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Gender icon
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: accent.withValues(alpha: 0.12),
                              child: Icon(
                                voice.gender.toLowerCase() == 'female'
                                    ? Icons.woman_rounded
                                    : Icons.man_rounded,
                                size: 18,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Name + locale — takes all remaining space
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? accent
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${voice.locale} · ${voice.gender}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Fixed-width trailing: play + select/check
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    tooltip: previewing
                                        ? 'Stop preview'
                                        : 'Preview voice',
                                    icon: Icon(
                                      previewing
                                          ? Icons.stop_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 20,
                                      color: previewing
                                          ? accent
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                    ),
                                    onPressed: () =>
                                        unawaited(_previewVoice(voice)),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                if (selected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: accent,
                                    size: 22,
                                  )
                                else
                                  SizedBox(
                                    height: 32,
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => _selectVoice(voice),
                                      child: Text(
                                        'Select',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
