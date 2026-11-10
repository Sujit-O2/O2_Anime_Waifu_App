import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// LauncherMemoryService — SQLite-backed memory for the O2 Launcher.
///
/// Stores user preferences, habits, app usage, conversation context,
/// and personalized data that the AI uses to provide contextual responses.
class LauncherMemoryService {
  LauncherMemoryService._();
  static final LauncherMemoryService instance = LauncherMemoryService._();

  Database? _db;
  bool _initialized = false;

  // ── Initialization ──────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'o2_launcher_memory.db');

    _db = await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    _initialized = true;
    AppLogger.info('LauncherMemory', 'Memory service initialized');
  }

  Future<void> _onCreate(Database db, int version) async {
    // User preferences
    await db.execute('''
      CREATE TABLE preferences (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // App usage tracking
    await db.execute('''
      CREATE TABLE app_usage (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        package_name TEXT NOT NULL,
        app_name TEXT NOT NULL,
        usage_count INTEGER DEFAULT 1,
        last_used INTEGER NOT NULL,
        first_used INTEGER NOT NULL
      )
    ''');

    // User memories (things the AI remembers about the user)
    await db.execute('''
      CREATE TABLE memories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        content TEXT NOT NULL,
        importance REAL DEFAULT 0.5,
        created_at INTEGER NOT NULL,
        last_accessed INTEGER NOT NULL,
        access_count INTEGER DEFAULT 1
      )
    ''');

    // Habits and routines
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        frequency TEXT NOT NULL,
        target_time TEXT,
        created_at INTEGER NOT NULL,
        last_completed INTEGER,
        streak INTEGER DEFAULT 0
      )
    ''');

    // Quick actions (user-customized shortcuts)
    await db.execute('''
      CREATE TABLE quick_actions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        action_type TEXT NOT NULL,
        action_data TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        sort_order INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    // Widget interaction analytics
    await db.execute('''
      CREATE TABLE widget_analytics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        widget_id TEXT NOT NULL,
        action TEXT NOT NULL,
        tap_count INTEGER DEFAULT 1,
        last_tapped INTEGER NOT NULL,
        first_tapped INTEGER NOT NULL,
        UNIQUE(widget_id, action)
      )
    ''');

    // Time-of-day app usage (for smart suggestions)
    await db.execute('''
      CREATE TABLE app_hourly (
        package_name TEXT NOT NULL,
        app_name TEXT NOT NULL,
        hour INTEGER NOT NULL,
        count INTEGER DEFAULT 1,
        PRIMARY KEY (package_name, hour)
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS widget_analytics (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          widget_id TEXT NOT NULL,
          action TEXT NOT NULL,
          tap_count INTEGER DEFAULT 1,
          last_tapped INTEGER NOT NULL,
          first_tapped INTEGER NOT NULL,
          UNIQUE(widget_id, action)
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_hourly (
          package_name TEXT NOT NULL,
          app_name TEXT NOT NULL,
          hour INTEGER NOT NULL,
          count INTEGER DEFAULT 1,
          PRIMARY KEY (package_name, hour)
        )
      ''');
    }
  }

  // ── Preferences ─────────────────────────────────────────────────────

  Future<void> setPreference(String key, String value) async {
    final db = _db;
    if (db == null) return;
    await db.insert('preferences', {
      'key': key,
      'value': value,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getPreference(String key) async {
    final db = _db;
    if (db == null) return null;
    final result = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (result.isEmpty) return null;
    return result.first['value']?.toString();
  }

  Future<Map<String, String>> getAllPreferences() async {
    final db = _db;
    if (db == null) return {};
    final results = await db.query('preferences');
    return {
      for (final row in results)
        if (row['key'] != null)
          row['key'].toString(): row['value']?.toString() ?? '',
    };
  }

  Future<void> removePreference(String key) async {
    final db = _db;
    if (db == null) return;
    await db.delete('preferences', where: 'key = ?', whereArgs: [key]);
  }

  // ── App Usage ───────────────────────────────────────────────────────

  Future<void> recordAppUsage(String packageName, String appName) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;

    final existing = await db.query(
      'app_usage',
      where: 'package_name = ?',
      whereArgs: [packageName],
    );

    if (existing.isNotEmpty) {
      await db.update(
        'app_usage',
        {
          'usage_count': ((existing.first['usage_count'] as num?)?.toInt() ?? 0) + 1,
          'last_used': now,
        },
        where: 'package_name = ?',
        whereArgs: [packageName],
      );
    } else {
      await db.insert('app_usage', {
        'package_name': packageName,
        'app_name': appName,
        'usage_count': 1,
        'last_used': now,
        'first_used': now,
      });
    }
  }

  Future<List<Map<String, dynamic>>> getFrequentApps({int limit = 6}) async {
    final db = _db;
    if (db == null) return [];
    return await db.query(
      'app_usage',
      orderBy: 'usage_count DESC',
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> getRecentApps({int limit = 6}) async {
    final db = _db;
    if (db == null) return [];
    return await db.query(
      'app_usage',
      orderBy: 'last_used DESC',
      limit: limit,
    );
  }

  /// Record an app launch: updates overall usage AND the time-of-day model
  /// used by smart suggestions. Call this whenever the user opens an app
  /// from the launcher.
  Future<void> recordAppOpen(String packageName, String appName) async {
    if (packageName.isEmpty) return;
    await recordAppUsage(packageName, appName);
    final db = _db;
    if (db == null) return;
    final hour = DateTime.now().hour;
    final existing = await db.query(
      'app_hourly',
      where: 'package_name = ? AND hour = ?',
      whereArgs: [packageName, hour],
    );
    if (existing.isNotEmpty) {
      await db.update(
        'app_hourly',
        {
          'count': ((existing.first['count'] as num?)?.toInt() ?? 0) + 1,
          'app_name': appName,
        },
        where: 'package_name = ? AND hour = ?',
        whereArgs: [packageName, hour],
      );
    } else {
      await db.insert('app_hourly', {
        'package_name': packageName,
        'app_name': appName,
        'hour': hour,
        'count': 1,
      });
    }
  }

  /// Apps most used around [hour] (includes the neighbouring hours so the
  /// model is robust early on), highest score first.
  Future<List<Map<String, dynamic>>> getHourlySuggestions(
    int hour, {
    int limit = 8,
  }) async {
    final db = _db;
    if (db == null) return [];
    final hours = [(hour + 23) % 24, hour, (hour + 1) % 24];
    final placeholders = List.filled(hours.length, '?').join(',');
    return await db.rawQuery(
      'SELECT package_name, app_name, SUM(count) as score '
      'FROM app_hourly WHERE hour IN ($placeholders) '
      'GROUP BY package_name ORDER BY score DESC LIMIT ?',
      [...hours, limit],
    );
  }

  // ── Memories ────────────────────────────────────────────────────────

  Future<void> saveMemory({
    required String category,
    required String content,
    double importance = 0.5,
  }) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert('memories', {
      'category': category,
      'content': content,
      'importance': importance,
      'created_at': now,
      'last_accessed': now,
      'access_count': 1,
    });
  }

  Future<List<Map<String, dynamic>>> getMemories({
    String? category,
    int limit = 50,
  }) async {
    final db = _db;
    if (db == null) return [];

    if (category != null) {
      return await db.query(
        'memories',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'importance DESC, last_accessed DESC',
        limit: limit,
      );
    }

    return await db.query(
      'memories',
      orderBy: 'importance DESC, last_accessed DESC',
      limit: limit,
    );
  }

  Future<void> accessMemory(int id) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.rawUpdate(
      'UPDATE memories SET last_accessed = ?, access_count = access_count + 1 WHERE id = ?',
      [now, id],
    );
  }

  Future<void> deleteMemory(int id) async {
    final db = _db;
    if (db == null) return;
    await db.delete('memories', where: 'id = ?', whereArgs: [id]);
  }

  /// Build a memory prompt block for the AI system prompt.
  Future<String> buildMemoryPromptBlock() async {
    final memories = await getMemories(limit: 20);
    if (memories.isEmpty) return '';

    final buf = StringBuffer();
    buf.writeln('(Launcher Memory) Things I know about the user:');

    for (final mem in memories) {
      final category = mem['category']?.toString() ?? 'general';
      final content = mem['content']?.toString() ?? '';
      buf.writeln('- [$category] $content');
    }

    return buf.toString();
  }

  // ── Habits ──────────────────────────────────────────────────────────

  Future<void> addHabit({
    required String name,
    String? description,
    required String frequency,
    String? targetTime,
  }) async {
    final db = _db;
    if (db == null) return;
    await db.insert('habits', {
      'name': name,
      'description': description,
      'frequency': frequency,
      'target_time': targetTime,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, dynamic>>> getHabits() async {
    final db = _db;
    if (db == null) return [];
    return await db.query('habits', orderBy: 'created_at DESC');
  }

  Future<void> completeHabit(int id) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await db.rawQuery('SELECT streak FROM habits WHERE id = ?', [
      id,
    ]);
    if (rows.isEmpty) return; // habit no longer exists
    final streak = ((rows.first['streak'] as num?)?.toInt() ?? 0) + 1;
    await db.update(
      'habits',
      {'last_completed': now, 'streak': streak},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Quick Actions ───────────────────────────────────────────────────

  Future<void> addQuickAction({
    required String label,
    required String actionType,
    required String actionData,
    required int iconCode,
  }) async {
    final db = _db;
    if (db == null) return;
    final maxOrder = await db
        .rawQuery('SELECT MAX(sort_order) as max_order FROM quick_actions')
        .then((r) => (r.first['max_order'] as num?)?.toInt() ?? 0);

    await db.insert('quick_actions', {
      'label': label,
      'action_type': actionType,
      'action_data': actionData,
      'icon_code': iconCode,
      'sort_order': maxOrder + 1,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, dynamic>>> getQuickActions() async {
    final db = _db;
    if (db == null) return [];
    return await db.query('quick_actions', orderBy: 'sort_order ASC');
  }

  Future<void> removeQuickAction(int id) async {
    final db = _db;
    if (db == null) return;
    await db.delete('quick_actions', where: 'id = ?', whereArgs: [id]);
  }

  // ── Widget Analytics ──────────────────────────────────────────────

  Future<void> trackWidgetInteraction(String widgetId, String action) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;

    final existing = await db.query(
      'widget_analytics',
      where: 'widget_id = ? AND action = ?',
      whereArgs: [widgetId, action],
    );

    if (existing.isNotEmpty) {
      await db.update(
        'widget_analytics',
        {
          'tap_count':
              ((existing.first['tap_count'] as num?)?.toInt() ?? 0) + 1,
          'last_tapped': now,
        },
        where: 'widget_id = ? AND action = ?',
        whereArgs: [widgetId, action],
      );
    } else {
      await db.insert('widget_analytics', {
        'widget_id': widgetId,
        'action': action,
        'tap_count': 1,
        'last_tapped': now,
        'first_tapped': now,
      });
    }
  }

  Future<List<Map<String, dynamic>>> getWidgetAnalytics({
    String? widgetId,
    int limit = 50,
  }) async {
    final db = _db;
    if (db == null) return [];
    if (widgetId != null) {
      return await db.query(
        'widget_analytics',
        where: 'widget_id = ?',
        whereArgs: [widgetId],
        orderBy: 'tap_count DESC',
        limit: limit,
      );
    }
    return await db.query(
      'widget_analytics',
      orderBy: 'tap_count DESC',
      limit: limit,
    );
  }

  Future<Map<String, int>> getWidgetTapSummary() async {
    final db = _db;
    if (db == null) return {};
    final results = await db.rawQuery(
      'SELECT widget_id, SUM(tap_count) as total FROM widget_analytics GROUP BY widget_id ORDER BY total DESC',
    );
    return {
      for (final row in results)
        if (row['widget_id'] != null)
          row['widget_id'].toString(): (row['total'] as num?)?.toInt() ?? 0,
    };
  }

  // ── Widget Order Persistence ───────────────────────────────────────

  Future<void> saveWidgetOrder(List<String> order) async {
    await setPreference('widget_order', order.join(','));
  }

  Future<List<String>> getWidgetOrder() async {
    final saved = await getPreference('widget_order');
    if (saved == null || saved.isEmpty) return [];
    return saved.split(',');
  }

  // ── Hidden Sections Persistence ──────────────────────────────────

  Future<void> saveHiddenSections(Set<String> sections) async {
    await setPreference('hidden_sections', sections.join(','));
  }

  Future<Set<String>> getHiddenSections() async {
    final saved = await getPreference('hidden_sections');
    if (saved == null || saved.isEmpty) return {};
    return saved.split(',').toSet();
  }

  // ── Cleanup ─────────────────────────────────────────────────────────

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _initialized = false;
  }
}
