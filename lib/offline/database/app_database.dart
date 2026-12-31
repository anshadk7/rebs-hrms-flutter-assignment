import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data/model/attendance_model.dart';

class AppDatabase {
  AppDatabase(this._db);

  final Database _db;

  static Future<AppDatabase> open({DatabaseFactory? factory, String? path}) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), 'rebs_hrms.db');
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE cache (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE attendance_events (
              event_id TEXT PRIMARY KEY,
              type TEXT NOT NULL,
              timestamp TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL,
              work_date TEXT NOT NULL,
              sync_status TEXT NOT NULL,
              message TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    return AppDatabase(db);
  }

  Future<void> putCache(String key, Object value) async {
    await _db.insert(
      'cache',
      {'key': key, 'value': jsonEncode(value)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<dynamic> getCache(String key) async {
    final rows = await _db.query('cache', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value']! as String);
  }

  Future<void> upsertEvent(AttendanceEvent event) async {
    await _db.insert(
      'attendance_events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AttendanceEvent>> events() async {
    final rows = await _db.query(
      'attendance_events',
      orderBy: 'timestamp ASC',
    );
    return rows.map(AttendanceEvent.fromMap).toList();
  }

  Future<List<AttendanceEvent>> pendingEvents() async {
    final rows = await _db.query(
      'attendance_events',
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.pending.name],
      orderBy: 'timestamp ASC',
    );
    return rows.map(AttendanceEvent.fromMap).toList();
  }

  Future<void> putSetting(String key, String value) async {
    await _db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> close() => _db.close();
}
