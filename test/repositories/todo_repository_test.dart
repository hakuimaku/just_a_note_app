import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/repositories/database_helper.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';
import 'package:sqflite/sqflite.dart';

class _FakeTransaction implements Transaction {
  final List<Map<String, Object?>> insertedValues = [];

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    insertedValues.add(values);
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDatabase implements Database {
  String? lastTable;
  String? lastWhere;
  List<Object?>? lastWhereArgs;
  String? lastOrderBy;
  List<String>? lastColumns;
  bool? lastDistinct;
  Map<String, Object?>? lastValues;
  ConflictAlgorithm? lastConflictAlgorithm;
  String? lastRawQuerySql;
  List<Object?>? lastRawQueryArgs;

  final _FakeTransaction fakeTxn = _FakeTransaction();
  List<Map<String, Object?>> queryResult = const [];
  List<Map<String, Object?>> rawQueryResult = const [];

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    lastRawQuerySql = sql;
    lastRawQueryArgs = arguments;
    return rawQueryResult;
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) {
    return action(fakeTxn);
  }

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

    test('getTodosByDate lọc theo khoảng ngày và sắp xếp theo giờ + moveCheckedToBottom', () async {
      fakeDb.queryResult = [
        {
          'id': 'todo-1',
          'title': 'Mua sữa',
          'description': 'Không đường',
          'dueDate': '2026-05-01',
          'endDate': '2026-05-05',
          'startTime': '09:00',
          'endTime': '10:00',
          'isDone': 0,
          'xpAwarded': 0,
          'createdAt': '2026-05-01T08:00:00.000',
        },
      ];

      final todos = await repository.getTodosByDate(
        DateTime(2026, 5, 3),
        moveCheckedToBottom: true,
      );

      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastWhere, 'isDeleted = 0 AND dueDate <= ? AND endDate >= ?');
      expect(fakeDb.lastWhereArgs, ['2026-05-03', '2026-05-03']);
      expect(
        fakeDb.lastOrderBy,
        'isDone ASC, CASE WHEN startTime IS NULL THEN 1 ELSE 0 END, startTime ASC, createdAt ASC',
      );
      expect(todos.length, 1);
      expect(todos.first.id, 'todo-1');
      expect(todos.first.isMultiDay, isTrue);
      expect(todos.first.startTime, '09:00');
      expect(todos.first.endTime, '10:00');

      await repository.getTodosByDate(
        DateTime(2026, 5, 3),
        moveCheckedToBottom: false,
      );
      expect(
        fakeDb.lastOrderBy,
        'CASE WHEN startTime IS NULL THEN 1 ELSE 0 END, startTime ASC, createdAt ASC',
      );
    });

    test('getTodoDatesInMonth trải đủ ngày cho todo nhiều ngày kể cả cắt qua biên tháng và năm nhuận', () async {
      fakeDb.queryResult = [
        {'dueDate': '2024-01-30', 'endDate': '2024-02-02'},
        {'dueDate': '2024-02-28', 'endDate': '2024-03-02'},
      ];

      final dates = await repository.getTodoDatesInMonth(2024, 2);

      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastColumns, ['dueDate', 'endDate']);
      expect(fakeDb.lastWhere, 'isDeleted = 0 AND dueDate <= ? AND endDate >= ?');
      expect(fakeDb.lastWhereArgs, ['2024-02-29', '2024-02-01']);
      expect(dates, {'2024-02-01', '2024-02-02', '2024-02-28', '2024-02-29'});
    });

    test('getOverview tính đúng số liệu hôm nay, quá hạn và 7 ngày tới', () async {
      fakeDb.queryResult = [
        {
          'id': 'overdue',
          'title': 'Quá hạn',
          'description': '',
          'dueDate': '2026-05-01',
          'endDate': '2026-05-02',
          'isDone': 0,
          'createdAt': '2026-05-01T08:00:00.000',
        },
        {
          'id': 'today_done',
          'title': 'Xong hôm nay',
          'description': '',
          'dueDate': '2026-05-05',
          'endDate': '2026-05-05',
          'isDone': 1,
          'completedAt': '2026-05-05T10:00:00.000',
          'createdAt': '2026-05-05T08:00:00.000',
        },
        {
          'id': 'today_open',
          'title': 'Chưa xong hôm nay',
          'description': '',
          'dueDate': '2026-05-04',
          'endDate': '2026-05-06',
          'isDone': 0,
          'createdAt': '2026-05-04T08:00:00.000',
        },
        {
          'id': 'upcoming',
          'title': 'Sắp tới',
          'description': '',
          'dueDate': '2026-05-08',
          'endDate': '2026-05-08',
          'isDone': 0,
          'createdAt': '2026-05-05T08:00:00.000',
        },
      ];

      final overview = await repository.getOverview(DateTime(2026, 5, 5));

      expect(overview.todayTotal, 2);
      expect(overview.todayDone, 1);
      expect(overview.overdueCount, 1);
      expect(overview.overdueTodos.first.id, 'overdue');
      expect(overview.upcoming7DaysCount, 1);
      expect(overview.totalCount, 4);
      expect(overview.totalDone, 1);
      expect(overview.completedTodayCount, 1);
      expect(
        overview.pendingTodos.map((t) => t.id),
        ['overdue', 'today_open', 'upcoming'],
      );
    });

    test('insertTodo, updateTodo và deleteTodo gửi đúng tham số xuống SQLite', () async {
      final todo = Todo(
        id: 't1',
        title: 'Đọc sách',
        description: 'Chương 1',
        dueDate: DateTime(2026, 6, 15),
        endDate: DateTime(2026, 6, 17),
        startTime: '08:30',
        endTime: '09:30',
        isDone: true,
        xpAwarded: true,
        createdAt: DateTime(2026, 6, 15, 9),
      );

      await repository.insertTodo(todo);
      expect(fakeDb.lastTable, DatabaseHelper.todoTable);
      expect(fakeDb.lastConflictAlgorithm, ConflictAlgorithm.replace);
      expect(fakeDb.lastValues?['dueDate'], '2026-06-15');
      expect(fakeDb.lastValues?['endDate'], '2026-06-17');
      expect(fakeDb.lastValues?['startTime'], '08:30');
      expect(fakeDb.lastValues?['xpAwarded'], 1);

      await repository.updateTodo(todo);
      expect(fakeDb.lastWhere, 'id = ?');
      expect(fakeDb.lastWhereArgs, ['t1']);

      await repository.deleteTodo('t1');
      expect(fakeDb.lastWhere, 'id = ?');
      expect(fakeDb.lastWhereArgs, ['t1']);
    });

    test('getTodosByNoteId, countTodosByNoteIds và deleteTodosByNoteIds truy vấn đúng theo noteId', () async {
      fakeDb.queryResult = [
        {
          'id': 't-note-1',
          'title': 'Việc thuộc ghi chú',
          'description': '',
          'dueDate': '2026-06-15',
          'endDate': '2026-06-15',
          'isDone': 0,
          'xpAwarded': 0,
          'createdAt': '2026-06-15T09:00:00.000',
          'noteId': 'note-1',
        },
      ];

      final todos = await repository.getTodosByNoteId('note-1');
      expect(fakeDb.lastWhere, 'noteId = ? AND isDeleted = 0');
      expect(fakeDb.lastWhereArgs, ['note-1']);
      expect(todos.single.noteId, 'note-1');

      fakeDb.rawQueryResult = [
        {'count': 3},
      ];
      final count = await repository.countTodosByNoteIds(['note-1', 'note-2']);
      expect(count, 3);
      expect(
        fakeDb.lastRawQuerySql,
        contains('WHERE isDeleted = 0 AND noteId IN (?, ?)'),
      );
      expect(fakeDb.lastRawQueryArgs, ['note-1', 'note-2']);

      expect(await repository.countTodosByNoteIds(const []), 0);

      await repository.deleteTodosByNoteIds(['note-1', 'note-2']);
      expect(fakeDb.lastWhere, 'noteId IN (?, ?) AND isDeleted = 0');
      expect(fakeDb.lastWhereArgs, ['note-1', 'note-2']);

      fakeDb.rawQueryResult = [
        {'noteId': 'note-1', 'done': 2, 'total': 5},
        {'noteId': 'note-2', 'done': 1, 'total': 1},
      ];
      final progress = await repository.getTodoProgressByNote();
      expect(progress['note-1'], (done: 2, total: 5));
      expect(progress['note-2'], (done: 1, total: 1));
    });
  });
}
