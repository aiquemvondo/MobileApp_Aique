import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/reminder.dart';

class SqliteService {
  static const String _dbName = 'reminders_local.db';
  static const String _tableName = 'reminders';
  static const int _dbVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }

    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            eventId TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            location TEXT NOT NULL,
            timeInfo TEXT NOT NULL,
            userId TEXT NOT NULL,
            reminderTime TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE $_tableName ADD COLUMN reminderTime TEXT',
          );
        }
      },
    );
  }

  Future<void> upsertReminder(Reminder reminder) async {
    final db = await database;

    await db.insert(
      _tableName,
      reminder.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertReminders(List<Reminder> reminders) async {
    final db = await database;
    final batch = db.batch();

    for (final reminder in reminders) {
      batch.insert(
        _tableName,
        reminder.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<Reminder>> getRemindersForUser(String userId) async {
    final db = await database;

    final rows = await db.query(
      _tableName,
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'timeInfo ASC',
    );

    return rows.map(Reminder.fromJson).toList();
  }

  Future<Reminder?> getReminderById(String eventId, String userId) async {
    final db = await database;

    final rows = await db.query(
      _tableName,
      where: 'eventId = ? AND userId = ?',
      whereArgs: [eventId, userId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return Reminder.fromJson(rows.first);
  }

  Future<void> deleteReminder(String eventId, String userId) async {
    final db = await database;

    await db.delete(
      _tableName,
      where: 'eventId = ? AND userId = ?',
      whereArgs: [eventId, userId],
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
