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
      WHERE nt.noteId = ? AND t.isDeleted = 0
    ''',
      [noteId],
    );
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  // Bản nháp có thể giữ nhãn cũ. Đọc lại nhãn trong cùng giao dịch
  // để SQLite và RAM cùng nhận tên mới và bỏ qua nhãn đã xóa mềm.
  Future<Note> _saveNoteTags(DatabaseExecutor db, Note note) async {
    await db.delete(
      DatabaseHelper.noteTagTable,
      where: 'noteId = ?',
      whereArgs: [note.id],
    );
    final saved = <Tag>[];
    for (final id
        in (note.tags ?? const <Tag>[])
            .map((t) => t.id)
            .whereType<int>()
            .toSet()) {
      final rows = await db.query(
        DatabaseHelper.tagTable,
        where: 'id = ?',
        whereArgs: [id],
      );
      // Giữ kiểm tra khóa ngoại đối với ID chưa từng tồn tại.
      if (rows.isNotEmpty && rows.single['isDeleted'] == 1) continue;
      await db.insert(DatabaseHelper.noteTagTable, {
        'noteId': note.id,
        'tagId': id,
      });
      saved.add(Tag.fromMap(rows.single));
    }
    return note.copyWith(tags: saved);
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

  Future<Note> insertNote(Note note) async {
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      await txn.insert(DatabaseHelper.noteTable, {
        ...note.toMap(),
        'localOrder': await _front(txn),
      });
      return _saveNoteTags(txn, note);
    });
  }

  Future<Note> updateNote(Note note, {bool toFront = false}) async {
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      final changed = await txn.update(
        DatabaseHelper.noteTable,
        {...note.toMap(), if (toFront) 'localOrder': await _front(txn)},
        where: 'id = ? AND isDeleted = 0',
        whereArgs: [note.id],
      );
      if (changed != 1) throw StateError('Ghi chú không còn tồn tại.');
      return _saveNoteTags(txn, note);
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
