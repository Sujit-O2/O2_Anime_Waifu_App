// C72 — Notification & wake-word permissions edge cases.
//
// Handles the full rationale-first flow for microphone and notification
// permissions, including the "permanently denied" edge case and the
// restricted-profile capability check for wake-word functionality.

library;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';

const String _tag = 'AudioPermissionGuard';

// ---------------------------------------------------------------------------
// AudioPermissionGuard singleton
// ---------------------------------------------------------------------------

/// C72 — Permission guard specialised for audio (mic) and notifications.
///
/// Wraps [permission_handler] with user-friendly rationale dialogs so
/// the app never requests sensitive permissions without context.
class AudioPermissionGuard {
  AudioPermissionGuard._();
  static final AudioPermissionGuard instance = AudioPermissionGuard._();

  // ─── Microphone ──────────────────────────────────────────────────────────

  /// Returns `true` when microphone permission is currently granted.
  Future<bool> checkMicrophonePermission() async {
    try {
      final status = await Permission.microphone.status;
      AppLogger.debug(_tag, 'Microphone status: ${status.name}');
      return status.isGranted;
    } catch (e, st) {
      AppLogger.error(_tag, 'checkMicrophonePermission failed', e, st);
      return false;
    }
  }

  /// Requests microphone permission, showing a rationale dialog if the
  /// user previously denied the request.
  ///
  /// Returns `true` if permission is granted after the request.
  Future<bool> requestMicrophoneWithRationale(BuildContext context) async {
    try {
      final status = await Permission.microphone.status;

      if (status.isGranted) return true;

      if (status.isDenied) {
        // Show rationale before re-requesting.
        if (!context.mounted) return false;
        final proceed = await _showRationaleDialog(
          context,
          title: 'Microphone Access',
          message:
              'Your companion needs the microphone to hear you speak. '
              'Without it, voice commands and wake-word detection will not work.',
          icon: Icons.mic,
        );
        if (!proceed) {
          AppLogger.info(_tag, 'User declined microphone rationale.');
          return false;
        }
      }

      if (status.isPermanentlyDenied) {
        if (context.mounted) {
          showPermissionDeniedDialog(context, 'Microphone');
        }
        return false;
      }

      final result = await PermissionRequestQueue.run(
        () => Permission.microphone.request(),
      );
      AppLogger.info(_tag, 'Microphone permission result: ${result.name}');
      return result.isGranted;
    } catch (e, st) {
      AppLogger.error(_tag, 'requestMicrophoneWithRationale failed', e, st);
      return false;
    }
  }

  // ─── Notifications ───────────────────────────────────────────────────────

  /// Returns `true` when notification permission is currently granted.
  ///
  /// On Android < 13 this always returns `true` (permission is implicit).
  Future<bool> checkNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      AppLogger.debug(_tag, 'Notification status: ${status.name}');
      return status.isGranted;
    } catch (e, st) {
      AppLogger.error(_tag, 'checkNotificationPermission failed', e, st);
      return false;
    }
  }

  /// Requests notification permission, showing a rationale dialog first.
  ///
  /// Returns `true` if permission is granted.
  Future<bool> requestNotificationPermission(BuildContext context) async {
    try {
      final status = await Permission.notification.status;

      if (status.isGranted) return true;

      if (status.isDenied) {
        if (!context.mounted) return false;
        final proceed = await _showRationaleDialog(
          context,
          title: 'Enable Notifications',
          message:
              'Notifications allow your companion to send you proactive '
              'messages, reminders, and emotional check-ins even when the '
              'app is in the background.',
          icon: Icons.notifications_active,
        );
        if (!proceed) {
          AppLogger.info(_tag, 'User declined notification rationale.');
          return false;
        }
      }

      if (status.isPermanentlyDenied) {
        if (context.mounted) {
          showPermissionDeniedDialog(context, 'Notifications');
        }
        return false;
      }

      final result = await PermissionRequestQueue.run(
        () => Permission.notification.request(),
      );
      AppLogger.info(
          _tag, 'Notification permission result: ${result.name}');
      return result.isGranted;
    } catch (e, st) {
      AppLogger.error(_tag, 'requestNotificationPermission failed', e, st);
      return false;
    }
  }

  // ─── Wake-word capability ────────────────────────────────────────────────

  /// Returns `true` when the device is capable of wake-word detection.
  ///
  /// Requirements:
  ///  • Microphone permission granted.
  ///  • Not running in a restricted Android work profile (checked by
  ///    [RestrictedEnvironmentHandler] at the call site).
  Future<bool> isWakeWordCapable() async {
    final hasMic = await checkMicrophonePermission();
    if (!hasMic) {
      AppLogger.debug(_tag, 'isWakeWordCapable: false — no mic permission');
      return false;
    }
    // Restricted profile check is delegated to RestrictedEnvironmentHandler
    // at the integration point; here we confirm only the permission layer.
    return true;
  }

  // ─── Denial dialog ───────────────────────────────────────────────────────

  /// Shows a friendly dialog explaining that [feature] permission was
  /// permanently denied and directing the user to system settings.
  void showPermissionDeniedDialog(BuildContext context, String feature) {
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_outline, size: 40),
        title: Text('$feature Permission Required'),
        content: Text(
          'You previously denied $feature access and selected '
          '"Don\'t ask again".\n\n'
          'To enable it, open System Settings → Apps → O2 Waifu → Permissions '
          'and grant $feature manually.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // ─── Private helpers ─────────────────────────────────────────────────────

  /// Shows a rationale dialog and returns `true` if the user accepted.
  Future<bool> _showRationaleDialog(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
  }) async {
    if (!context.mounted) return false;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(icon, size: 40),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
