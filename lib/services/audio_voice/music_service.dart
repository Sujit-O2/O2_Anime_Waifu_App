import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:url_launcher/url_launcher.dart';

/// Opens Spotify or the default music player using Android intents or Linux commands.
class MusicService {
  /// Tries to start Spotify with the given search query.
  /// Falls back to opening the default music app.
  static Future<String> playMusic(String query) async {
    if (!Platform.isAndroid && !Platform.isLinux) {
      return 'Music integration is Android/Linux only.';
    }
    if (Platform.isAndroid) {
      try {
        final intent = AndroidIntent(
          action: 'android.intent.action.VIEW',
          data: 'spotify:search:${Uri.encodeComponent(query)}',
          package: 'com.spotify.music',
        );
        await intent.launch();
        return 'Opening Spotify to search: **$query**';
      } catch (e) {
        if (kDebugMode) debugPrint('Spotify intent failed: $e');
        try {
          const fallback = AndroidIntent(
            action: 'android.intent.action.MUSIC_PLAYER',
          );
          await fallback.launch();
          return 'Opened your music player! (Spotify not found, try installing it)';
        } catch (e2) {
          if (kDebugMode) debugPrint('Music fallback failed: $e2');
          return "Couldn't open a music player. Do you have Spotify or a music app installed?";
        }
      }
    }
    // Linux: try spotify URI via url_launcher, fallback to xdg-open
    try {
      final spotifyUri = Uri.parse(
          'spotify:search:${Uri.encodeComponent(query)}');
      if (await canLaunchUrl(spotifyUri)) {
        await launchUrl(spotifyUri);
        return 'Opening Spotify to search: **$query**';
      }
      // Fallback: open Spotify web search via xdg-open
      final process = await Process.run('xdg-open', [
        'https://open.spotify.com/search/${Uri.encodeComponent(query)}',
      ]);
      if (process.exitCode == 0) {
        return 'Opening Spotify web to search: **$query**';
      }
      return "Couldn't open Spotify. Do you have Spotify installed?";
    } catch (e) {
      if (kDebugMode) debugPrint('Linux Spotify failed: $e');
      return "Couldn't open a music player. Do you have Spotify or a music app installed?";
    }
  }
}


