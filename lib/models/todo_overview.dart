import 'todo.dart';

class TodoOverview {
  final int todayTotal;
  final int todayDone;
  final int overdueCount;
  final int upcoming7DaysCount;
  final int totalCount;
  final int totalDone;
  final int completedTodayCount;
  final List<Todo> overdueTodos;
  final List<Todo> pendingTodos;

  const TodoOverview({
    this.todayTotal = 0,
    this.todayDone = 0,
    this.overdueCount = 0,
    this.upcoming7DaysCount = 0,
    this.totalCount = 0,
    this.totalDone = 0,
    this.completedTodayCount = 0,
    this.overdueTodos = const [],
    this.pendingTodos = const [],
  });

  double get todayProgress => todayTotal == 0 ? 0 : todayDone / todayTotal;

  double get overallProgress => totalCount == 0 ? 0 : totalDone / totalCount;
}
