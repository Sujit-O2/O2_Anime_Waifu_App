import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';

typedef DialogBuilder = Widget Function(BuildContext context);

class DialogService {
  static final DialogService instance = DialogService._();
  DialogService._();

  final List<_QueuedDialog> _queue = [];
  bool _isShowing = false;

  /// Queues a dialog and shows it when previous ones are dismissed.
  Future<T?> showQueuedDialog<T>({
    required BuildContext context,
    required DialogBuilder builder,
    bool barrierDismissible = true,
  }) {
    final completer = Completer<T?>();

    _queue.add(
      _QueuedDialog(
        context: context,
        builder: builder,
        barrierDismissible: barrierDismissible,
        completer: completer,
      ),
    );

    _processQueue();
    return completer.future;
  }

  void _processQueue() async {
    if (_isShowing || _queue.isEmpty) return;

    _isShowing = true;
    final next = _queue.removeAt(0);

    try {
      final result = await showDialog(
        context: next.context,
        barrierDismissible: next.barrierDismissible,
        builder: next.builder,
      );
      next.completer.complete(result);
    } catch (e, st) {
      next.completer.completeError(e);
    } finally {
      _isShowing = false;
      _processQueue();
    }
  }
}

class _QueuedDialog {
  final BuildContext context;
  final DialogBuilder builder;
  final bool barrierDismissible;
  final Completer<dynamic> completer;

  _QueuedDialog({
    required this.context,
    required this.builder,
    required this.barrierDismissible,
    required this.completer,
  });
}
