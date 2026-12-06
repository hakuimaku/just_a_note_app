import 'package:sqflite/sqflite.dart';

import '../models/todo.dart';
import '../models/todo_overview.dart';
import 'database_helper.dart';

class TodoRepository {
  final DatabaseHelper _dbHelper;
  final Future<Database> Function()? _databaseProvider;

  TodoRepository({DatabaseHelper? dbHelper, this._databaseProvider})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Database> get _database =>
      _databaseProvider != null ? _databaseProvider() : _dbHelper.database;

  // Todo nhiều ngày vẫn hiển thị ở mọi ngày nằm trong [dueDate, endDate]; ưu tiên việc có giờ cụ thể lên trước
  Future<List<Todo>> getTodosByDate(
    DateTime date, {
    bool moveCheckedToBottom = true,
  }) async {
    final db = await _database;
    final dateStr = Todo.formatDateOnly(date);
    final timeOrder =
        'CASE WHEN startTime IS NULL THEN 1 ELSE 0 END, startTime ASC, createdAt ASC';
    final orderBy = moveCheckedToBottom ? 'isDone ASC, $timeOrder' : timeOrder;
    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'isDeleted = 0 AND dueDate <= ? AND endDate >= ?',
      whereArgs: [dateStr, dateStr],
      orderBy: orderBy,
    );
    return maps.map((m) => Todo.fromMap(m)).toList();
  }

  // Trả về tập ngày ("yyyy-MM-dd") có todo trong tháng, trải đủ các ngày cho todo nhiều ngày
  Future<Set<String>> getTodoDatesInMonth(int year, int month) async {
    final db = await _database;
    final monthStart = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0).day;
    final monthEnd = DateTime(year, month, lastDay);
    final from = Todo.formatDateOnly(monthStart);
    final to = Todo.formatDateOnly(monthEnd);

    final maps = await db.query(
      DatabaseHelper.todoTable,
      columns: ['dueDate', 'endDate'],
      where: 'isDeleted = 0 AND dueDate <= ? AND endDate >= ?',
      whereArgs: [to, from],
    );

    final dates = <String>{};
    for (final row in maps) {
      final startStr = row['dueDate'] as String;
      final endStr = (row['endDate'] as String?) ?? startStr;
      final start = DateTime.parse(startStr);
      final end = DateTime.parse(endStr);

      // Cắt khoảng [dueDate, endDate] về phạm vi tháng đang xem để không trải thừa ngày ngoài tháng
      final clampedStart = start.isBefore(monthStart) ? monthStart : start;
      final clampedEnd = end.isAfter(monthEnd) ? monthEnd : end;
      var cursor = clampedStart;
      while (!cursor.isAfter(clampedEnd)) {
        dates.add(Todo.formatDateOnly(cursor));
        cursor = cursor.add(const Duration(days: 1));
      }
    }
    return dates;
  }

  Future<TodoOverview> getOverview([DateTime? referenceDate]) async {
    final db = await _database;
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayStr = Todo.formatDateOnly(today);
    final next7EndStr = Todo.formatDateOnly(today.add(const Duration(days: 7)));

    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'isDeleted = 0',
    );
    final todos = maps.map(Todo.fromMap).toList();

    var todayTotal = 0;
    var todayDone = 0;
    var upcoming7DaysCount = 0;
    var totalDone = 0;
    var completedTodayCount = 0;
    final overdueTodos = <Todo>[];
    final pendingTodos = <Todo>[];

    for (final todo in todos) {
      final startStr = Todo.formatDateOnly(todo.dueDate);
      final endStr = Todo.formatDateOnly(todo.endDate);

      if (todo.isDone) {
        totalDone++;
        if (todo.completedAt != null &&
            Todo.formatDateOnly(todo.completedAt!) == todayStr) {
          completedTodayCount++;
        }
      } else {
        pendingTodos.add(todo);
      }

      if (startStr.compareTo(todayStr) <= 0 &&
          endStr.compareTo(todayStr) >= 0) {
        todayTotal++;
        if (todo.isDone) todayDone++;
      }

      if (!todo.isDone && endStr.compareTo(todayStr) < 0) {
        overdueTodos.add(todo);
      }

      if (!todo.isDone &&
          startStr.compareTo(todayStr) > 0 &&
          startStr.compareTo(next7EndStr) <= 0) {
        upcoming7DaysCount++;
      }
    }

    overdueTodos.sort((a, b) {
      final cmp = a.endDate.compareTo(b.endDate);
      return cmp != 0 ? cmp : a.createdAt.compareTo(b.createdAt);
    });

    pendingTodos.sort((a, b) {
      final dateCmp = a.dueDate.compareTo(b.dueDate);
      if (dateCmp != 0) return dateCmp;
      final aHasTime = a.startTime != null ? 0 : 1;
      final bHasTime = b.startTime != null ? 0 : 1;
      if (aHasTime != bHasTime) return aHasTime.compareTo(bHasTime);
      if (a.startTime != null && b.startTime != null) {
        final timeCmp = a.startTime!.compareTo(b.startTime!);
        if (timeCmp != 0) return timeCmp;
      }
      return a.createdAt.compareTo(b.createdAt);
    });

    return TodoOverview(
      todayTotal: todayTotal,
      todayDone: todayDone,
      overdueCount: overdueTodos.length,
      upcoming7DaysCount: upcoming7DaysCount,
      totalCount: todos.length,
      totalDone: totalDone,
      completedTodayCount: completedTodayCount,
      overdueTodos: overdueTodos,
      pendingTodos: pendingTodos,
    );
  }

  Future<Todo?> getTodoById(String id) async {
    final db = await _database;
    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'id = ? AND isDeleted = 0',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Todo.fromMap(maps.first);
  }

  Future<void> insertTodo(Todo todo) async {
    final db = await _database;
    final toSave = todo.copyWith(updatedAt: todo.updatedAt ?? DateTime.now());
    await db.insert(
      DatabaseHelper.todoTable,
      toSave.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTodo(Todo todo) async {
    final db = await _database;
    final toSave = todo.copyWith(updatedAt: DateTime.now());
    await db.update(
      DatabaseHelper.todoTable,
      toSave.toMap(),
      where: 'id = ?',
      whereArgs: [todo.id],
    );
  }

  Future<List<Todo>> getTodosByNoteId(
    String noteId, {
    bool moveCheckedToBottom = true,
  }) async {
    final db = await _database;
    final dateOrder =
        'dueDate ASC, CASE WHEN startTime IS NULL THEN 1 ELSE 0 END, startTime ASC, createdAt ASC';
    final orderBy = moveCheckedToBottom ? 'isDone ASC, $dateOrder' : dateOrder;
    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'noteId = ? AND isDeleted = 0',
      whereArgs: [noteId],
      orderBy: orderBy,
    );
    return maps.map((m) => Todo.fromMap(m)).toList();
  }

  Future<List<Todo>> getAllTodos() async {
    final db = await _database;
    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'isDeleted = 0',
      orderBy:
          'isDone ASC, dueDate ASC, CASE WHEN startTime IS NULL THEN 1 ELSE 0 END, startTime ASC, createdAt ASC',
    );
    return maps.map((m) => Todo.fromMap(m)).toList();
  }

  Future<Map<String, ({int done, int total})>> getTodoProgressByNote() async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT noteId, COUNT(*) AS total, '
      'SUM(CASE WHEN isDone = 1 THEN 1 ELSE 0 END) AS done '
      'FROM ${DatabaseHelper.todoTable} '
      'WHERE isDeleted = 0 AND noteId IS NOT NULL '
      'GROUP BY noteId',
    );
    final result = <String, ({int done, int total})>{};
    for (final row in rows) {
      final noteId = row['noteId'] as String?;
      if (noteId == null) continue;
      result[noteId] = (
        done: (row['done'] as num?)?.toInt() ?? 0,
        total: (row['total'] as num?)?.toInt() ?? 0,
      );
    }
    return result;
  }

  Future<int> countTodosByNoteIds(Iterable<String> noteIds) async {
    final ids = noteIds.toSet().toList();
    if (ids.isEmpty) return 0;
    final db = await _database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${DatabaseHelper.todoTable} '
      'WHERE isDeleted = 0 AND noteId IN ($placeholders)',
      ids,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> deleteTodosByNoteIds(Iterable<String> noteIds) async {
    final ids = noteIds.toSet().toList();
    if (ids.isEmpty) return;
    final db = await _database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    await db.update(
      DatabaseHelper.todoTable,
      {'isDeleted': 1, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'noteId IN ($placeholders) AND isDeleted = 0',
      whereArgs: ids,
    );
  }

  Future<void> deleteTodo(String id) async {
    final db = await _database;
    await db.update(
      DatabaseHelper.todoTable,
      {'isDeleted': 1, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Todo>> getAllTodosForSync() async {
    final db = await _database;
    final maps = await db.query(DatabaseHelper.todoTable);
    return maps.map(Todo.fromMap).toList();
  }

  Future<void> upsertTodoFromSync(Todo todo) async {
    final db = await _database;
    await db.insert(
      DatabaseHelper.todoTable,
      todo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
