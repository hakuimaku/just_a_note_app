import 'package:sqflite/sqflite.dart';

import '../models/todo.dart';
import 'database_helper.dart';

class TodoRepository {
  final DatabaseHelper _dbHelper;
  final Future<Database> Function()? _databaseProvider;

  TodoRepository({
    DatabaseHelper? dbHelper,
    this._databaseProvider,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Database> get _database =>
      _databaseProvider != null ? _databaseProvider() : _dbHelper.database;

  // Lấy tất cả todos theo ngày
  Future<List<Todo>> getTodosByDate(
    DateTime date, {
    bool moveCheckedToBottom = true,
  }) async {
    final db = await _database;
    final dateStr = date.toIso8601String().substring(0, 10);
    final orderBy = moveCheckedToBottom
        ? 'isDone ASC, createdAt ASC'
        : 'createdAt ASC';
    final maps = await db.query(
      DatabaseHelper.todoTable,
      where: 'dueDate = ?',
      whereArgs: [dateStr],
      orderBy: orderBy,
    );
    return maps.map((m) => Todo.fromMap(m)).toList();
  }

  // Đánh dấu trên lịch những ngày có todos
  Future<Set<String>> getTodoDatesInMonth(int year, int month) async {
    final db = await _database;
    final from = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = DateTime(year, month + 1, 0).day;
    final to =
        '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';
    final maps = await db.query(
      DatabaseHelper.todoTable,
      columns: ['dueDate'],
      where: 'dueDate >= ? AND dueDate <= ?',
      whereArgs: [from, to],
      distinct: true,
    );
    return maps.map((m) => m['dueDate'] as String).toSet();
  }

  // Thêm một todos
  Future<void> insertTodo(Todo todo) async {
    final db = await _database;
    await db.insert(
      DatabaseHelper.todoTable,
      todo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Sửa một todos
  Future<void> updateTodo(Todo todo) async {
    final db = await _database;
    await db.update(
      DatabaseHelper.todoTable,
      todo.toMap(),
      where: 'id = ?',
      whereArgs: [todo.id],
    );
  }

  // Xóa một todos
  Future<void> deleteTodo(String id) async {
    final db = await _database;
    await db.delete(
      DatabaseHelper.todoTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
