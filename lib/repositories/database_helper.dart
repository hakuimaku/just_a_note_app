import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'just_a_note.db';
  static const int _dbVersion = 12;
  // Tên các bảng dùng chung cho các Repository
  static const String noteTable = 'notes';
  static const String tagTable = 'tags';
  static const String noteTagTable = 'note_tags';
  static const String settingsTable = 'settings';
  static const String todoTable = 'todos';
  static const String todoProgressTable = 'todo_progress';
  static const String todoAchievementTable = 'todo_achievements';

  Future<Database>? _openingDatabase;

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

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) => db.execute('PRAGMA foreign_keys=ON'),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $noteTable(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT,
        deletedAt TEXT,
        archivedAt TEXT,
        localOrder INTEGER NOT NULL DEFAULT 0,
        isPinned INTEGER NOT NULL DEFAULT 0,
        imagePath TEXT,
        backgroundColor INTEGER,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tagTable(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color INTEGER NOT NULL,
        updatedAt TEXT,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $noteTagTable(
        noteId TEXT NOT NULL,
        tagId INTEGER NOT NULL,
        PRIMARY KEY (noteId, tagId),
        FOREIGN KEY (noteId) REFERENCES $noteTable(id) ON DELETE CASCADE,
        FOREIGN KEY (tagId) REFERENCES $tagTable(id) ON DELETE CASCADE
      )
    ''');

    await _createOrderIndex(db);
    await seedSampleNotes(db);
    await _createSettingsTable(db);
    await _createTodoTable(db);
    await _createTodoGamificationTables(db);
  }

  Future<void> _createTodoTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $todoTable(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        dueDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        startTime TEXT,
        endTime TEXT,
        isDone INTEGER NOT NULL DEFAULT 0,
        completedAt TEXT,
        xpAwarded INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT,
        noteId TEXT REFERENCES $noteTable(id) ON DELETE SET NULL,
        reminderMinutes TEXT NOT NULL DEFAULT '',
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_todos_noteId ON $todoTable(noteId)',
    );
  }

  Future<void> _createTodoGamificationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $todoProgressTable(
        id INTEGER PRIMARY KEY CHECK (id = 1),
        totalXp INTEGER NOT NULL DEFAULT 0,
        currentStreak INTEGER NOT NULL DEFAULT 0,
        bestStreak INTEGER NOT NULL DEFAULT 0,
        lastCompletedDate TEXT,
        totalCompletedCount INTEGER NOT NULL DEFAULT 0,
        onTimeCompletedCount INTEGER NOT NULL DEFAULT 0,
        updatedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $todoAchievementTable(
        id TEXT PRIMARY KEY,
        unlockedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $settingsTable(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $noteTable ADD COLUMN deletedAt TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE $noteTable ADD COLUMN archivedAt TEXT');
    }
    if (oldVersion < 4) {
      await _createSettingsTable(db);
    }
    if (oldVersion < 5) {
      await _createTodoTable(db);
    }
    if (oldVersion < 6) {
      // Kiểm tra từng cột trước khi ALTER để tránh lỗi trùng cột nếu schema v6 đã được tạo ở bước nâng cấp trước
      final columns = await db.rawQuery('PRAGMA table_info($todoTable)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('endDate')) {
        await db.execute('ALTER TABLE $todoTable ADD COLUMN endDate TEXT');
        await db.execute(
          'UPDATE $todoTable SET endDate = dueDate WHERE endDate IS NULL',
        );
      }
      if (!columnNames.contains('startTime')) {
        await db.execute('ALTER TABLE $todoTable ADD COLUMN startTime TEXT');
      }
      if (!columnNames.contains('endTime')) {
        await db.execute('ALTER TABLE $todoTable ADD COLUMN endTime TEXT');
      }
      if (!columnNames.contains('completedAt')) {
        await db.execute('ALTER TABLE $todoTable ADD COLUMN completedAt TEXT');
      }
      if (!columnNames.contains('xpAwarded')) {
        await db.execute(
          'ALTER TABLE $todoTable ADD COLUMN xpAwarded INTEGER NOT NULL DEFAULT 0',
        );
      }
      await _createTodoGamificationTables(db);
    }
    if (oldVersion < 7) {
      final columns = await db.rawQuery('PRAGMA table_info($todoTable)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('noteId')) {
        await db.execute(
          'ALTER TABLE $todoTable ADD COLUMN noteId TEXT REFERENCES $noteTable(id) ON DELETE SET NULL',
        );
      }
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_todos_noteId ON $todoTable(noteId)',
      );
    }
    if (oldVersion < 8) {
      final columns = await db.rawQuery('PRAGMA table_info($todoTable)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('reminderMinutes')) {
        await db.execute(
          "ALTER TABLE $todoTable ADD COLUMN reminderMinutes TEXT NOT NULL DEFAULT ''",
        );
      }
    }
    if (oldVersion < 10) {
      final columns = await db.rawQuery('PRAGMA table_info($noteTable)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();
      if (!columnNames.contains('isPinned')) {
        await db.execute(
          'ALTER TABLE $noteTable ADD COLUMN isPinned INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!columnNames.contains('imagePath')) {
        await db.execute('ALTER TABLE $noteTable ADD COLUMN imagePath TEXT');
      }
      if (!columnNames.contains('backgroundColor')) {
        await db.execute(
          'ALTER TABLE $noteTable ADD COLUMN backgroundColor INTEGER',
        );
      }
    }
    if (oldVersion < 11) {
      await _addColumnIfMissing(
        db,
        noteTable,
        'isDeleted',
        'INTEGER NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(db, tagTable, 'updatedAt', 'TEXT');
      await _addColumnIfMissing(
        db,
        tagTable,
        'isDeleted',
        'INTEGER NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(db, todoTable, 'updatedAt', 'TEXT');
      await _addColumnIfMissing(
        db,
        todoTable,
        'isDeleted',
        'INTEGER NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(db, todoProgressTable, 'updatedAt', 'TEXT');

      final nowIso = DateTime.now().toIso8601String();
      await db.execute(
        'UPDATE $noteTable SET updatedAt = createdAt WHERE updatedAt IS NULL',
      );
      await db.execute(
        'UPDATE $todoTable SET updatedAt = createdAt WHERE updatedAt IS NULL',
      );
      await db.execute(
        'UPDATE $tagTable SET updatedAt = ? WHERE updatedAt IS NULL',
        [nowIso],
      );
      await db.execute(
        'UPDATE $todoProgressTable SET updatedAt = ? WHERE updatedAt IS NULL',
        [nowIso],
      );
    }
    if (oldVersion < 12) {
      await _addColumnIfMissing(
        db,
        noteTable,
        'localOrder',
        'INTEGER NOT NULL DEFAULT 0',
      );
      final rows = await db.query(
        noteTable,
        columns: ['id'],
        orderBy: 'COALESCE(updatedAt, createdAt) DESC, id DESC',
      );
      final batch = db.batch();
      for (final (index, row) in rows.indexed) {
        batch.update(
          noteTable,
          {'localOrder': index},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
      await batch.commit(noResult: true);
      await _createOrderIndex(db);
      await db.delete(
        settingsTable,
        where: "key IN ('sortOrder', 'maxPreviewLines')",
      );
    }
  }

  Future<void> _createOrderIndex(Database db) => db.execute(
    'CREATE INDEX IF NOT EXISTS idx_notes_localOrder ON $noteTable(localOrder)',
  );

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();
    if (!columnNames.contains(column)) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  // Hàm chèn 3 ghi chú mẫu (dùng khi mới cài app và khi Đặt lại dữ liệu)
  Future<void> seedSampleNotes(DatabaseExecutor db) async {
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
    for (final (index, note) in sampleNotes.indexed) {
      await db.insert(noteTable, {...note.toMap(), 'localOrder': index});
    }
  }

  Future<void> close() async {
    final opening = _openingDatabase;
    _openingDatabase = null;
    if (opening != null) {
      final db = await opening;
      await db.close();
    }
  }
}
