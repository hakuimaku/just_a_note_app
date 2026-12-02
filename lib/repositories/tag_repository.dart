import '../models/tag.dart';
import 'database_helper.dart';

class TagRepository {
  final DatabaseHelper _dbHelper;

  TagRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Tag>> getAllTags() async {
    final db = await _dbHelper.database;
    final maps = await db.query(DatabaseHelper.tagTable, orderBy: 'name ASC');
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  Future<int> insertTag(Tag tag) async {
    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tagTable, tag.toMap());
  }

  Future<void> updateTag(Tag tag) async {
    final db = await _dbHelper.database;
    await db.update(
      DatabaseHelper.tagTable,
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  Future<void> deleteTag(int id) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.tagTable, where: 'id = ?', whereArgs: [id]);
  }
}
