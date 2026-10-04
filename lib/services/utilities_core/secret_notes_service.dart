import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Secret notes service — delegates to Firestore for cloud-synced,
/// per-user, PIN-locked storage. Public API is unchanged so existing UI works.
class SecretNotesService {
  SecretNotesService._();

  // ── PIN ────────────────────────────────────────────────────────────────────

  static Future<bool> hasPin() => FirestoreService().hasPin();

  static Future<void> setPin(String pin) => FirestoreService().setPin(pin);

  static Future<bool> verifyPin(String pin) =>
      FirestoreService().verifyPin(pin);

  /// Removes the stored PIN hash.
  ///
  /// The UI calls this without a `try`/`catch`, so a failure is reported through
  /// [AppLogger] instead of being rethrown as an unhandled async error. The
  /// write itself is queued by the Firestore offline cache when there is no
  /// connectivity, so nothing is lost by returning normally.
  static Future<void> clearPin() async {
    try {
      final String? uid = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        AppLogger.warn(
          'SecretNotes',
          'clearPin skipped — no authenticated user',
        );
        return;
      }
      await FirebaseFirestore.instance
          .collection('vault')
          .doc(uid)
          .update(<String, Object?>{'pin': FieldValue.delete()});
    } catch (e, st) {
      AppLogger.error('SecretNotes', 'clearPin failed', e, st);
    }
  }

  // ── Notes ──────────────────────────────────────────────────────────────────

  static Future<List<Map<String, String>>> getAllNotes() =>
      FirestoreService().getSecretNotes();

  static Future<void> saveNote(String title, String content) =>
      FirestoreService().saveSecretNote(title, content);

  static Future<void> deleteNote(String id) =>
      FirestoreService().deleteSecretNote(id);

  static Future<void> clearAll() => FirestoreService().clearSecretNotes();
}