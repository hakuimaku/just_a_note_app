import 'package:sqflite/sqflite.dart';

import '../models/todo_gamification.dart';
import 'database_helper.dart';

class TodoGamificationRepository {
  final DatabaseHelper _dbHelper;
  final Future<Database> Function()? _databaseProvider;

  TodoGamificationRepository({
    DatabaseHelper? dbHelper,
    this._databaseProvider,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Database> get _database =>
      _databaseProvider != null ? _databaseProvider() : _dbHelper.database;

  Future<TodoProgress> getProgress() async {
    final db = await _database;
    final rows = await db.query(
      DatabaseHelper.todoProgressTable,
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return const TodoProgress();
    return TodoProgress.fromMap(rows.first);
  }

  Future<void> saveProgress(TodoProgress progress) async {
    final db = await _database;
    final toSave = progress.copyWith(
      updatedAt: progress.updatedAt ?? DateTime.now(),
    );
    await db.insert(
      DatabaseHelper.todoProgressTable,
      toSave.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<UnlockedAchievement>> getUnlockedAchievements() async {
    final db = await _database;
    final rows = await db.query(
      DatabaseHelper.todoAchievementTable,
      orderBy: 'unlockedAt DESC',
    );
    return rows.map(UnlockedAchievement.fromMap).toList();
  }

  Future<void> unlockAchievements(
    List<UnlockedAchievement> achievements,
  ) async {
    if (achievements.isEmpty) return;
    final db = await _database;
    await db.transaction((txn) async {
      for (final achievement in achievements) {
        await txn.insert(
          DatabaseHelper.todoAchievementTable,
          achievement.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }
}
