/// AM10 — Share helper (share_plus with graceful fallback).
///
/// `share_plus` is a declared dependency, so this is a thin wrapper that
/// truncates overlong text, supports an optional subject, and surfaces
/// failures to the caller instead of throwing from UI code.
library;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/app_ui_constants.dart';
import 'package:share_plus/share_plus.dart';

abstract final class ShareHelper {
  static const String _tag = 'ShareHelper';

  /// Share plain [text] (optionally with [subject]).
  /// Returns true when the platform sheet was invoked.
  static Future<bool> shareText(String text, {String? subject}) async {
    final clipped = text.length > AppLimits.maxShareLength
        ? text.substring(0, AppLimits.maxShareLength)
        : text;
    try {
      await Share.share(clipped, subject: subject);
      return true;
    } catch (e, st) {
      AppLogger.warn(_tag, 'shareText failed: $e', e, st);
      return false;
    }
  }

  /// Share a search result / content triple used by list screens.
  static Future<bool> shareResult({
    required String title,
    required String snippet,
    String? uri,
  }) {
    final buf = StringBuffer(title);
    if (snippet.isNotEmpty) buf.write('\n$snippet');
    if (uri != null && uri.isNotEmpty) buf.write('\n$uri');
    return shareText(buf.toString(), subject: title);
  }
}
