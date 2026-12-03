import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';

class FakeTodoRepository implements TodoRepository {
  final List<Todo> _todos;

  Future<List<Todo>> Function(DateTime date, bool moveCheckedToBottom)?
  onGetTodosByDate;

  bool? lastMoveCheckedToBottom;

  FakeTodoRepository({List<Todo>? initialTodos})
    : _todos = List<Todo>.of(initialTodos ?? const []);

  List<Todo> get storedTodos => List.unmodifiable(_todos);

  String _dateKey(DateTime d) => d.toIso8601String().substring(0, 10);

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
    final result = _todos.where((t) => _dateKey(t.dueDate) == key).toList();
    result.sort((a, b) {
      if (moveCheckedToBottom && a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return result;
  }

  @override
  Future<Set<String>> getTodoDatesInMonth(int year, int month) async {
    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    return _todos
        .map((t) => _dateKey(t.dueDate))
        .where((key) => key.startsWith(prefix))
        .toSet();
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
  Future<void> deleteTodo(String id) async {
    _todos.removeWhere((t) => t.id == id);
  }
}
