import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class OpEdPlayerPage extends StatefulWidget {
  const OpEdPlayerPage({super.key});

  @override
  State<OpEdPlayerPage> createState() => _OpEdPlayerPageState();
}

class _OpEdPlayerPageState extends State<OpEdPlayerPage> {
  final TextEditingController _urlController = TextEditingController();
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _videoController?.dispose();
    _chewieController?.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadVideo() async {
    final text = _urlController.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Enter a video URL first.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse(text);
      if (uri.scheme.isEmpty || uri.host.isEmpty) {
        throw const FormatException('Invalid URL');
      }

      await _videoController?.dispose();
      _chewieController?.dispose();

      final controller = VideoPlayerController.networkUrl(uri);
      _videoController = controller;

      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: true,
          looping: true,
          allowFullScreen: true,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load video: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OP/ED Player')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      hintText: 'https://example.com/video.mp4',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading ? null : _loadVideo,
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Load'),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            if (_chewieController != null)
              Expanded(
                child: Chewie(controller: _chewieController!),
              )
            else
              Expanded(
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('Load an OP/ED video to begin playback.'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
