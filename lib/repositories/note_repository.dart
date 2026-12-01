import 'package:sqflite/sqflite.dart';

import '../models/note.dart';
import '../models/tag.dart';
import 'database_helper.dart';

class NoteRepository {
  final DatabaseHelper _dbHelper;

  NoteRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  // Lấy danh sách Tag của 1 Note cụ thể
  Future<List<Tag>> _getTagsForNote(Database db, String noteId) async {
    final maps = await db.rawQuery(
      '''
      SELECT t.* FROM ${DatabaseHelper.tagTable} t
      INNER JOIN ${DatabaseHelper.noteTagTable} nt ON t.id = nt.tagId
      WHERE nt.noteId = ?
    ''',
      [noteId],
    );
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  // Lưu các Tag gắn với 1 Note vào bảng trung gian
  Future<void> _saveNoteTags(
    DatabaseExecutor db,
    String noteId,
    List<Tag>? tags,
  ) async {
    await db.delete(
      DatabaseHelper.noteTagTable,
      where: 'noteId = ?',
      whereArgs: [noteId],
    );
    if (tags == null || tags.isEmpty) return;
    for (final tag in tags) {
      if (tag.id != null) {
        await db.insert(DatabaseHelper.noteTagTable, {
          'noteId': noteId,
          'tagId': tag.id,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
  }

  // Lấy tất cả ghi chú từ SQLite
  Future<List<Note>> getAllNotes() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.noteTable,
      orderBy: 'COALESCE(updatedAt, createdAt) DESC',
    );
    final List<Note> notes = [];
    for (final map in maps) {
      final noteId = map['id'] as String;
      final tags = await _getTagsForNote(db, noteId);
      notes.add(Note.fromMap(map, tags: tags));
    }
    return notes;
  }

  Future<void> insertNote(Note note) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        DatabaseHelper.noteTable,
        note.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _saveNoteTags(txn, note.id, note.tags);
    });
  }

  Future<void> updateNote(Note note) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        DatabaseHelper.noteTable,
        note.toMap(),
        where: 'id = ?',
        whereArgs: [note.id],
      );
      await _saveNoteTags(txn, note.id, note.tags);
    });
  }

  Future<void> deleteNote(String id) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.noteTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteExpiredTrashNotes() async {
    final db = await _dbHelper.database;
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 30))
        .toIso8601String();
    await db.delete(
      DatabaseHelper.noteTable,
      where: 'deletedAt IS NOT NULL AND deletedAt <= ?',
      whereArgs: [cutoff],
    );
  }

  Future<void> emptyTrash() async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.noteTable, where: 'deletedAt IS NOT NULL');
  }
}
