import '../models/tag.dart';
import 'database_helper.dart';

class TagRepository {
  final DatabaseHelper _dbHelper;

  TagRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Tag>> getAllTags() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.tagTable,
      where: 'isDeleted = 0',
      orderBy: 'name ASC',
    );
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  Future<int> insertTag(Tag tag) async {
    final db = await _dbHelper.database;
    final toSave = tag.copyWith(updatedAt: tag.updatedAt ?? DateTime.now());
    return db.insert(DatabaseHelper.tagTable, toSave.toMap());
  }

  Future<void> updateTag(Tag tag) async {
    final db = await _dbHelper.database;
    final toSave = tag.copyWith(updatedAt: DateTime.now());
    final changed = await db.update(
      DatabaseHelper.tagTable,
      toSave.toMap(),
      where: 'id = ? AND isDeleted = 0',
      whereArgs: [tag.id],
    );
    if (changed != 1) throw StateError('Nhãn không còn tồn tại.');
  }

  Future<void> deleteTag(int id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        DatabaseHelper.noteTagTable,
        where: 'tagId = ?',
        whereArgs: [id],
      );
      await txn.update(
        DatabaseHelper.tagTable,
        {'isDeleted': 1, 'updatedAt': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<List<Tag>> getAllTagsForSync() async {
    final db = await _dbHelper.database;
    final maps = await db.query(DatabaseHelper.tagTable);
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  Future<void> upsertTagFromSync(Tag tag) async {
    final db = await _dbHelper.database;
    // REPLACE xóa hàng cũ, kích hoạt ON DELETE CASCADE trên note_tags.
    await db.transaction((txn) async {
      final changed = await txn.update(
        DatabaseHelper.tagTable,
        tag.toMap(),
        where: 'id = ?',
        whereArgs: [tag.id],
      );
      if (changed == 0) {
        await txn.insert(DatabaseHelper.tagTable, tag.toMap());
      }
      if (tag.isDeleted) {
        await txn.delete(
          DatabaseHelper.noteTagTable,
          where: 'tagId = ?',
          whereArgs: [tag.id],
        );
      }
    });
  }
}
