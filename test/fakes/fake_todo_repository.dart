import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_overview.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';

class FakeTodoRepository implements TodoRepository {
  final List<Todo> _todos;

  Future<List<Todo>> Function(DateTime date, bool moveCheckedToBottom)?
  onGetTodosByDate;

  bool? lastMoveCheckedToBottom;

  FakeTodoRepository({List<Todo>? initialTodos})
    : _todos = List<Todo>.of(initialTodos ?? const []);

  List<Todo> get storedTodos => List.unmodifiable(_todos);

  @override
  Future<List<Todo>> getAllTodos() async => List.of(_todos);

  String _dateKey(DateTime d) => Todo.formatDateOnly(d);

  @override
  Future<List<Todo>> getTodosByDate(
    DateTime date, {
    bool moveCheckedToBottom = true,
  }) async {
    lastMoveCheckedToBottom = moveCheckedToBottom;
    if (onGetTodosByDate != null) {
      return onGetTodosByDate!(date, moveCheckedToBottom);
    }
    final key = _dateKey(date);
    final result = _todos.where((t) {
      final start = _dateKey(t.dueDate);
      final end = _dateKey(t.endDate);
      return start.compareTo(key) <= 0 && end.compareTo(key) >= 0;
    }).toList();
    result.sort((a, b) {
      if (moveCheckedToBottom && a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      final aHasTime = a.startTime != null ? 0 : 1;
      final bHasTime = b.startTime != null ? 0 : 1;
      if (aHasTime != bHasTime) return aHasTime.compareTo(bHasTime);
      if (a.startTime != null && b.startTime != null) {
        final cmp = a.startTime!.compareTo(b.startTime!);
        if (cmp != 0) return cmp;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return result;
  }

  @override
  Future<Set<String>> getTodoDatesInMonth(int year, int month) async {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 0);
    final dates = <String>{};
    for (final t in _todos) {
      final start = DateTime(t.dueDate.year, t.dueDate.month, t.dueDate.day);
      final end = DateTime(t.endDate.year, t.endDate.month, t.endDate.day);
      if (start.isAfter(monthEnd) || end.isBefore(monthStart)) continue;
      var cursor = start.isBefore(monthStart) ? monthStart : start;
      final clampedEnd = end.isAfter(monthEnd) ? monthEnd : end;
      while (!cursor.isAfter(clampedEnd)) {
        dates.add(_dateKey(cursor));
        cursor = cursor.add(const Duration(days: 1));
      }
    }
    return dates;
  }

  @override
  Future<TodoOverview> getOverview([DateTime? referenceDate]) async {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayStr = _dateKey(today);
    final next7EndStr = _dateKey(today.add(const Duration(days: 7)));

    var todayTotal = 0;
    var todayDone = 0;
    var upcoming7DaysCount = 0;
    var totalDone = 0;
    var completedTodayCount = 0;
    final overdueTodos = <Todo>[];
    final pendingTodos = <Todo>[];

    for (final todo in _todos) {
      final startStr = _dateKey(todo.dueDate);
      final endStr = _dateKey(todo.endDate);
      if (todo.isDone) {
        totalDone++;
        if (todo.completedAt != null &&
            _dateKey(todo.completedAt!) == todayStr) {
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

    return TodoOverview(
      todayTotal: todayTotal,
      todayDone: todayDone,
      overdueCount: overdueTodos.length,
      upcoming7DaysCount: upcoming7DaysCount,
      totalCount: _todos.length,
      totalDone: totalDone,
      completedTodayCount: completedTodayCount,
      overdueTodos: overdueTodos,
      pendingTodos: pendingTodos,
    );
  }

  @override
  Future<Todo?> getTodoById(String id) async {
    for (final todo in _todos) {
      if (todo.id == id) return todo;
    }
    return null;
  }

  @override
  Future<void> insertTodo(Todo todo) async {
    _todos.removeWhere((t) => t.id == todo.id);
    _todos.add(todo);
  }

  @override
  Future<void> updateTodo(Todo todo) async {
    final index = _todos.indexWhere((t) => t.id == todo.id);
    if (index != -1) {
      _todos[index] = todo;
    }
  }

  @override
  Future<List<Todo>> getTodosByNoteId(
    String noteId, {
    bool moveCheckedToBottom = true,
  }) async {
    final result = _todos.where((t) => t.noteId == noteId).toList();
    result.sort((a, b) {
      if (moveCheckedToBottom && a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      final dateCmp = _dateKey(a.dueDate).compareTo(_dateKey(b.dueDate));
      if (dateCmp != 0) return dateCmp;
      final aHasTime = a.startTime != null ? 0 : 1;
      final bHasTime = b.startTime != null ? 0 : 1;
      if (aHasTime != bHasTime) return aHasTime.compareTo(bHasTime);
      if (a.startTime != null && b.startTime != null) {
        final cmp = a.startTime!.compareTo(b.startTime!);
        if (cmp != 0) return cmp;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return result;
  }

  @override
  Future<Map<String, ({int done, int total})>> getTodoProgressByNote() async {
    final result = <String, ({int done, int total})>{};
    for (final todo in _todos) {
      final noteId = todo.noteId;
      if (noteId == null) continue;
      final current = result[noteId] ?? (done: 0, total: 0);
      result[noteId] = (
        done: current.done + (todo.isDone ? 1 : 0),
        total: current.total + 1,
      );
    }
    return result;
  }

  @override
  Future<int> countTodosByNoteIds(Iterable<String> noteIds) async {
    final idSet = noteIds.toSet();
    if (idSet.isEmpty) return 0;
    return _todos
        .where((t) => t.noteId != null && idSet.contains(t.noteId))
        .length;
  }

  @override
  Future<void> deleteTodosByNoteIds(Iterable<String> noteIds) async {
    final idSet = noteIds.toSet();
    if (idSet.isEmpty) return;
    _todos.removeWhere((t) => t.noteId != null && idSet.contains(t.noteId));
  }

  @override
  Future<void> deleteTodo(String id) async {
    _todos.removeWhere((t) => t.id == id);
  }

  @override
  Future<List<Todo>> getAllTodosForSync() async => List<Todo>.of(_todos);

  @override
  Future<void> upsertTodoFromSync(Todo todo) async {
    _todos.removeWhere((t) => t.id == todo.id);
    _todos.add(todo);
  }
}
