// lib/widgets/ar_model_viewer_widget.dart
// AG3 — ModelViewer fallback widget for 3D AR content.
// AG4 — Loading progress indicator for 3D model downloads.
//
// Shows a 3D model viewer on devices with AR support, and a friendly
// fallback card on unsupported devices.

import 'package:flutter/material.dart';
import 'package:anime_waifu/services/ar/ar_compatibility_checker.dart';
import 'package:anime_waifu/services/ar/model_cache_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'ArModelViewerWidget';

/// A widget that renders a 3D model from [modelUrl].
///
/// Behaviour:
/// - Checks AR device compatibility via [ArCompatibilityChecker].
/// - Downloads and caches the `.glb` model via [ModelCacheService].
/// - Shows a linear download progress indicator (AG4).
/// - Falls back to a card with a descriptive message on unsupported devices
///   (AG3).
///
/// Example:
/// ```dart
/// ArModelViewerWidget(
///   modelUrl: 'https://cdn.example.com/companion.glb',
///   title: 'Zero Two AR',
/// )
/// ```
class ArModelViewerWidget extends StatefulWidget {
  const ArModelViewerWidget({
    super.key,
    required this.modelUrl,
    this.title = '3D Model',
    this.height = 320,
  });

  final String modelUrl;
  final String title;
  final double height;

  @override
  State<ArModelViewerWidget> createState() => _ArModelViewerWidgetState();
}

class _ArModelViewerWidgetState extends State<ArModelViewerWidget> {
  ArCompatibility _compatibility = ArCompatibility.notSupported;
  _LoadState _loadState = _LoadState.idle;
  double _progress = 0.0;
  String? _localPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (!mounted) return;
    setState(() => _loadState = _LoadState.checkingCompat);

    try {
      final compat = await ArCompatibilityChecker.check();
      if (!mounted) return;
      setState(() => _compatibility = compat);

      if (compat == ArCompatibility.supported) {
        await _downloadModel();
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'AR init error', e, st);
      if (mounted) {
        setState(() {
          _error = 'Failed to initialise AR: $e';
          _loadState = _LoadState.error;
        });
      }
    }
  }

  Future<void> _downloadModel() async {
    if (!mounted) return;
    setState(() {
      _loadState = _LoadState.downloading;
      _progress = 0.0;
    });
    try {
      final result = await ModelCacheService.instance.getModel(
        widget.modelUrl,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _localPath = result.file.path;
        _loadState = _LoadState.ready;
      });
    } catch (e, st) {
      AppLogger.error(_tag, 'Model download error', e, st);
      if (mounted) {
        setState(() {
          _error = 'Download failed: $e';
          _loadState = _LoadState.error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (_loadState) {
      case _LoadState.idle:
      case _LoadState.checkingCompat:
        return const Center(child: CircularProgressIndicator());

      case _LoadState.downloading:
        return _DownloadProgressCard(
          title: widget.title,
          progress: _progress,
        );

      case _LoadState.error:
        return _FallbackCard(
          title: widget.title,
          message: _error ?? 'An error occurred.',
          icon: Icons.error_outline,
        );

      case _LoadState.ready:
        if (_compatibility != ArCompatibility.supported) {
          return _FallbackCard(
            title: widget.title,
            message: 'AR is not supported on this device.',
            icon: Icons.view_in_ar_outlined,
          );
        }
        // When a proper model_viewer_plus package is available, render here.
        // For now, show a placeholder with the loaded file path.
        return _ModelReadyCard(
          title: widget.title,
          localPath: _localPath ?? '',
        );
    }
  }
}

enum _LoadState { idle, checkingCompat, downloading, ready, error }

// ─── Sub-widgets ─────────────────────────────────────────────────────────────

class _DownloadProgressCard extends StatelessWidget {
  const _DownloadProgressCard({required this.title, required this.progress});
  final String title;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_download_outlined, size: 48),
            const SizedBox(height: 16),
            Text(
              'Loading $title…',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackCard extends StatelessWidget {
  const _FallbackCard({
    required this.title,
    required this.message,
    required this.icon,
  });
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelReadyCard extends StatelessWidget {
  const _ModelReadyCard({required this.title, required this.localPath});
  final String title;
  final String localPath;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.view_in_ar, size: 56, color: Colors.deepPurple),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '3D model ready (${localPath.split('/').last})',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.open_in_new),
              label: const Text('View in AR'),
            ),
          ],
        ),
      ),
    );
  }
}
