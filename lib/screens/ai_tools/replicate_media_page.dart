import 'dart:io';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/utilities_core/replicate_media_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

/// AI Music & Video (Replicate) — MusicGen clips and zeroscope-v2-xl
/// text-to-video, powered by `REPLICATE_API_KEY`. Images on Replicate are
/// in the AI Art Generator (`ImageGenProvider.replicate`).
class ReplicateMediaPage extends StatefulWidget {
  const ReplicateMediaPage({super.key});

  @override
  State<ReplicateMediaPage> createState() => _ReplicateMediaPageState();
}

class _ReplicateMediaPageState extends State<ReplicateMediaPage> {
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _keyCtrl = TextEditingController();
  final AudioPlayer _audioPlayer = AudioPlayer();

  ReplicateMediaKind _kind = ReplicateMediaKind.music;
  int _durationSeconds = 10;
  bool _configured = false;
  bool _generating = false;
  bool _audioLoaded = false;
  bool _isPlaying = false;
  String? _status;
  String? _error;
  ReplicateMediaResult? _result;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _loadConfigStatus();
    _audioPlayer.playingStream.listen((playing) {
      if (mounted) setState(() => _isPlaying = playing);
    });
  }

  Future<void> _loadConfigStatus() async {
    final configured = await ReplicateMediaService.isConfigured();
    if (mounted) setState(() => _configured = configured);
  }

  Future<void> _saveKey() async {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) return;
    await SecureKeyService.instance.write('REPLICATE_API_KEY', key);
    _keyCtrl.clear();
    await _loadConfigStatus();
  }

  void _onStatus(String status) {
    if (mounted) setState(() => _status = status);
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty || _generating) return;
    setState(() {
      _generating = true;
      _error = null;
      _status = 'Starting…';
      _audioLoaded = false;
      _isPlaying = false;
    });
    try {
      final result = _kind == ReplicateMediaKind.music
          ? await ReplicateMediaService.generateMusic(
              prompt,
              durationSeconds: _durationSeconds,
              onStatus: _onStatus,
            )
          : await ReplicateMediaService.generateVideo(
              prompt,
              onStatus: _onStatus,
            );
      if (!mounted) return;
      setState(() => _result = result);
      if (result.kind == ReplicateMediaKind.video) {
        await _initVideo(result.url);
      }
    } catch (e, st) {
      AppLogger.error('ReplicateMedia', 'generation failed', e, st);
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
          _status = null;
        });
      }
    }
  }

  Future<void> _initVideo(String url) async {
    await _videoController?.dispose();
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _videoController = controller;
    try {
      await controller.initialize();
      if (mounted) setState(() {});
    } catch (e, st) {
      AppLogger.error('ReplicateMedia', 'video init failed', e, st);
      if (mounted) setState(() => _error = 'Could not load the video.');
    }
  }

  Future<void> _toggleAudio() async {
    final result = _result;
    if (result == null) return;
    try {
      if (!_audioLoaded) {
        await _audioPlayer.setUrl(result.url);
        _audioLoaded = true;
      }
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.play();
      }
    } catch (e, st) {
      AppLogger.error('ReplicateMedia', 'audio play failed', e, st);
      if (mounted) setState(() => _error = 'Could not play the audio.');
    }
  }

  Future<void> _download() async {
    final result = _result;
    if (result == null) return;
    try {
      final response = await CertificatePinningClient()
          .get(Uri.parse(result.url))
          .timeout(const Duration(seconds: 90));
      if (response.statusCode != 200) throw StateError('download failed');
      final ext = result.kind == ReplicateMediaKind.music ? 'mp3' : 'mp4';
      final folder = result.kind == ReplicateMediaKind.music
          ? 'saved_music'
          : 'saved_videos';
      final dir = await getApplicationDocumentsDirectory();
      final outDir = Directory('${dir.path}/$folder');
      if (!await outDir.exists()) await outDir.create(recursive: true);
      final file = File(
        '${outDir.path}/replicate_${DateTime.now().millisecondsSinceEpoch}.$ext',
      );
      await file.writeAsBytes(response.bodyBytes);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Saved $ext to app documents')));
      }
    } catch (e, st) {
      AppLogger.error('ReplicateMedia', 'download failed', e, st);
      if (mounted) {
        setState(() => _error = 'Download failed. Try again.');
      }
    }
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _keyCtrl.dispose();
    _audioPlayer.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.08,
        tint: V2Theme.surfaceDark,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Music & Video',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Powered by Replicate (MusicGen · zeroscope-v2-xl).',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!_configured) ...[
                  TextField(
                    controller: _keyCtrl,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Replicate API key',
                      helperText:
                          'Stored encrypted on this device, or set REPLICATE_API_KEY in .env.',
                      helperMaxLines: 2,
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: .06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: _saveKey,
                      child: const Text('Save key securely'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: Colors.lightGreenAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Replicate key configured',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    for (final kind in ReplicateMediaKind.values) ...[
                      ChoiceChip(
                        label: Text(
                          kind == ReplicateMediaKind.music
                              ? '🎵 Music'
                              : '🎬 Video',
                        ),
                        selected: _kind == kind,
                        onSelected: _generating
                            ? null
                            : (_) => setState(() => _kind = kind),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (_kind == ReplicateMediaKind.music)
                      DropdownButton<int>(
                        value: _durationSeconds,
                        dropdownColor: const Color(0xFF25212F),
                        style: GoogleFonts.outfit(color: Colors.white),
                        items: const [
                          DropdownMenuItem(value: 5, child: Text('5s')),
                          DropdownMenuItem(value: 10, child: Text('10s')),
                          DropdownMenuItem(value: 20, child: Text('20s')),
                          DropdownMenuItem(value: 30, child: Text('30s')),
                        ],
                        onChanged: _generating
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _durationSeconds = value);
                                }
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _promptCtrl,
                  style: GoogleFonts.outfit(color: Colors.white),
                  maxLines: 3,
                  minLines: 1,
                  cursorColor: V2Theme.primaryColor,
                  decoration: InputDecoration(
                    hintText: _kind == ReplicateMediaKind.music
                        ? 'Describe the music… e.g. lo-fi anime piano, rainy night'
                        : 'Describe the video… e.g. anime girl walking through cherry blossoms',
                    hintStyle: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) => _generate(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    icon: _generating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _generating
                          ? (_status ?? 'Generating…')
                          : _kind == ReplicateMediaKind.music
                          ? 'Generate music'
                          : 'Generate video',
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: GoogleFonts.outfit(color: Colors.redAccent),
                  ),
                ],
                if (result != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    result.prompt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    result.model,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (result.kind == ReplicateMediaKind.video)
                    _buildVideoPlayer()
                  else
                    Row(
                      children: [
                        IconButton.filled(
                          onPressed: _toggleAudio,
                          icon: Icon(
                            _isPlaying ? Icons.pause : Icons.play_arrow,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isPlaying ? 'Playing…' : 'Tap play to listen',
                          style: GoogleFonts.outfit(color: Colors.white70),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _download,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      result.kind == ReplicateMediaKind.music
                          ? 'Save MP3'
                          : 'Save MP4',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoPlayer() {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        ),
        const SizedBox(height: 8),
        IconButton.filled(
          onPressed: () async {
            if (controller.value.isPlaying) {
              await controller.pause();
            } else {
              await controller.play();
            }
            if (mounted) setState(() {});
          },
          icon: Icon(
            controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
          ),
        ),
      ],
    );
  }
}
