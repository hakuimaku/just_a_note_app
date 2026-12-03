import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/repositories/database_helper.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';
import 'package:sqflite/sqflite.dart';

class _FakeDatabase implements Database {
  String? lastTable;
  String? lastWhere;
  List<Object?>? lastWhereArgs;
  String? lastOrderBy;
  List<String>? lastColumns;
  bool? lastDistinct;
  Map<String, Object?>? lastValues;
  ConflictAlgorithm? lastConflictAlgorithm;

  List<Map<String, Object?>> queryResult = const [];

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    lastTable = table;
    lastDistinct = distinct;
    lastColumns = columns;
    lastWhere = where;
    lastWhereArgs = whereArgs;
    lastOrderBy = orderBy;
    return queryResult;
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    lastTable = table;
    lastValues = values;
    lastConflictAlgorithm = conflictAlgorithm;
    return 1;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    lastTable = table;
    lastValues = values;
    lastWhere = where;
    lastWhereArgs = whereArgs;
    lastConflictAlgorithm = conflictAlgorithm;
    return 1;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    lastTable = table;
    lastWhere = where;
    lastWhereArgs = whereArgs;
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('TodoRepository', () {
    late _FakeDatabase fakeDb;
    late TodoRepository repository;

    setUp(() {
      fakeDb = _FakeDatabase();
      repository = TodoRepository(databaseProvider: () async => fakeDb);
    });

    test('getTodosByDate truyền đúng orderBy theo moveCheckedToBottom và parse Todo', () async {
      fakeDb.queryResult = [
        {
          'id': 'todo-1',
          'title': 'Mua sữa',
          'description': 'Không đường',
          'dueDate': '2026-05-03',
          'isDone': 0,
          'createdAt': '2026-05-03T08:00:00.000',
        },
      ];

      final todos = await repository.getTodosByDate(
        DateTime(2026, 5, 3),
        moveCheckedToBottom: true,
      );

      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastWhere, 'dueDate = ?');
      expect(fakeDb.lastWhereArgs, ['2026-05-03']);
      expect(fakeDb.lastOrderBy, 'isDone ASC, createdAt ASC');
      expect(todos.length, 1);
      expect(todos.first.id, 'todo-1');
      expect(todos.first.isDone, isFalse);

      await repository.getTodosByDate(
        DateTime(2026, 5, 3),
        moveCheckedToBottom: false,
      );
      expect(fakeDb.lastOrderBy, 'createdAt ASC');
    });

    test('getTodoDatesInMonth tính đúng ngày cuối tháng (kể cả năm nhuận) và dùng distinct', () async {
      fakeDb.queryResult = [
        {'dueDate': '2024-02-10'},
        {'dueDate': '2024-02-29'},
      ];

      final dates = await repository.getTodoDatesInMonth(2024, 2);

      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastColumns, ['dueDate']);
      expect(fakeDb.lastDistinct, isTrue);
      expect(fakeDb.lastWhere, 'dueDate >= ? AND dueDate <= ?');
      expect(fakeDb.lastWhereArgs, ['2024-02-01', '2024-02-29']);
      expect(dates, {'2024-02-10', '2024-02-29'});
    });

    test('insertTodo, updateTodo và deleteTodo gửi đúng tham số xuống SQLite', () async {
      final todo = Todo(
        id: 't1',
        title: 'Đọc sách',
        description: 'Chương 1',
        dueDate: DateTime(2026, 6, 15),
        isDone: true,
        createdAt: DateTime(2026, 6, 15, 9),
      );

      await repository.insertTodo(todo);
      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastConflictAlgorithm, ConflictAlgorithm.replace);
      expect(fakeDb.lastValues?['dueDate'], '2026-06-15');
      expect(fakeDb.lastValues?['isDone'], 1);

      await repository.updateTodo(todo);
      expect(fakeDb.lastWhere, 'id = ?');
      expect(fakeDb.lastWhereArgs, ['t1']);

      await repository.deleteTodo('t1');
      expect(fakeDb.lastWhere, 'id = ?');
      expect(fakeDb.lastWhereArgs, ['t1']);
    });
  });
}
