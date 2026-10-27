import 'dart:convert';
import 'package:anime_waifu/models/companion/companion_plan.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class CompanionDatabase {
  static final CompanionDatabase instance = CompanionDatabase._();
  CompanionDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'o2_companion.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE companion_plans(
            id TEXT PRIMARY KEY,
            goal TEXT NOT NULL,
            reasoning TEXT,
            steps_json TEXT NOT NULL,
            status TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            origin TEXT,
            context_json TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE companion_audit(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            plan_id TEXT,
            step_id TEXT,
            action TEXT,
            message TEXT,
            timestamp INTEGER NOT NULL
          )
        ''');
        AppLogger.info('CompanionDB', 'Created o2_companion.db');
      },
    );
  }

  Future<void> savePlan(CompanionPlan plan) async {
    final db = await database;
    await db.insert(
      'companion_plans',
      {
        'id': plan.id,
        'goal': plan.goal,
        'reasoning': plan.reasoning,
        'steps_json': jsonEncode(plan.steps.map((e) => e.toJson()).toList()),
        'status': plan.status.name,
        'created_at': plan.createdAt.millisecondsSinceEpoch,
        'updated_at': plan.updatedAt.millisecondsSinceEpoch,
        'origin': plan.origin,
        'context_json': jsonEncode(plan.context),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<CompanionPlan?> getPlan(String id) async {
    final db = await database;
    final maps = await db.query('companion_plans', where: 'id = ?', whereArgs: [id], limit: 1);
    if (maps.isEmpty) return null;
    final m = maps.first;
    return CompanionPlan(
      id: m['id'] as String,
      goal: m['goal'] as String,
      reasoning: m['reasoning'] as String? ?? '',
      steps: (jsonDecode(m['steps_json'] as String) as List)
          .map((e) => CompanionStep.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      status: PlanStatus.values.firstWhere((e) => e.name == m['status']),
      createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      origin: m['origin'] as String?,
      context: jsonDecode(m['context_json'] as String? ?? '{}'),
    );
  }

  Future<List<CompanionPlan>> getActivePlans() async {
    final db = await database;
    final maps = await db.query(
      'companion_plans',
      where: 'status IN (?, ?, ?)',
      whereArgs: [PlanStatus.pending.name, PlanStatus.inProgress.name, PlanStatus.paused.name],
      orderBy: 'updated_at DESC',
    );
    return maps.map((m) {
      return CompanionPlan(
        id: m['id'] as String,
        goal: m['goal'] as String,
        reasoning: m['reasoning'] as String? ?? '',
        steps: (jsonDecode(m['steps_json'] as String) as List)
            .map((e) => CompanionStep.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        status: PlanStatus.values.firstWhere((e) => e.name == m['status']),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
        origin: m['origin'] as String?,
        context: jsonDecode(m['context_json'] as String? ?? '{}'),
      );
    }).toList();
  }

  Future<void> logAudit({String? planId, String? stepId, required String action, required String message}) async {
    final db = await database;
    await db.insert('companion_audit', {
      'plan_id': planId,
      'step_id': stepId,
      'action': action,
      'message': message,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, dynamic>>> getAudit({String? planId, int limit = 50}) async {
    final db = await database;
    if (planId != null) {
      return db.query('companion_audit', where: 'plan_id = ?', whereArgs: [planId], orderBy: 'timestamp DESC', limit: limit);
    }
    return db.query('companion_audit', orderBy: 'timestamp DESC', limit: limit);
  }
}
