import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

/// V6 — Mood config as const enum (low memory footprint, no per-build maps).
enum MoodType {
  happy('😄', 'Happy', 0xFF4CAF50),
  good('🙂', 'Good', 0xFF8BC34A),
  meh('😐', 'Meh', 0xFFFFEB3B),
  sad('😔', 'Sad', 0xFF2196F3),
  angry('😠', 'Angry', 0xFFF44336),
  tired('😴', 'Tired', 0xFF9C27B0);

  final String emoji;
  final String label;
  final int colorValue;
  const MoodType(this.emoji, this.label, this.colorValue);

  Color get color => Color(colorValue);

  /// V12 — WCAG-oriented readable text color on top of the mood color.
  /// Picks black/white whichever has higher contrast ratio.
  Color get readableTextColor {
    final bg = color;
    final lum = bg.computeLuminance();
    // Contrast vs white and vs black; pick the winner (>= 4.5 preferred).
    final cWhite = 1.05 / (lum + 0.05);
    final cBlack = (lum + 0.05) / 0.05;
    return cWhite >= cBlack ? Colors.white : Colors.black;
  }

  static MoodType? fromLabel(String? label) {
    if (label == null) return null;
    for (final m in MoodType.values) {
      if (m.label == label) return m;
    }
    return null;
  }

  static MoodType? fromIndex(int i) =>
      (i >= 0 && i < MoodType.values.length) ? MoodType.values[i] : null;
}

/// V1 — Repository: widget never touches Firestore directly.
/// V15 — Per-entry subcollection docs (avoids 1MB doc limit);
/// legacy single-doc JSON array is still read (migrated lazily).
/// V2 — Schema guard; V11 — adaptive timeout; V4 — offline retry queue;
/// V16 — AppLogger + Crashlytics (no debugPrint).
class MoodRepository {
  MoodRepository._();
  static final MoodRepository instance = MoodRepository._();

  static const String localKey = 'mood_entries';
  static const String pendingKey = 'mood_pending_sync_v1';
  static const String collection = 'mood';
  static const String subcollection = 'entries';
  static const int queryLimit = 300;

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get uid => _auth.currentUser?.uid;

  /// V11 — adaptive timeout: generous on slow networks, grows per attempt.
  Duration adaptiveTimeout(int attempt) {
    final secs = (5 + attempt * 3).clamp(5, 15);
    return Duration(seconds: secs);
  }

  void _report(Object e, StackTrace st, String op) {
    AppLogger.error('MoodRepository', '$op failed: $e', e, st);
    try {
      // TODO(Architecture): Migrate FirebaseCrashlytics.instance to DI
FirebaseCrashlytics.instance.recordError(e, st,
          reason: 'MoodRepository.$op', fatal: false);
    } catch (_, st) {
      // Crashlytics unavailable (tests / uninitialized) — AppLogger already kept it.
    }
  }

  /// V2 — tolerant single-entry parser. Returns null instead of throwing
  /// StateError/FormatException on schema drift.
  Map<String, dynamic>? parseEntry(dynamic raw) {
    try {
      if (raw is! Map) return null;
      final m = Map<String, dynamic>.from(raw);
      final time = m['time'];
      int timeMs;
      if (time is int) {
        timeMs = time;
      } else if (time is num) {
        timeMs = time.toInt();
      } else if (time is String) {
        timeMs = int.tryParse(time) ?? 0;
      } else if (time is Timestamp) {
        timeMs = time.millisecondsSinceEpoch;
      } else {
        return null;
      }
      if (timeMs <= 0) return null;
      final label = m['label']?.toString() ?? 'Unknown';
      final id =
          m['id']?.toString() ?? 'mood_${timeMs}_$label'.replaceAll(' ', '_');
      return {
        'id': id,
        'emoji': m['emoji']?.toString() ?? '😐',
        'label': label,
        'note': m['note']?.toString() ?? '',
        'time': timeMs,
      };
    } on StateError catch (e, st) {
      _report(e, st, 'parseEntry.state');
      return null;
    } on FormatException catch (e, st) {
      _report(e, st, 'parseEntry.format');
      return null;
    } catch (e, st) {
      _report(e, st, 'parseEntry');
      return null;
    }
  }

  List<Map<String, dynamic>> _sorted(
      List<Map<String, dynamic>> entries) {
    entries.sort(
        (a, b) => (b['time'] as int? ?? 0).compareTo(a['time'] as int? ?? 0));
    return entries;
  }

  Future<void> _saveLocal(List<Map<String, dynamic>> entries) async {
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(localKey, jsonEncode(entries));
    } catch (e, st) {
      _report(e, st, 'saveLocal');
    }
  }

  List<Map<String, dynamic>> loadLocal() {
    try {
      final raw = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(localKey) ?? '[]';
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final out = <Map<String, dynamic>>[];
      for (final e in decoded) {
        final p = parseEntry(e);
        if (p != null) out.add(p);
      }
      return _sorted(out);
    } on StateError catch (e, st) {
      _report(e, st, 'loadLocal.state');
      return [];
    } on FormatException catch (e, st) {
      _report(e, st, 'loadLocal.format');
      return [];
    } catch (e, st) {
      _report(e, st, 'loadLocal');
      return [];
    }
  }

  /// Load: subcollection first → legacy doc → local cache.
  Future<List<Map<String, dynamic>>> loadEntries() async {
    final id = uid;
    if (id != null) {
      // 1) Subcollection (V15).
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final snap = await _db
              .collection(collection)
              .doc(id)
              .collection(subcollection)
              .orderBy('time', descending: true)
              .limit(queryLimit)
              .get()
              .timeout(adaptiveTimeout(attempt));
          if (snap.docs.isNotEmpty) {
            final entries = <Map<String, dynamic>>[];
            for (final d in snap.docs) {
              try {
                final data = d.data();
                final p = parseEntry({...data, 'id': d.id});
                if (p != null) entries.add(p);
              } on StateError catch (e, st) {
                _report(e, st, 'loadEntries.docState');
              }
            }
            if (entries.isNotEmpty) {
              final sorted = _sorted(entries);
              unawaited(_saveLocal(sorted));
              return sorted;
            }
          }
          break; // empty → fall through to legacy, no retry needed
        } on TimeoutException catch (e, st) {
          _report(e, st, 'loadEntries.timeout.a$attempt');
          if (attempt == 1) break;
        } catch (e, st) {
          _report(e, st, 'loadEntries.sub');
          break;
        }
      }
      // 2) Legacy single-doc JSON array (V2 schema-guarded).
      try {
        final doc = await _db
            .collection(collection)
            .doc(id)
            .get()
            .timeout(adaptiveTimeout(0));
        if (doc.exists) {
          final data = doc.data();
          final raw = data?['entries'];
          List<dynamic>? decoded;
          if (raw is String && raw.isNotEmpty) {
            try {
              decoded = jsonDecode(raw) as List?;
            } on FormatException catch (e, st) {
              _report(e, st, 'loadEntries.legacyFormat');
            }
          } else if (raw is List) {
            decoded = raw;
          }
          if (decoded != null) {
            final entries = <Map<String, dynamic>>[];
            for (final e in decoded) {
              final p = parseEntry(e);
              if (p != null) entries.add(p);
            }
            if (entries.isNotEmpty) {
              final sorted = _sorted(entries);
              unawaited(_saveLocal(sorted));
              // Lazy migration to subcollections (best-effort, batched).
              unawaited(_migrateLegacy(sorted));
              return sorted;
            }
          }
        }
      } on StateError catch (e, st) {
        _report(e, st, 'loadEntries.state');
      } catch (e, st) {
        _report(e, st, 'loadEntries.legacy');
      }
    }
    // 3) Local fallback (offline-safe).
    return loadLocal();
  }

  Future<void> _migrateLegacy(List<Map<String, dynamic>> entries) async {
    final id = uid;
    if (id == null) return;
    try {
      final batch = _db.batch();
      final col =
          _db.collection(collection).doc(id).collection(subcollection);
      for (final e in entries.take(100)) {
        final docId = e['id']?.toString() ?? 'mood_${e['time']}';
        batch.set(
            col.doc(docId),
            {
              'emoji': e['emoji'],
              'label': e['label'],
              'note': e['note'],
              'time': e['time'],
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));
      }
      await batch.commit().timeout(adaptiveTimeout(1));
    } catch (e, st) {
      _report(e, st, 'migrateLegacy');
    }
  }

  Future<bool> saveEntry(Map<String, dynamic> entry) async {
    final parsed = parseEntry(entry);
    if (parsed == null) return false;
    // Local first (source of truth offline).
    final current = loadLocal();
    current.removeWhere((e) => e['id'] == parsed['id']);
    final updated = _sorted([parsed, ...current]);
    await _saveLocal(updated);
    final id = uid;
    if (id == null) return true;
    try {
      await _db
          .collection(collection)
          .doc(id)
          .collection(subcollection)
          .doc(parsed['id'].toString())
          .set({
            'emoji': parsed['emoji'],
            'label': parsed['label'],
            'note': parsed['note'],
            'time': parsed['time'],
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(adaptiveTimeout(0));
      await _db.collection(collection).doc(id).set(
          {'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true)).timeout(adaptiveTimeout(0));
      return true;
    } catch (e, st) {
      _report(e, st, 'saveEntry');
      await _enqueuePending({'op': 'set', 'entry': parsed});
      return true; // local persisted; cloud will retry (V4)
    }
  }

  Future<bool> updateEntry(String id, Map<String, dynamic> patch) async {
    final current = loadLocal();
    final idx = current.indexWhere((e) => e['id']?.toString() == id);
    if (idx < 0) return false;
    final merged = {...current[idx], ...patch, 'id': id};
    final parsed = parseEntry(merged);
    if (parsed == null) return false;
    current[idx] = parsed;
    await _saveLocal(_sorted(current));
    final u = uid;
    if (u == null) return true;
    try {
      await _db
          .collection(collection)
          .doc(u)
          .collection(subcollection)
          .doc(id)
          .set({
            'emoji': parsed['emoji'],
            'label': parsed['label'],
            'note': parsed['note'],
            'time': parsed['time'],
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(adaptiveTimeout(0));
      return true;
    } catch (e, st) {
      _report(e, st, 'updateEntry');
      await _enqueuePending({'op': 'set', 'entry': parsed});
      return true;
    }
  }

  Future<void> deleteEntry(String id) async {
    final current = loadLocal();
    current.removeWhere((e) => e['id']?.toString() == id);
    await _saveLocal(current);
    final u = uid;
    if (u == null) return;
    try {
      await _db
          .collection(collection)
          .doc(u)
          .collection(subcollection)
          .doc(id)
          .delete()
          .timeout(adaptiveTimeout(0));
    } catch (e, st) {
      _report(e, st, 'deleteEntry');
      await _enqueuePending({'op': 'del', 'id': id});
    }
  }

  Future<void> _enqueuePending(Map<String, dynamic> op) async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(pendingKey) ?? '[]';
      final list = (jsonDecode(raw) as List).toList();
      list.add(op);
      // Bound queue to avoid unbounded growth.
      while (list.length > 200) {
        list.removeAt(0);
      }
      await prefs.setString(pendingKey, jsonEncode(list));
    } catch (e, st) {
      _report(e, st, 'enqueuePending');
    }
  }

  /// V4 — retry offline queue with exponential backoff. Returns remaining count.
  Future<int> syncPending({int maxAttempts = 3}) async {
    final u = uid;
    if (u == null) return 0;
    List<dynamic> ops;
    try {
      final raw = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(pendingKey) ?? '[]';
      ops = (jsonDecode(raw) as List).toList();
    } catch (e, st) {
      _report(e, st, 'syncPending.read');
      return 0;
    }
    if (ops.isEmpty) return 0;
    final remaining = <dynamic>[];
    for (final op in ops) {
      bool ok = false;
      for (var a = 0; a < maxAttempts && !ok; a++) {
        try {
          final m = Map<String, dynamic>.from(op as Map);
          if (m['op'] == 'del') {
            await _db
                .collection(collection)
                .doc(u)
                .collection(subcollection)
                .doc(m['id'].toString())
                .delete()
                .timeout(adaptiveTimeout(a));
          } else {
            final entry = parseEntry(m['entry']);
            if (entry == null) {
              ok = true;
              break;
            }
            await _db
                .collection(collection)
                .doc(u)
                .collection(subcollection)
                .doc(entry['id'].toString())
                .set({
                  'emoji': entry['emoji'],
                  'label': entry['label'],
                  'note': entry['note'],
                  'time': entry['time'],
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true))
                .timeout(adaptiveTimeout(a));
          }
          ok = true;
        } on TimeoutException {
          await Future.delayed(Duration(seconds: 1 << ops.indexOf(op) % 4));
        } catch (e, st) {
          _report(e, st, 'syncPending.op');
          await Future.delayed(const Duration(seconds: 2));
        }
      }
      if (!ok) remaining.add(op);
    }
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(pendingKey, jsonEncode(remaining));
    } catch (e, st) {
      _report(e, st, 'syncPending.write');
    }
    return remaining.length;
  }
}
