import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/todo/todo_screen.dart';

import '../../fakes/fake_todo_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets('TodoScreen toggles done and undone todos without error', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo = FakeTodoRepository(
      initialTodos: [
        Todo(
          id: 't1',
          title: 'Todo chưa xong nhiều ngày có giờ',
          description: 'Mô tả ngắn',
          dueDate: today,
          endDate: today.add(const Duration(days: 2)),
          startTime: '14:00',
          endTime: '16:00',
          isDone: false,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        Todo(
          id: 't2',
          title: 'Todo đã xong hôm nay',
          description: '',
          dueDate: today,
          startTime: '08:00',
          isDone: true,
          completedAt: now.subtract(const Duration(hours: 1)),
          xpAwarded: true,
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
      ],
    );

    final vm = TodoViewModel(repository: repo, holidayApiKey: '');
    addTearDown(vm.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: TodoScreen(viewModel: vm)),
      ),
    );
    await tester.pumpAndSettle();

    // Tap todo đã xong (uncheck)
    await tester.tap(find.text('Todo đã xong hôm nay'));
    await tester.pumpAndSettle();
    expect(
      vm.todosForSelectedDay.firstWhere((t) => t.id == 't2').isDone,
      isFalse,
    );

    // Tap todo chưa xong (check -> mở khóa first_todo dialog)
    await tester.tap(find.text('Todo chưa xong nhiều ngày có giờ'));
    await tester.pumpAndSettle();
    expect(find.text('Mở khóa huy hiệu!'), findsOneWidget);

    await tester.tap(find.text('Tuyệt vời'));
    await tester.pumpAndSettle();
  });
}
