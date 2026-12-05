import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';

import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_todo_repository.dart';

class _FakeNotificationService extends TodoNotificationService {
  final List<Todo> syncedTodos = [];
  final List<String> cancelledTodoIds = [];
  final List<List<Todo>> rescheduledBatches = [];

  @override
  Future<void> init({void Function(String todoId)? onSelectTodo}) async {}

  @override
  Future<void> requestPermissions() async {}

  @override
  Future<void> syncTodo(Todo todo) async {
    syncedTodos.add(todo);
  }

  @override
  Future<void> cancelTodo(String todoId) async {
    cancelledTodoIds.add(todoId);
  }

  @override
  Future<void> rescheduleAll(List<Todo> todos) async {
    rescheduledBatches.add(todos);
  }
}

void main() {
  Todo makeTodo({
    required String id,
    required String title,
    required DateTime dueDate,
    bool isDone = false,
    DateTime? createdAt,
  }) {
    return Todo(
      id: id,
      title: title,
      dueDate: dueDate,
      isDone: isDone,
      createdAt: createdAt ?? DateTime(2026, 5, 1, 8),
    );
  }

  http.Response utf8JsonResponse(Map<String, Object?> body, [int statusCode = 200]) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  group('TodoViewModel - CRUD và marker', () {
    test('tải todos của ngày hiện tại và đánh dấu các ngày có todo trong tháng', () async {
      final today = DateTime.now();
      final otherDayInMonth = DateTime(
        today.year,
        today.month,
        today.day == 1 ? 2 : 1,
      );
      final repo = FakeTodoRepository(
        initialTodos: [
          makeTodo(id: '1', title: 'Việc hôm nay', dueDate: today),
          makeTodo(id: '2', title: 'Việc ngày khác', dueDate: otherDayInMonth),
        ],
      );

      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.todosForSelectedDay.map((t) => t.id), ['1']);
      expect(vm.hasTodoOnDate(today), isTrue);
      expect(vm.hasTodoOnDate(otherDayInMonth), isTrue);
    });

    test('addTodo bỏ qua tiêu đề rỗng, tự trim và hỗ trợ toggleDone / updateTodo / deleteTodo', () async {
      final repo = FakeTodoRepository();
      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      final day = vm.selectedDay;
      await vm.addTodo(title: '   ', dueDate: day);
      expect(vm.todosForSelectedDay, isEmpty);

      await vm.addTodo(
        title: '  Học Flutter  ',
        description: '  Viết unit test  ',
        dueDate: day,
      );
      expect(vm.todosForSelectedDay.length, 1);
      final created = vm.todosForSelectedDay.first;
      expect(created.title, 'Học Flutter');
      expect(created.description, 'Viết unit test');
      expect(created.isDone, isFalse);

      await vm.toggleDone(created);
      expect(vm.todosForSelectedDay.first.isDone, isTrue);

      await vm.updateTodo(
        vm.todosForSelectedDay.first,
        title: 'Học Flutter nâng cao',
      );
      expect(vm.todosForSelectedDay.first.title, 'Học Flutter nâng cao');

      await vm.deleteTodo(vm.todosForSelectedDay.first);
      expect(vm.todosForSelectedDay, isEmpty);
      expect(vm.hasTodoOnDate(day), isFalse);
    });

    test('toggleDone cộng XP một lần duy nhất và không farm XP khi bỏ tích rồi tích lại', () async {
      final repo = FakeTodoRepository();
      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      final today = vm.selectedDay;
      await vm.addTodo(
        title: 'Mục 1',
        dueDate: today,
        endDate: today.add(const Duration(days: 2)),
        startTime: '09:00',
        endTime: '10:30',
      );

      final first = vm.todosForSelectedDay.first;
      final doneReward = await vm.toggleDone(first);
      expect(doneReward, isNotNull);
      expect(doneReward!.xpGained, greaterThan(0));
      final xpAfterFirstDone = vm.progress.totalXp;

      // Bỏ tích rồi tích lại cùng todo đó → không cộng thêm XP
      await vm.toggleDone(vm.todosForSelectedDay.firstWhere((t) => t.id == first.id));
      final repeatReward = await vm.toggleDone(
        vm.todosForSelectedDay.firstWhere((t) => t.id == first.id),
      );
      expect(repeatReward, isNull);
      expect(vm.progress.totalXp, xpAfterFirstDone);
    });
  });

  group('TodoViewModel - đồng bộ moveCheckedToBottom', () {
    test('tự động sắp xếp lại danh sách khi cài đặt moveCheckedToBottom thay đổi', () async {
      final today = DateTime.now();
      final repo = FakeTodoRepository(
        initialTodos: [
          makeTodo(
            id: 'done_first',
            title: 'Đã xong tạo trước',
            dueDate: today,
            isDone: true,
            createdAt: DateTime(2026, 5, 1, 8),
          ),
          makeTodo(
            id: 'open_second',
            title: 'Chưa xong tạo sau',
            dueDate: today,
            isDone: false,
            createdAt: DateTime(2026, 5, 1, 9),
          ),
        ],
      );
      final settingsRepo = FakeSettingsRepository(
        storedSettings: const AppSettings(moveCheckedToBottom: true),
      );
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(settingsVm.dispose);

      final vm = TodoViewModel(
        repository: repo,
        settingsViewModel: settingsVm,
        holidayApiKey: '',
      );
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.todosForSelectedDay.map((t) => t.id), [
        'open_second',
        'done_first',
      ]);

      await settingsVm.setMoveCheckedToBottom(false);
      await Future<void>.delayed(Duration.zero);

      expect(repo.lastMoveCheckedToBottom, isFalse);
      expect(vm.todosForSelectedDay.map((t) => t.id), [
        'done_first',
        'open_second',
      ]);
    });
  });

  group('TodoViewModel - race condition và dispose an toàn', () {
    test('selectDay không để kết quả tải chậm của ngày cũ ghi đè ngày mới chọn', () async {
      final dayA = DateTime(2026, 5, 10);
      final dayB = DateTime(2026, 5, 11);
      final completerA = Completer<List<Todo>>();
      final completerB = Completer<List<Todo>>();

      final repo = FakeTodoRepository();
      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      repo.onGetTodosByDate = (date, _) {
        if (date == dayA) return completerA.future;
        if (date == dayB) return completerB.future;
        return Future.value(const []);
      };

      final futureA = vm.selectDay(dayA);
      final futureB = vm.selectDay(dayB);

      // Ngày B trả về trước, ngày A trả về chậm hơn sau đó
      completerB.complete([makeTodo(id: 'B', title: 'Việc B', dueDate: dayB)]);
      await futureB;
      expect(vm.todosForSelectedDay.map((t) => t.id), ['B']);

      completerA.complete([makeTodo(id: 'A', title: 'Việc A', dueDate: dayA)]);
      await futureA;
      expect(vm.todosForSelectedDay.map((t) => t.id), ['B']);
    });

    test('fetchHolidaysForYear không để response năm cũ ghi đè năm mới', () async {
      final completer2028 = Completer<http.Response>();
      final completer2029 = Completer<http.Response>();

      final client = MockClient((request) {
        final timeMin = request.url.queryParameters['timeMin'] ?? '';
        if (timeMin.startsWith('2028')) return completer2028.future;
        if (timeMin.startsWith('2029')) return completer2029.future;
        return Future.value(utf8JsonResponse({'items': []}));
      });

      final vmWithKey = TodoViewModel(
        repository: FakeTodoRepository(),
        httpClient: client,
        holidayApiKey: 'test-key',
      );
      await Future<void>.delayed(Duration.zero);
      addTearDown(vmWithKey.dispose);

      final req2028 = vmWithKey.fetchHolidaysForYear(2028);
      final req2029 = vmWithKey.fetchHolidaysForYear(2029);

      completer2029.complete(
        utf8JsonResponse({
          'items': [
            {
              'summary': 'Tết Dương lịch 2029',
              'start': {'date': '2029-01-01'},
              'end': {'date': '2029-01-02'},
            },
          ],
        }),
      );
      await req2029;
      expect(vmWithKey.getHolidaysForDay(DateTime(2029, 1, 1)), [
        'Tết Dương lịch 2029',
      ]);

      // Response 2028 đến muộn không được ghi đè kết quả 2029
      completer2028.complete(
        utf8JsonResponse({
          'items': [
            {
              'summary': 'Tết Dương lịch 2028',
              'start': {'date': '2028-01-01'},
              'end': {'date': '2028-01-02'},
            },
          ],
        }),
      );
      await req2028;
      expect(vmWithKey.getHolidaysForDay(DateTime(2029, 1, 1)), [
        'Tết Dương lịch 2029',
      ]);
      expect(vmWithKey.getHolidaysForDay(DateTime(2028, 1, 1)), isEmpty);
    });

    test('dispose khi DB và HTTP đang chờ không gây lỗi notifyListeners sau dispose', () async {
      final dbCompleter = Completer<List<Todo>>();
      final httpCompleter = Completer<http.Response>();

      final repo = FakeTodoRepository()
        ..onGetTodosByDate = (_, _) => dbCompleter.future;
      final client = MockClient((_) => httpCompleter.future);

      final vm = TodoViewModel(
        repository: repo,
        httpClient: client,
        holidayApiKey: 'test-key',
      );
      final holidayFuture = vm.fetchHolidaysForYear(2026);

      vm.dispose();

      dbCompleter.complete(const []);
      httpCompleter.complete(http.Response(jsonEncode({'items': []}), 200));

      await expectLater(holidayFuture, completes);
    });

    test('fetchHolidaysForYear báo lỗi khi offline và retryFetchHolidays tải lại thành công', () async {
      var shouldFail = true;
      final client = MockClient((request) async {
        if (shouldFail) {
          throw Exception('No internet');
        }
        final year = request.url.queryParameters['timeMin']!.substring(0, 4);
        return utf8JsonResponse({
          'items': [
            {
              'summary': 'Quốc khánh',
              'start': {'date': '$year-09-02'},
              'end': {'date': '$year-09-03'},
            },
          ],
        });
      });

      final vm = TodoViewModel(
        repository: FakeTodoRepository(),
        httpClient: client,
        holidayApiKey: 'test-key',
      );
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.holidayError, isNotNull);
      expect(vm.isLoadingHolidays, isFalse);

      shouldFail = false;
      await vm.retryFetchHolidays();

      expect(vm.holidayError, isNull);
      expect(vm.isLoadingHolidays, isFalse);
      expect(
        vm.getHolidaysForDay(DateTime(vm.focusedMonth.year, 9, 2)),
        ['Quốc khánh'],
      );
    });
  });

  group('TodoViewModel - đồng bộ thông báo & focusTodoById', () {
    test('addTodo, updateTodo, toggleDone, deleteTodo và deleteTodosByNoteIds gọi đúng syncTodo/cancelTodo', () async {
      final repo = FakeTodoRepository();
      final notif = _FakeNotificationService();
      final vm = TodoViewModel(
        repository: repo,
        notificationService: notif,
        holidayApiKey: '',
      );
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      final today = vm.selectedDay;
      await vm.addTodo(
        title: 'Họp nhóm',
        dueDate: today,
        noteId: 'note-1',
        reminderMinutes: const [30],
      );
      expect(notif.syncedTodos.length, 1);
      final created = vm.todosForSelectedDay.first;
      expect(created.reminderMinutes, [30]);

      await vm.updateTodo(created, reminderMinutes: const [60, 0]);
      expect(notif.syncedTodos.length, 2);
      expect(notif.syncedTodos.last.reminderMinutes, [60, 0]);

      // Hoàn thành -> hủy nhắc nhở
      await vm.toggleDone(vm.todosForSelectedDay.first);
      expect(notif.cancelledTodoIds, [created.id]);

      // Bỏ hoàn thành -> lên lịch lại nhắc nhở
      await vm.toggleDone(vm.todosForSelectedDay.first);
      expect(notif.syncedTodos.length, 3);

      // Xóa todo -> hủy nhắc nhở
      await vm.deleteTodo(vm.todosForSelectedDay.first);
      expect(notif.cancelledTodoIds.last, created.id);

      // Xóa theo noteId -> hủy nhắc nhở của todo liên kết
      await vm.addTodo(title: 'Theo Note', dueDate: today, noteId: 'note-2');
      final linked = vm.todosForSelectedDay.first;
      await vm.deleteTodosByNoteIds(['note-2']);
      expect(notif.cancelledTodoIds.last, linked.id);
    });

    test('focusTodoById chọn đúng ngày của Todo và gán focusedTodoId', () async {
      final targetDate = DateTime(2026, 12, 25);
      final target = makeTodo(id: 'target-1', title: 'Giáng sinh', dueDate: targetDate);
      final repo = FakeTodoRepository(initialTodos: [target]);
      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      await vm.focusTodoById('target-1');
      expect(vm.focusedTodoId, 'target-1');
      expect(vm.selectedDay.year, 2026);
      expect(vm.selectedDay.month, 12);
      expect(vm.selectedDay.day, 25);

      await vm.focusTodoById('non-existent');
      expect(vm.focusedTodoId, 'target-1');
    });

    test('allTodos tải toàn bộ công việc ở nhiều ngày khác nhau', () async {
      final today = DateTime(2026, 12, 5);
      final tomorrow = DateTime(2026, 12, 6);
      final repo = FakeTodoRepository(
        initialTodos: [
          makeTodo(id: 't1', title: 'Học Flutter', dueDate: today),
          makeTodo(id: 't2', title: 'Đi chợ', dueDate: tomorrow, isDone: true),
        ],
      );
      final vm = TodoViewModel(repository: repo, holidayApiKey: '');
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.allTodos.map((t) => t.id), containsAll(['t1', 't2']));
    });
  });
}
