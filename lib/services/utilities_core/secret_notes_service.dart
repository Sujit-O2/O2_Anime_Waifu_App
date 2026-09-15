import 'dart:io' show Platform;

import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Secret notes service — delegates to Firestore for cloud-synced,
/// per-user, PIN-locked storage. Public API is unchanged so existing UI works.
class SecretNotesService {
  // ── PIN ────────────────────────────────────────────────────────────────────

  static Future<bool> hasPin() => FirestoreService().hasPin();

  static Future<void> setPin(String pin) => FirestoreService().setPin(pin);

  static Future<bool> verifyPin(String pin) =>
      FirestoreService().verifyPin(pin);

  static Future<void> clearPin() async {
    if (Platform.isLinux) return;
    try {
      await FirebaseFirestore.instance
          .collection('vault')
          .doc(FirebaseAuth.instance.currentUser?.uid ?? '')
          .update({'pin': FieldValue.delete()});
    } catch (e) {
      if (kDebugMode) debugPrint('[SecretNotes] clearPin failed: $e');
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


