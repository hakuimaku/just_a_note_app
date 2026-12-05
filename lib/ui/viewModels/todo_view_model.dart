import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';
import 'package:just_a_note_app/models/todo_overview.dart';
import 'package:just_a_note_app/repositories/todo_gamification_repository.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

class TodoViewModel extends ChangeNotifier {
  final TodoRepository _repository;
  final TodoGamificationRepository? _gamificationRepository;
  final SettingsViewModel? _settingsViewModel;
  final TodoNotificationService? _notificationService;
  final http.Client? _httpClient;
  final String? _holidayApiKey;

  bool _disposed = false;
  late bool _moveCheckedToBottom;

  // Bộ đếm tuần tự chống race condition khi chọn ngày / đổi tháng / tải ngày lễ liên tiếp
  int _todoLoadSeq = 0;
  int _markerLoadSeq = 0;
  int _overviewLoadSeq = 0;
  int _holidayLoadSeq = 0;
  int _idCounter = 0;

  DateTime _selectedDay = DateTime.now();
  DateTime get selectedDay => _selectedDay;

  DateTime _focusedMonth = DateTime.now();
  DateTime get focusedMonth => _focusedMonth;

  List<Todo> _todosForSelectedDay = [];
  List<Todo> get todosForSelectedDay => List.unmodifiable(_todosForSelectedDay);

  List<Todo> _allTodos = [];
  List<Todo> get allTodos => List.unmodifiable(_allTodos);

  Set<String> _todoDatesInMonth = {};
  Set<String> get todoDatesInMonth => _todoDatesInMonth;

  TodoOverview _overview = const TodoOverview();
  TodoOverview get overview => _overview;

  Set<String> _overdueTodoDates = {};

  TodoProgress _progress = const TodoProgress();
  TodoProgress get progress => _progress;

  Map<String, DateTime> _unlockedAchievements = {};
  Map<String, DateTime> get unlockedAchievements =>
      Map.unmodifiable(_unlockedAchievements);

  Map<String, ({int done, int total})> _noteTodoProgress = {};
  ({int done, int total})? todoProgressForNote(String noteId) =>
      _noteTodoProgress[noteId];

  String? _focusedTodoId;
  String? get focusedTodoId => _focusedTodoId;
  int _focusRequestSeq = 0;
  int get focusRequestSeq => _focusRequestSeq;

  // ---- Holidays (Google Calendar API) ----
  Map<String, List<String>> _holidays = {};
  Map<String, List<String>> get holidays => _holidays;
  bool _isLoadingHolidays = false;
  bool get isLoadingHolidays => _isLoadingHolidays;
  String? _holidayError;
  String? get holidayError => _holidayError;

  TodoViewModel({
    TodoRepository? repository,
    this._gamificationRepository,
    this._settingsViewModel,
    this._notificationService,
    this._httpClient,
    this._holidayApiKey,
  }) : _repository = repository ?? TodoRepository() {
    _moveCheckedToBottom =
        _settingsViewModel?.settings.moveCheckedToBottom ?? true;
    _settingsViewModel?.addListener(_onSettingsChanged);
    _init();
  }

  // Kết hợp microsecond và bộ đếm tăng dần để tránh trùng id khi tạo liên tiếp trong cùng khung thời gian
  String _nextTodoId([int offset = 0]) {
    _idCounter++;
    return '${DateTime.now().microsecondsSinceEpoch}_${_idCounter}_$offset';
  }

  void _onSettingsChanged() {
    if (_disposed) return;
    final newValue = _settingsViewModel?.settings.moveCheckedToBottom;
    if (newValue != null && newValue != _moveCheckedToBottom) {
      _moveCheckedToBottom = newValue;
      _loadTodosForSelectedDay();
    }
  }

  void _safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _settingsViewModel?.removeListener(_onSettingsChanged);
    super.dispose();
  }

  Future<void> _init() async {
    await _loadTodosForSelectedDay();
    if (_disposed) return;
    await _loadTodoMarkers();
    if (_disposed) return;
    await _loadOverview();
    if (_disposed) return;
    await _loadNoteTodoProgress();
    if (_disposed) return;
    await _loadGamification();
    if (_disposed) return;
    await fetchHolidaysForYear(_focusedMonth.year);
  }

  // ---- Điều hướng lịch ----
  Future<void> selectDay(DateTime day) async {
    final monthChanged =
        day.year != _focusedMonth.year || day.month != _focusedMonth.month;
    final yearChanged = day.year != _focusedMonth.year;
    _selectedDay = day;
    if (monthChanged) {
      _focusedMonth = day;
    }
    _safeNotifyListeners();
    await _loadTodosForSelectedDay();
    if (_disposed) return;
    if (monthChanged) {
      await _loadTodoMarkers();
      if (_disposed) return;
    }
    if (yearChanged) {
      await fetchHolidaysForYear(day.year);
    }
  }

  Future<void> onPageChanged(DateTime focusedDay) async {
    final bool yearChanged = focusedDay.year != _focusedMonth.year;
    _focusedMonth = focusedDay;
    _safeNotifyListeners();
    await _loadTodoMarkers();
    if (_disposed) return;
    if (yearChanged) {
      await fetchHolidaysForYear(focusedDay.year);
    }
  }

  // Hàm dùng chung để nhảy đúng ngày và đánh dấu focus một Todo cụ thể trên TodoScreen
  Future<void> focusTodo(Todo todo) async {
    _focusedTodoId = todo.id;
    _focusRequestSeq++;
    await selectDay(todo.dueDate);
  }

  Future<void> focusTodoById(String todoId) async {
    final todo = await _repository.getTodoById(todoId);
    if (_disposed || todo == null) return;
    await focusTodo(todo);
  }

  void clearFocusedTodo() {
    if (_focusedTodoId == null) return;
    _focusedTodoId = null;
    _safeNotifyListeners();
  }

  // ---- Nội bộ: load dữ liệu ----
  Future<void> _loadTodosForSelectedDay() async {
    final seq = ++_todoLoadSeq;
    final todos = await _repository.getTodosByDate(
      _selectedDay,
      moveCheckedToBottom: _moveCheckedToBottom,
    );
    if (_disposed || seq != _todoLoadSeq) return;
    _todosForSelectedDay = todos;
    _safeNotifyListeners();
  }

  Future<void> _loadTodoMarkers() async {
    final seq = ++_markerLoadSeq;
    final dates = await _repository.getTodoDatesInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    if (_disposed || seq != _markerLoadSeq) return;
    _todoDatesInMonth = dates;
    _safeNotifyListeners();
  }

  Future<void> _loadOverview() async {
    final seq = ++_overviewLoadSeq;
    final data = await _repository.getOverview();
    final allTodos = await _repository.getAllTodos();
    if (_disposed || seq != _overviewLoadSeq) return;
    _overview = data;
    _allTodos = allTodos;
    // Trải đủ các ngày trong [dueDate, endDate] của todo quá hạn để lịch tô đỏ đúng mọi ngày liên quan
    final overdueDates = <String>{};
    for (final todo in data.overdueTodos) {
      var cursor = DateTime(
        todo.dueDate.year,
        todo.dueDate.month,
        todo.dueDate.day,
      );
      final end = DateTime(
        todo.endDate.year,
        todo.endDate.month,
        todo.endDate.day,
      );
      while (!cursor.isAfter(end)) {
        overdueDates.add(Todo.formatDateOnly(cursor));
        cursor = cursor.add(const Duration(days: 1));
      }
    }
    _overdueTodoDates = overdueDates;
    _safeNotifyListeners();
  }

  Future<void> _loadGamification() async {
    final repo = _gamificationRepository;
    if (repo == null) return;
    final progress = await repo.getProgress();
    final unlocked = await repo.getUnlockedAchievements();
    if (_disposed) return;
    _progress = progress;
    _unlockedAchievements = {
      for (final item in unlocked) item.id: item.unlockedAt,
    };
    _safeNotifyListeners();
  }

  Future<void> _loadNoteTodoProgress() async {
    final progressByNote = await _repository.getTodoProgressByNote();
    if (_disposed) return;
    _noteTodoProgress = progressByNote;
    _safeNotifyListeners();
  }

  Future<void> reload() async {
    await _loadTodosForSelectedDay();
    if (_disposed) return;
    await _loadTodoMarkers();
    if (_disposed) return;
    await _loadOverview();
    if (_disposed) return;
    await _loadNoteTodoProgress();
    if (_disposed) return;
    await _loadGamification();
  }

  // ---- Holidays (Google Calendar API) ----
  // API key đọc từ --dart-define-from-file=secrets.json; bỏ qua nếu chưa cấu hình
  Future<void> fetchHolidaysForYear(int year) async {
    final apiKey =
        _holidayApiKey ?? const String.fromEnvironment('HOLIDAY_API_KEY');
    if (apiKey.isEmpty) return;

    final seq = ++_holidayLoadSeq;
    _isLoadingHolidays = true;
    _holidayError = null;
    _safeNotifyListeners();

    try {
      final uri =
          Uri.parse(
            'https://www.googleapis.com/calendar/v3/calendars/'
            'vi.vietnamese%23holiday%40group.v.calendar.google.com/events',
          ).replace(
            queryParameters: {
              'key': apiKey,
              'timeMin': '$year-01-01T00:00:00Z',
              'timeMax': '$year-12-31T23:59:59Z',
              'singleEvents': 'true',
            },
          );
      final responseFuture = _httpClient != null
          ? _httpClient.get(uri)
          : http.get(uri);
      final response = await responseFuture.timeout(
        const Duration(seconds: 10),
      );
      if (_disposed || seq != _holidayLoadSeq) return;

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final items = (json['items'] as List?) ?? [];
        final Map<String, List<String>> result = {};

        for (final item in items) {
          final summary = item['summary'] as String? ?? '';
          final startStr = item['start']?['date'] as String?;
          final endStr = item['end']?['date'] as String?;
          if (startStr == null) continue;

          final startDate = DateTime.parse(startStr);
          // end.date của Google Calendar là exclusive → trừ 1
          final endDate = endStr != null
              ? DateTime.parse(endStr).subtract(const Duration(days: 1))
              : startDate;
          final dayCount = endDate.difference(startDate).inDays + 1;

          for (int i = 0; i < dayCount; i++) {
            final d = startDate.add(Duration(days: i));
            final key = Todo.formatDateOnly(d);
            result.putIfAbsent(key, () => []).add(summary);
          }
        }
        _holidays = result;
      } else {
        _holidayError = 'Lỗi API: ${response.statusCode}';
      }
    } catch (_) {
      if (_disposed || seq != _holidayLoadSeq) return;
      _holidayError = 'Không thể tải ngày lễ. Kiểm tra kết nối mạng.';
    } finally {
      if (!_disposed && seq == _holidayLoadSeq) {
        _isLoadingHolidays = false;
        _safeNotifyListeners();
      }
    }
  }

  Future<void> retryFetchHolidays() => fetchHolidaysForYear(_focusedMonth.year);

  // ---- CRUD Todo ----

  // Đảm bảo endDate luôn >= startDate theo ngày thuần (bỏ phần giờ)
  DateTime _normalizeEndDate(DateTime startDate, DateTime? endDate) {
    final startOnly = DateTime(startDate.year, startDate.month, startDate.day);
    if (endDate == null) return startOnly;
    final endOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return endOnly.isBefore(startOnly) ? startOnly : endOnly;
  }

  Future<void> addTodo({
    required String title,
    String description = '',
    required DateTime dueDate,
    DateTime? endDate,
    String? startTime,
    String? endTime,
    String? noteId,
    List<int> reminderMinutes = const [],
  }) async {
    if (title.trim().isEmpty) return;
    final startOnly = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final normalizedEnd = _normalizeEndDate(startOnly, endDate);
    final todo = Todo(
      id: _nextTodoId(),
      title: title.trim(),
      description: description.trim(),
      dueDate: startOnly,
      endDate: normalizedEnd,
      startTime: startTime,
      endTime: endTime,
      createdAt: DateTime.now(),
      noteId: noteId,
      reminderMinutes: reminderMinutes,
    );
    await _repository.insertTodo(todo);
    await _notificationService?.syncTodo(todo);
    if (_disposed) return;
    await reload();
  }

  Future<void> updateTodo(
    Todo todo, {
    String? title,
    String? description,
    DateTime? dueDate,
    DateTime? endDate,
    String? startTime,
    bool clearStartTime = false,
    String? endTime,
    bool clearEndTime = false,
    bool? isDone,
    String? noteId,
    bool clearNoteId = false,
    List<int>? reminderMinutes,
  }) async {
    final nextStart = dueDate ?? todo.dueDate;
    final nextEnd = _normalizeEndDate(nextStart, endDate ?? todo.endDate);
    final updated = todo.copyWith(
      title: title,
      description: description,
      dueDate: nextStart,
      endDate: nextEnd,
      startTime: startTime,
      clearStartTime: clearStartTime,
      endTime: endTime,
      clearEndTime: clearEndTime,
      isDone: isDone,
      noteId: noteId,
      clearNoteId: clearNoteId,
      reminderMinutes: reminderMinutes,
    );
    await _repository.updateTodo(updated);
    await _notificationService?.syncTodo(updated);
    if (_disposed) return;
    await reload();
  }

  Future<CompletionReward?> toggleDone(Todo todo) async {
    final markingDone = !todo.isDone;
    final now = DateTime.now();

    // Bỏ hoàn thành không thu hồi XP đã cộng; giữ xpAwarded = true để chống cộng trùng khi tick lại
    if (!markingDone) {
      final updated = todo.copyWith(isDone: false, clearCompletedAt: true);
      await _repository.updateTodo(updated);
      await _notificationService?.syncTodo(updated);
      if (_disposed) return null;
      await reload();
      return null;
    }

    final updated = todo.copyWith(
      isDone: true,
      completedAt: now,
      xpAwarded: true,
    );
    await _repository.updateTodo(updated);
    await _notificationService?.cancelTodo(todo.id);
    if (_disposed) return null;

    final nextOverview = await _repository.getOverview(now);
    if (_disposed) return null;

    final eval = TodoGamificationEngine.evaluateTodoCompleted(
      currentProgress: _progress,
      unlockedIds: _unlockedAchievements.keys.toSet(),
      todoEndDate: todo.endDate,
      alreadyAwardedXp: todo.xpAwarded,
      completedTodayCount: nextOverview.completedTodayCount,
      now: now,
    );

    if (eval.reward.hasAnyReward) {
      _progress = eval.nextProgress;
      for (final item in eval.newlyUnlocked) {
        _unlockedAchievements[item.id] = item.unlockedAt;
      }
      final gamificationRepo = _gamificationRepository;
      if (gamificationRepo != null) {
        await gamificationRepo.saveProgress(eval.nextProgress);
        await gamificationRepo.unlockAchievements(eval.newlyUnlocked);
      }
    }

    if (_disposed) return eval.reward.hasAnyReward ? eval.reward : null;
    await reload();
    return eval.reward.hasAnyReward ? eval.reward : null;
  }

  Future<void> deleteTodo(Todo todo) async {
    await _repository.deleteTodo(todo.id);
    await _notificationService?.cancelTodo(todo.id);
    if (_disposed) return;
    await reload();
  }

  Future<void> syncAllNotifications() async {
    final service = _notificationService;
    if (service == null) return;
    final data = await _repository.getOverview();
    if (_disposed) return;
    await service.rescheduleAll(data.pendingTodos);
  }

  Future<List<Todo>> getTodosByNoteId(String noteId) {
    return _repository.getTodosByNoteId(
      noteId,
      moveCheckedToBottom: _moveCheckedToBottom,
    );
  }

  Future<int> countTodosByNoteIds(Iterable<String> noteIds) {
    return _repository.countTodosByNoteIds(noteIds);
  }

  Future<void> deleteTodosByNoteIds(Iterable<String> noteIds) async {
    final ids = noteIds.toList();
    if (ids.isEmpty) return;
    final service = _notificationService;
    if (service != null) {
      for (final noteId in ids) {
        final linkedTodos = await _repository.getTodosByNoteId(noteId);
        for (final todo in linkedTodos) {
          await service.cancelTodo(todo.id);
        }
      }
    }
    await _repository.deleteTodosByNoteIds(ids);
    if (_disposed) return;
    await reload();
  }

  // ---- Helpers ----
  List<String> getHolidaysForDay(DateTime day) =>
      _holidays[Todo.formatDateOnly(day)] ?? [];

  bool hasTodoOnDate(DateTime day) =>
      _todoDatesInMonth.contains(Todo.formatDateOnly(day));

  bool hasOverdueTodoOnDate(DateTime day) =>
      _overdueTodoDates.contains(Todo.formatDateOnly(day));

  bool hasHolidayOnDate(DateTime day) => getHolidaysForDay(day).isNotEmpty;

  bool isAchievementUnlocked(String id) =>
      _unlockedAchievements.containsKey(id);
}
