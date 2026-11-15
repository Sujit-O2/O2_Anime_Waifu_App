// C67 — App permissions & consent management.
//
// Centralises all permission requests behind a single gateway with
// user-friendly rationale strings and graceful degradation on denial.

library;

import 'package:permission_handler/permission_handler.dart';

import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'PermissionManager';

// ---------------------------------------------------------------------------
// AppPermission enum
// ---------------------------------------------------------------------------

/// Permissions the app may request.
enum AppPermission {
  microphone,
  notifications,
  storage,
  location,
  contacts,
  camera,
}

// ---------------------------------------------------------------------------
// PermissionManager singleton
// ---------------------------------------------------------------------------

/// C67 — Single choke-point for all runtime permission requests.
///
/// Uses [permission_handler] to abstract over platform differences.
/// Every call is logged and never crashes the caller on denial.
class PermissionManager {
  PermissionManager._();
  static final PermissionManager instance = PermissionManager._();

  // ─── Mapping helpers ────────────────────────────────────────────────────

  Permission _toHandler(AppPermission p) {
    switch (p) {
      case AppPermission.microphone:
        return Permission.microphone;
      case AppPermission.notifications:
        return Permission.notification;
      case AppPermission.storage:
        return Permission.storage;
      case AppPermission.location:
        return Permission.location;
      case AppPermission.contacts:
        return Permission.contacts;
      case AppPermission.camera:
        return Permission.camera;
    }
  }

  // ─── Public API ──────────────────────────────────────────────────────────

  /// Checks the current status of every [AppPermission] at once.
  Future<Map<AppPermission, PermissionStatus>> checkAll() async {
    final result = <AppPermission, PermissionStatus>{};
    for (final p in AppPermission.values) {
      try {
        result[p] = await _toHandler(p).status;
      } catch (e, st) {
        AppLogger.error(_tag, 'checkAll failed for ${p.name}', e, st);
        result[p] = PermissionStatus.denied;
      }
    }
    AppLogger.debug(_tag, 'checkAll: $result');
    return result;
  }

  /// Requests [permission] from the OS.
  ///
  /// Returns the resulting [PermissionStatus].
  Future<PermissionStatus> request(AppPermission permission) async {
    try {
      // Serialized: permission_handler rejects overlapping requests.
      final status = await PermissionRequestQueue.run(
        () => _toHandler(permission).request(),
      );
      AppLogger.info(
          _tag, 'Permission ${permission.name}: ${status.name}');
      return status;
    } catch (e, st) {
      AppLogger.error(_tag, 'request failed for ${permission.name}', e, st);
      return PermissionStatus.denied;
    }
  }

  /// Returns a user-friendly explanation for why [permission] is needed.
  String explain(AppPermission permission) {
    switch (permission) {
      case AppPermission.microphone:
        return 'The microphone is needed so you can talk to your companion '
            'hands-free using voice commands and wake-word detection.';
      case AppPermission.notifications:
        return 'Notifications let your companion reach out to you with '
            'proactive messages, reminders, and emotional check-ins.';
      case AppPermission.storage:
        return 'Storage access is needed to save images, audio clips, and '
            'conversation exports to your device.';
      case AppPermission.location:
        return 'Location is used to provide weather updates and '
            'context-aware greetings. It is never shared with third parties.';
      case AppPermission.contacts:
        return 'Contact access lets your companion help you send messages '
            'or emails by recognising names you mention by voice.';
      case AppPermission.camera:
        return 'The camera is used for QR code scanning and optional '
            'profile photo capture.';
    }
  }

  /// Returns true if [permission] is permanently denied (user selected
  /// "Don't ask again").
  Future<bool> isDeniedPermanently(AppPermission permission) async {
    try {
      return await _toHandler(permission).isPermanentlyDenied;
    } catch (e, st) {
      AppLogger.error(
          _tag, 'isDeniedPermanently check failed for ${permission.name}', e, st);
      return false;
    }
  }

  /// Opens the app's system settings page so the user can manually
  /// grant permissions that were permanently denied.
  Future<void> openSettings() async {
    try {
      final opened = await openAppSettings();
      if (!opened) {
        AppLogger.warn(_tag, 'openAppSettings() returned false — '
            'could not open settings page.');
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'openSettings failed', e, st);
    }
  }
}
