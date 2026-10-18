import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/services/profile/profile_context_builder.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();
  static const _uuid = Uuid();
  Database? _database;
  AICompanionProfile? _activeProfileCache;
  bool _activeProfileResolved = false;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    final path = p.join(await getDatabasesPath(), 'ai_companion_profiles.db');
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''CREATE TABLE profiles (
          id TEXT PRIMARY KEY, name TEXT NOT NULL, persona_id TEXT NOT NULL,
          gender TEXT NOT NULL, personality TEXT NOT NULL, behavior TEXT NOT NULL,
          voice TEXT NOT NULL, theme TEXT NOT NULL, created_at INTEGER NOT NULL,
          last_used_at INTEGER NOT NULL, affection INTEGER NOT NULL,
          playfulness INTEGER NOT NULL, jealousy INTEGER NOT NULL, trust INTEGER NOT NULL,
          dependency INTEGER NOT NULL, custom_traits TEXT NOT NULL DEFAULT '{}'
        )''');
        await db.execute('''CREATE TABLE app_preferences (
          key TEXT PRIMARY KEY, value TEXT NOT NULL
        )''');
        await db.execute('''CREATE TABLE profile_memories (
          id INTEGER PRIMARY KEY AUTOINCREMENT, profile_id TEXT NOT NULL,
          memory_type TEXT NOT NULL, content TEXT NOT NULL, importance INTEGER NOT NULL DEFAULT 5,
          created_at INTEGER NOT NULL, FOREIGN KEY(profile_id) REFERENCES profiles(id) ON DELETE CASCADE
        )''');
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _database!;
  }

  Future<List<AICompanionProfile>> getAllProfiles() async {
    final rows = await (await _db).query(
      'profiles',
      orderBy: 'last_used_at DESC',
    );
    return rows.map(AICompanionProfile.fromMap).toList();
  }

  Future<AICompanionProfile?> getProfile(String id) async {
    final rows = await (await _db).query(
      'profiles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : AICompanionProfile.fromMap(rows.first);
  }

  /// Resolves the persisted active profile for services that do not have a
  /// widget BuildContext (for example, shared AI and consciousness services).
  Future<AICompanionProfile?> getActiveProfile() async {
    if (_activeProfileResolved) return _activeProfileCache;
    final id = await getPreference('last_active_profile_id');
    _activeProfileCache = id == null || id.isEmpty
        ? null
        : await getProfile(id);
    _activeProfileResolved = true;
    return _activeProfileCache;
  }

  Future<String?> getActiveConversationStyle() async {
    final profile = await getActiveProfile();
    return profile == null
        ? null
        : ProfileContextBuilder.buildConversationStyle(profile);
  }

  Future<AICompanionProfile> createProfile({
    required String name,
    required String personaId,
    CompanionGender gender = CompanionGender.female,
    CompanionPersonality personality = CompanionPersonality.deredere,
    CompanionBehavior behavior = CompanionBehavior.romantic,
    CompanionVoice voice = CompanionVoice.appDefault,
    CompanionTheme theme = CompanionTheme.zeroTwoPink,
    int affection = 50,
    int playfulness = 50,
    int jealousy = 30,
    int trust = 50,
    int dependency = 40,
  }) async {
    final now = DateTime.now();
    final profile = AICompanionProfile(
      id: _uuid.v4(),
      name: name.trim(),
      personaId: personaId,
      gender: gender,
      personality: personality,
      behavior: behavior,
      voice: voice,
      theme: theme,
      createdAt: now,
      lastUsedAt: now,
      affection: affection,
      playfulness: playfulness,
      jealousy: jealousy,
      trust: trust,
      dependency: dependency,
    );
    await (await _db).insert('profiles', profile.toMap());
    return profile;
  }

  Future<void> updateProfile(AICompanionProfile profile) async {
    await (await _db).update(
      'profiles',
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [profile.id],
    );
    if (_activeProfileCache?.id == profile.id) {
      _activeProfileCache = profile;
    }
  }

  Future<void> deleteProfile(String id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'profile_memories',
        where: 'profile_id = ?',
        whereArgs: [id],
      );
      await txn.delete('profiles', where: 'id = ?', whereArgs: [id]);
    });
    final active = await getPreference('last_active_profile_id');
    if (active == id) await setPreference('last_active_profile_id', '');
  }

  Future<int> addMemory({
    required String profileId,
    required String type,
    required String content,
    int importance = 5,
  }) async => (await _db).insert('profile_memories', {
    'profile_id': profileId,
    'memory_type': type,
    'content': content,
    'importance': importance.clamp(1, 10),
    'created_at': DateTime.now().millisecondsSinceEpoch,
  });

  Future<List<Map<String, Object?>>> getMemories(String profileId) async =>
      (await _db).query(
        'profile_memories',
        where: 'profile_id = ?',
        whereArgs: [profileId],
        orderBy: 'importance DESC, created_at DESC',
      );

  Future<void> deleteMemory(int id) async =>
      (await _db).delete('profile_memories', where: 'id = ?', whereArgs: [id]);

  Future<void> clearAll() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('profile_memories');
      await txn.delete('profiles');
      await txn.delete('app_preferences');
    });
    _activeProfileCache = null;
    _activeProfileResolved = true;
  }

  Future<String?> getPreference(String key) async {
    final rows = await (await _db).query(
      'app_preferences',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setPreference(String key, String value) async {
    await (await _db).insert('app_preferences', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    if (key == 'last_active_profile_id') {
      _activeProfileResolved = false;
      _activeProfileCache = null;
    }
  }
}
