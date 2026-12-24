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

  // Lấy tất cả ghi chú chưa bị xóa vĩnh viễn từ SQLite
  Future<List<Note>> getAllNotes() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.noteTable,
      where: 'isDeleted = 0',
      orderBy: 'localOrder ASC',
    );
    final List<Note> notes = [];
    for (final map in maps) {
      final noteId = map['id'] as String;
      final tags = await _getTagsForNote(db, noteId);
      notes.add(Note.fromMap(map, tags: tags));
    }
    return notes;
  }

  // Thứ tự chỉ thuộc SQLite. Note.toMap() và dữ liệu đồng bộ không chứa cột này.
  Future<int> _front(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(MIN(localOrder), 0) - 1 FROM ${DatabaseHelper.noteTable}',
    );
    return Sqflite.firstIntValue(rows)!;
  }

  Future<void> moveNote(String id, {String? beforeId, Note? pinChange}) async {
    final db = await _dbHelper.database;
    const table = DatabaseHelper.noteTable;
    await db.transaction((txn) async {
      Future<int> position(String key) async {
        final rows = await txn.query(
          table,
          columns: ['localOrder'],
          where: 'id = ? AND isDeleted = 0',
          whereArgs: [key],
        );
        return rows.single['localOrder'] as int;
      }

      final from = await position(id);
      final before = beforeId == null
          ? Sqflite.firstIntValue(
              await txn.rawQuery('SELECT MAX(localOrder) + 1 FROM $table'),
            )!
          : await position(beforeId);
      if (from < before) {
        await txn.rawUpdate(
          'UPDATE $table SET localOrder = localOrder - 1 WHERE localOrder > ? AND localOrder < ?',
          [from, before],
        );
      } else if (from > before) {
        await txn.rawUpdate(
          'UPDATE $table SET localOrder = localOrder + 1 WHERE localOrder >= ? AND localOrder < ?',
          [before, from],
        );
      }
      await txn.update(
        table,
        {
          'localOrder': from < before ? before - 1 : before,
          if (pinChange != null) ...{
            'isPinned': pinChange.isPinned ? 1 : 0,
            'updatedAt': pinChange.updatedAt!.toIso8601String(),
          },
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> insertNote(Note note) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(DatabaseHelper.noteTable, {
        ...note.toMap(),
        'localOrder': await _front(txn),
      });
      await _saveNoteTags(txn, note.id, note.tags);
    });
  }

  Future<void> updateNote(Note note, {bool toFront = false}) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final changed = await txn.update(
        DatabaseHelper.noteTable,
        {...note.toMap(), if (toFront) 'localOrder': await _front(txn)},
        where: 'id = ? AND isDeleted = 0',
        whereArgs: [note.id],
      );
      if (changed != 1) throw StateError('Ghi chú không còn tồn tại.');
      await _saveNoteTags(txn, note.id, note.tags);
    });
  }

  Future<void> deleteNote(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      DatabaseHelper.noteTable,
      {'isDeleted': 1, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteExpiredTrashNotes() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 30)).toIso8601String();
    await db.update(
      DatabaseHelper.noteTable,
      {'isDeleted': 1, 'updatedAt': now.toIso8601String()},
      where: 'deletedAt IS NOT NULL AND deletedAt <= ? AND isDeleted = 0',
      whereArgs: [cutoff],
    );
  }

  Future<void> emptyTrash() async {
    final db = await _dbHelper.database;
    await db.update(DatabaseHelper.noteTable, {
      'isDeleted': 1,
      'updatedAt': DateTime.now().toIso8601String(),
    }, where: 'deletedAt IS NOT NULL AND isDeleted = 0');
  }

  // Dùng cho SyncService: lấy toàn bộ bản ghi kể cả isDeleted = 1
  Future<List<Note>> getAllNotesForSync() async {
    final db = await _dbHelper.database;
    final maps = await db.query(DatabaseHelper.noteTable);
    final List<Note> notes = [];
    for (final map in maps) {
      final noteId = map['id'] as String;
      final tags = await _getTagsForNote(db, noteId);
      notes.add(Note.fromMap(map, tags: tags));
    }
    return notes;
  }

  // Dùng cho SyncService: ghi đè từ Firestore xuống SQLite giữ nguyên updatedAt từ cloud
  Future<void> upsertNoteFromSync(Note note, List<int> tagIds) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final count = await txn.update(
        DatabaseHelper.noteTable,
        note.toMap(),
        where: 'id = ?',
        whereArgs: [note.id],
      );
      if (count == 0) {
        await txn.insert(DatabaseHelper.noteTable, {
          ...note.toMap(),
          'localOrder': await _front(txn),
        });
      }
      await txn.delete(
        DatabaseHelper.noteTagTable,
        where: 'noteId = ?',
        whereArgs: [note.id],
      );
      for (final tagId in tagIds) {
        final existing = await txn.query(
          DatabaseHelper.tagTable,
          columns: ['id'],
          where: 'id = ? AND isDeleted = 0',
          whereArgs: [tagId],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          await txn.insert(DatabaseHelper.noteTagTable, {
            'noteId': note.id,
            'tagId': tagId,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }
}
