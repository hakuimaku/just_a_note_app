import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

class TodoViewModel extends ChangeNotifier {
  final TodoRepository _repository;
  final SettingsViewModel? _settingsViewModel;
  final http.Client? _httpClient;
  final String? _holidayApiKey;

  bool _disposed = false;
  late bool _moveCheckedToBottom;

  // Bộ đếm tuần tự chống race condition khi chọn ngày / đổi tháng / tải ngày lễ liên tiếp
  int _todoLoadSeq = 0;
  int _markerLoadSeq = 0;
  int _holidayLoadSeq = 0;

  // Ngày đang chọn trên lịch
  DateTime _selectedDay = DateTime.now();
  DateTime get selectedDay => _selectedDay;

  // Tháng/năm đang hiển thị trên lịch (dùng để fetch holidays và todos markers)
  DateTime _focusedMonth = DateTime.now();
  DateTime get focusedMonth => _focusedMonth;

  // Danh sách todos của ngày đang chọn
  List<Todo> _todosForSelectedDay = [];
  List<Todo> get todosForSelectedDay =>
      List.unmodifiable(_todosForSelectedDay);

  // Set ngày (dạng "yyyy-MM-dd") có todos trong tháng đang xem (dùng vẽ marker)
  Set<String> _todoDatesInMonth = {};
  Set<String> get todoDatesInMonth => _todoDatesInMonth;

  // ---- Holidays (Google Calendar API) ----
  // Map: "yyyy-MM-dd" -> List<tên ngày lễ>
  Map<String, List<String>> _holidays = {};
  Map<String, List<String>> get holidays => _holidays;
  bool _isLoadingHolidays = false;
  bool get isLoadingHolidays => _isLoadingHolidays;
  String? _holidayError;
  String? get holidayError => _holidayError;

  TodoViewModel({
    TodoRepository? repository,
    this._settingsViewModel,
    this._httpClient,
    this._holidayApiKey,
  }) : _repository = repository ?? TodoRepository() {
    _moveCheckedToBottom =
        _settingsViewModel?.settings.moveCheckedToBottom ?? true;
    _settingsViewModel?.addListener(_onSettingsChanged);
    _init();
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
    await fetchHolidaysForYear(_focusedMonth.year);
  }

  // ---- Điều hướng lịch ----
  /// Người dùng bấm chọn 1 ngày trên lịch
  Future<void> selectDay(DateTime day) async {
    _selectedDay = day;
    _safeNotifyListeners();
    await _loadTodosForSelectedDay();
  }

  /// Người dùng chuyển tháng (PageView của table_calendar gọi callback này)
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

  Future<void> reload() async {
    await _loadTodosForSelectedDay();
    if (_disposed) return;
    await _loadTodoMarkers();
  }

  // ---- Holidays (Google Calendar API) ----

  /// Fetch ngày lễ Việt Nam cho năm [year].
  /// API key đọc từ --dart-define-from-file=secrets.json
  Future<void> fetchHolidaysForYear(int year) async {
    final apiKey =
        _holidayApiKey ?? const String.fromEnvironment('HOLIDAY_API_KEY');
    if (apiKey.isEmpty) return;

    final seq = ++_holidayLoadSeq;
    _isLoadingHolidays = true;
    _holidayError = null;
    _safeNotifyListeners();

    try {
      final uri = Uri.parse(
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
          final dayCount =
              endDate.difference(startDate).inDays + 1; // số ngày diễn ra

          for (int i = 0; i < dayCount; i++) {
            final d = startDate.add(Duration(days: i));
            final key = '${d.year}-'
                '${d.month.toString().padLeft(2, '0')}-'
                '${d.day.toString().padLeft(2, '0')}';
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

  Future<void> addTodo({
    required String title,
    String description = '',
    required DateTime dueDate,
  }) async {
    if (title.trim().isEmpty) return;
    final todo = Todo(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.trim(),
      description: description.trim(),
      dueDate: dueDate,
      createdAt: DateTime.now(),
    );
    await _repository.insertTodo(todo);
    if (_disposed) return;
    await reload();
  }

  Future<void> updateTodo(
    Todo todo, {
    String? title,
    String? description,
    DateTime? dueDate,
    bool? isDone,
  }) async {
    final updated = todo.copyWith(
      title: title,
      description: description,
      dueDate: dueDate,
      isDone: isDone,
    );
    await _repository.updateTodo(updated);
    if (_disposed) return;
    await reload();
  }

  Future<void> toggleDone(Todo todo) async {
    await updateTodo(todo, isDone: !todo.isDone);
  }

  Future<void> deleteTodo(Todo todo) async {
    await _repository.deleteTodo(todo.id);
    if (_disposed) return;
    await reload();
  }

  /// Helper: lấy ngày lễ của 1 ngày cụ thể
  List<String> getHolidaysForDay(DateTime day) {
    final key = '${day.year}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    return _holidays[key] ?? [];
  }

  /// Helper: ngày này có todo không (dùng vẽ marker lịch)
  bool hasTodoOnDate(DateTime day) {
    final key = '${day.year}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    return _todoDatesInMonth.contains(key);
  }

  /// Helper: ngày này có ngày lễ không (dùng vẽ marker lịch)
  bool hasHolidayOnDate(DateTime day) => getHolidaysForDay(day).isNotEmpty;
}