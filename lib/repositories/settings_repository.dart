import 'package:sqflite/sqflite.dart';

import '../models/app_settings.dart';
import 'database_helper.dart';

// Bản chụp dữ liệu thô để Hoàn tác nhanh khi người dùng lỡ bấm Đặt lại dữ liệu
class AppDataSnapshot {
  final List<Map<String, Object?>> noteRows;
  final List<Map<String, Object?>> tagRows;
  final List<Map<String, Object?>> noteTagRows;
  final List<Map<String, Object?>> todoRows;
  final List<Map<String, Object?>> todoProgressRows;
  final List<Map<String, Object?>> todoAchievementRows;
  final AppSettings settings;

  const AppDataSnapshot({
    required this.noteRows,
    required this.tagRows,
    required this.noteTagRows,
    this.todoRows = const [],
    this.todoProgressRows = const [],
    this.todoAchievementRows = const [],
    required this.settings,
  });
}

class SettingsRepository {
  final DatabaseHelper _dbHelper;

  SettingsRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<AppSettings> getSettings() async {
    final db = await _dbHelper.database;
    final rows = await db.query(DatabaseHelper.settingsTable);
    if (rows.isEmpty) {
      return const AppSettings();
    }
    final map = <String, String>{
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
    return AppSettings.fromMap(map);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await _dbHelper.database;
    final map = settings.toMap()
      ..['settingsUpdatedAt'] = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (final entry in map.entries) {
        await txn.insert(DatabaseHelper.settingsTable, {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<DateTime?> getSettingsUpdatedAt() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseHelper.settingsTable,
      where: 'key = ?',
      whereArgs: ['settingsUpdatedAt'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['value'] as String);
  }

  Future<void> saveSettingsFromSync(
    AppSettings settings,
    DateTime updatedAt,
  ) async {
    final db = await _dbHelper.database;
    final map = settings.toMap()
      ..['settingsUpdatedAt'] = updatedAt.toIso8601String();
    await db.transaction((txn) async {
      for (final entry in map.entries) {
        await txn.insert(DatabaseHelper.settingsTable, {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<DateTime?> getLastSyncAt() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseHelper.settingsTable,
      where: 'key = ?',
      whereArgs: ['lastSyncAt'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['value'] as String);
  }

  Future<void> saveLastSyncAt(DateTime time) async {
    final db = await _dbHelper.database;
    await db.insert(DatabaseHelper.settingsTable, {
      'key': 'lastSyncAt',
      'value': time.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Chụp lại toàn bộ dữ liệu hiện tại rồi xóa sạch & tạo ghi chú mẫu trong CÙNG 1 transaction
  Future<AppDataSnapshot> resetAndCreateBackup(
    AppSettings currentSettings,
  ) async {
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      final noteRows = (await txn.query(DatabaseHelper.noteTable))
          .map(Map<String, Object?>.of)
          .toList();
      final tagRows = (await txn.query(DatabaseHelper.tagTable))
          .map(Map<String, Object?>.of)
          .toList();
      final noteTagRows = (await txn.query(DatabaseHelper.noteTagTable))
          .map(Map<String, Object?>.of)
          .toList();
      final todoRows = (await txn.query(DatabaseHelper.todoTable))
          .map(Map<String, Object?>.of)
          .toList();
      final todoProgressRows =
          (await txn.query(DatabaseHelper.todoProgressTable))
              .map(Map<String, Object?>.of)
              .toList();
      final todoAchievementRows =
          (await txn.query(DatabaseHelper.todoAchievementTable))
              .map(Map<String, Object?>.of)
              .toList();

      await txn.delete(DatabaseHelper.noteTable);
      await txn.delete(DatabaseHelper.tagTable);
      await txn.delete(DatabaseHelper.todoTable);
      await txn.delete(DatabaseHelper.todoProgressTable);
      await txn.delete(DatabaseHelper.todoAchievementTable);
      await txn.delete(DatabaseHelper.settingsTable);
      await _dbHelper.seedSampleNotes(txn);

      return AppDataSnapshot(
        noteRows: noteRows,
        tagRows: tagRows,
        noteTagRows: noteTagRows,
        todoRows: todoRows,
        todoProgressRows: todoProgressRows,
        todoAchievementRows: todoAchievementRows,
        settings: currentSettings,
      );
    });
  }

  // Khôi phục toàn bộ dữ liệu từ bản chụp trên RAM
  Future<void> restoreBackup(AppDataSnapshot snapshot) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.noteTable);
      await txn.delete(DatabaseHelper.tagTable);
      await txn.delete(DatabaseHelper.todoTable);
      await txn.delete(DatabaseHelper.todoProgressTable);
      await txn.delete(DatabaseHelper.todoAchievementTable);
      await txn.delete(DatabaseHelper.settingsTable);

      for (final row in snapshot.tagRows) {
        await txn.insert(
          DatabaseHelper.tagTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in snapshot.noteRows) {
        await txn.insert(
          DatabaseHelper.noteTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in snapshot.noteTagRows) {
        await txn.insert(
          DatabaseHelper.noteTagTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final row in snapshot.todoRows) {
        await txn.insert(
          DatabaseHelper.todoTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in snapshot.todoProgressRows) {
        await txn.insert(
          DatabaseHelper.todoProgressTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in snapshot.todoAchievementRows) {
        await txn.insert(
          DatabaseHelper.todoAchievementTable,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final entry in snapshot.settings.toMap().entries) {
        await txn.insert(DatabaseHelper.settingsTable, {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
