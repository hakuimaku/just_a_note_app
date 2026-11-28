import '../models/note.dart';
import '../models/tag.dart';
import '../models/app_settings.dart';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class NoteRepository {
  static const String _dbName = 'just_a_note.db';
  static const int _dbVersion =
      4; // Tăng số này khi đổi cấu trúc bảng ở các PR sau
  static const String _noteTable = 'notes';
  static const String _tagTable = 'tags';
  static const String _noteTagTable = 'note_tags';
  static const String _settingsTable = 'settings';
  static Future<Database>? _openingDatabase;
  // Lần đầu thì mở, các lần sau (kể cả gọi cùng lúc) đều dùng lại đúng kết nối đó
  Future<Database> get database async {
    return _openingDatabase ??= _initDatabase().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _openingDatabase = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  // Mở file database trên bộ nhớ máy và tạo bảng nếu chạy lần đầu
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      // Bật kiểm tra khóa ngoại SAU khi tạo và nâng cấp bảng xong
      onOpen: (db) => db.execute('PRAGMA foreign_keys=ON'),
    );
  }

  // Máy chưa có CSDL: tạo thẳng cấu trúc bảng mới nhất
  Future<void> _onCreate(Database db, int version) async {
    //Tạo bảng notes
    await db.execute('''
      CREATE TABLE $_noteTable(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT,
        deletedAt TEXT,
        archivedAt TEXT
      )
    ''');
    //Tạo bảng tags
    await db.execute('''
      CREATE TABLE $_tagTable(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color INTEGER NOT NULL
      )
    ''');
    //Tạo bảng trung gian nối notes và tags (Nhiều - Nhiều)
    await db.execute('''
      CREATE TABLE $_noteTagTable(
        noteId TEXT NOT NULL,
        tagId INTEGER NOT NULL,
        PRIMARY KEY (noteId, tagId),
        FOREIGN KEY (noteId) REFERENCES $_noteTable(id) ON DELETE CASCADE,
        FOREIGN KEY (tagId) REFERENCES $_tagTable(id) ON DELETE CASCADE
      )
    ''');
    // Chèn dữ liệu mẫu ngay lần đầu tạo bảng
    await _seedSampleNotes(db);
    //Tạo bảng settings
    await _createSettingsTable(db);
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS $_settingsTable(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      sortOrder TEXT NOT NULL DEFAULT 'updatedDesc',
      maxPreviewLines INTEGER NOT NULL DEFAULT 3,
      confirmBeforeDelete INTEGER NOT NULL DEFAULT 1,
      autoFocusOnEdit INTEGER NOT NULL DEFAULT 0,
      showCharacterCount INTEGER NOT NULL DEFAULT 1,
      moveCheckedToBottom INTEGER NOT NULL DEFAULT 1
    )
  ''');
  }

  // Máy đã có bản cũ: nâng cấp từng bước theo version
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $_noteTable ADD COLUMN deletedAt TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE $_noteTable ADD COLUMN archivedAt TEXT');
    }
    if (oldVersion < 4) {
      await _createSettingsTable(db);
    }
  }

  // Hàm chèn 3 ghi chú mẫu (Hôm nay, Hôm qua, 5 ngày trước)
  Future<void> _seedSampleNotes(DatabaseExecutor db) async {
    final now = DateTime.now();
    final timestamp = now.microsecondsSinceEpoch;
    final sampleNotes = [
      Note(
        id: timestamp.toString(),
        title: 'Chào mừng đến với Just a Note 👋',
        content:
            'Ứng dụng ghi chú tối giản, hoạt động offline. '
            'Bấm nút + ở góc dưới để tạo ghi chú mới của bạn!',
        createdAt: now,
      ),
      Note(
        id: (timestamp + 1).toString(),
        title: 'Mục tiêu học Flutter tuần này',
        content:
            '- Hoàn thiện giao diện thêm và danh sách ghi chú\n'
            '- Thiết kế lưu trữ cục bộ bằng SQLite (sqflite)\n'
            '- Áp dụng mô hình MVVM + Repository chuẩn chỉnh\n'
            '- Kiểm tra code bằng flutter analyze trước khi tạo PR',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      Note(
        id: (timestamp + 2).toString(),
        title: 'Đồ cần mua cuối tuần',
        content:
            'Cà phê hạt, sữa tươi không đường, bánh mì nguyên cám và trái cây.',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
    ];
    for (final note in sampleNotes) {
      await db.insert(_noteTable, note.toMap());
    }
  }

  // Lấy danh sách Tag của 1 Note cụ thể
  Future<List<Tag>> _getTagsForNote(Database db, String noteId) async {
    final maps = await db.rawQuery(
      '''
      SELECT t.* FROM $_tagTable t
      INNER JOIN $_noteTagTable nt ON t.id = nt.tagId
      WHERE nt.noteId = ?
    ''',
      [noteId],
    );
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  // Lưu các Tag gắn với 1 Note vào bảng trung gian
  Future<void> _saveNoteTags(
    Database db,
    String noteId,
    List<Tag>? tags,
  ) async {
    await db.delete(_noteTagTable, where: 'noteId=?', whereArgs: [noteId]);
    if (tags == null || tags.isEmpty) return;
    for (final tag in tags) {
      if (tag.id != null) {
        await db.insert(_noteTagTable, {
          'noteId': noteId,
          'tagId': tag.id,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
  }

  //Lấy ghi chú từ SQLite (mới nhất xếp từ trên cùng)
  Future<List<Note>> getAllNotes() async {
    final db = await database;
    final maps = await db.query(
      _noteTable,
      // Ưu tiên xếp theo giờ sửa (updatedAt), nếu chưa sửa thì lấy giờ tạo (createdAt)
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

  //Thêm 1 ghi chú mới
  Future<void> insertNote(Note note) async {
    final db = await database;
    await db.insert(
      _noteTable,
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _saveNoteTags(db, note.id, note.tags);
  }

  //Cập nhật ghi chú
  Future<void> updateNote(Note note) async {
    final db = await database;
    await db.update(
      _noteTable,
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
    await _saveNoteTags(db, note.id, note.tags);
  }

  //Xóa ghi chú theo id
  Future<void> deleteNote(String id) async {
    // Các dòng liên kết trong bảng note_tags sẽ tự động xóa theo nhờ ON DELETE CASCADE
    final db = await database;
    await db.delete(_noteTable, where: 'id=?', whereArgs: [id]);
  }

  // Tự động xóa vĩnh viễn các ghi chú nằm trong thùng rác quá 30 ngày
  Future<void> deleteExpiredTrashNotes() async {
    final db = await database;
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 30))
        .toIso8601String();
    await db.delete(
      _noteTable,
      where: 'deletedAt IS NOT NULL AND deletedAt <= ?',
      whereArgs: [cutoff],
    );
  }

  // Xóa vĩnh viễn toàn bộ ghi chú đang nằm trong thùng rác
  Future<void> emptyTrash() async {
    final db = await database;
    await db.delete(_noteTable, where: 'deletedAt IS NOT NULL');
  }

  //Lấy toàn bộ danh sách nhãn
  Future<List<Tag>> getAllTag() async {
    final db = await database;
    final maps = await db.query(_tagTable, orderBy: 'name ASC');
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  //thêm nhãn mới
  Future<int> insertTag(Tag tag) async {
    final db = await database;
    return db.insert(_tagTable, tag.toMap());
  }

  //Cập nhật nhãn
  Future<void> updateTag(Tag tag) async {
    final db = await database;
    await db.update(_tagTable, tag.toMap(), where: 'id=?', whereArgs: [tag.id]);
  }

  //Xóa nhãn theo id
  Future<void> deleteTag(int id) async {
    final db = await database;
    await db.delete(_tagTable, where: 'id=?', whereArgs: [id]);
  }

  // Đọc cấu hình cài đặt từ SQLite (nếu chưa có thì trả về mặc định)
  Future<AppSettings> getSettings() async {
    final db = await database;
    final maps = await db.query(_settingsTable, where: 'id=1');
    if (maps.isEmpty) {
      return const AppSettings();
    }
    return AppSettings.fromMap(maps.first);
  }

  //Lưu cấu hình cài đặt xuống sqlite
  Future<void> saveSettings(AppSettings settings) async {
    final db = await database;
    await db.insert(
      _settingsTable,
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Xóa sạch toàn bộ ghi chú và nhãn (Đặt lại dữ liệu ứng dụng)
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_noteTable);
      await txn.delete(_tagTable);
      await _seedSampleNotes(txn);
    });
  }

  // Khôi phục lại toàn bộ dữ liệu từ bản sao lưu trên RAM (khi bấm Hoàn tác)
  Future<void> restoreBackupData({
    required List<Note> notes,
    required List<Tag> tags,
    required AppSettings settings,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_noteTable);
      await txn.delete(_tagTable);

      for (final tag in tags) {
        await txn.insert(
          _tagTable,
          tag.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final note in notes) {
        await txn.insert(
          _noteTable,
          note.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        final noteTags = note.tags;
        if (noteTags != null) {
          for (final tag in noteTags) {
            if (tag.id != null) {
              await txn.insert(_noteTagTable, {
                'noteId': note.id,
                'tagId': tag.id,
              }, conflictAlgorithm: ConflictAlgorithm.ignore);
            }
          }
        }
      }

      await txn.insert(
        _settingsTable,
        settings.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  // Đóng kết nối database khi không dùng nữa
  Future<void> close() async {
    final opening = _openingDatabase;
    _openingDatabase = null;
    if (opening != null) {
      final db = await opening;
      await db.close();
    }
  }
}
