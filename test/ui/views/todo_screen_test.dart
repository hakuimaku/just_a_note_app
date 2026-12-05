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

    // Tap Checkbox của todo đã xong (uncheck)
    final t2Checkbox = find.descendant(
      of: find.byKey(const ValueKey('t2')),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(t2Checkbox);
    await tester.pumpAndSettle();
    await tester.tap(t2Checkbox);
    await tester.pumpAndSettle();
    expect(
      vm.todosForSelectedDay.firstWhere((t) => t.id == 't2').isDone,
      isFalse,
    );

    // Tap Checkbox của todo chưa xong (check -> mở khóa first_todo dialog)
    final t1Checkbox = find.descendant(
      of: find.byKey(const ValueKey('t1')),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(t1Checkbox);
    await tester.pumpAndSettle();
    await tester.tap(t1Checkbox);
    await tester.pumpAndSettle();
    expect(find.text('Mở khóa huy hiệu!'), findsOneWidget);

    await tester.tap(find.text('Tuyệt vời'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'TodoScreen mở chọn tháng/năm khi bấm tiêu đề lịch và quay lại Hôm nay',
    (tester) async {
      final now = DateTime.now();
      final vm = TodoViewModel(
        repository: FakeTodoRepository(),
        holidayApiKey: '',
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: TodoScreen(viewModel: vm)),
        ),
      );
      await tester.pumpAndSettle();

      // Đang ở đúng ngày & tháng hiện tại nên nút Hôm nay ẩn
      expect(find.text('Hôm nay'), findsNothing);

      // Bấm vào tiêu đề "Tháng X năm YYYY" để mở hộp thoại chọn tháng/năm
      await tester.tap(find.text('Tháng ${now.month} năm ${now.year}'));
      await tester.pumpAndSettle();
      expect(find.text('Năm ${now.year}'), findsOneWidget);

      // Chuyển sang năm sau và chọn Tháng 1
      await tester.tap(find.byTooltip('Năm sau'));
      await tester.pumpAndSettle();
      expect(find.text('Năm ${now.year + 1}'), findsOneWidget);

      await tester.tap(find.text('Thg 1'));
      await tester.pumpAndSettle();

      expect(vm.focusedMonth.year, now.year + 1);
      expect(vm.focusedMonth.month, 1);
      expect(find.text('Tháng 1 năm ${now.year + 1}'), findsOneWidget);
      expect(find.text('Hôm nay'), findsOneWidget);

      // Bấm nút Hôm nay để quay lại đúng ngày/tháng hiện tại
      await tester.tap(find.text('Hôm nay'));
      await tester.pumpAndSettle();

      expect(vm.focusedMonth.year, now.year);
      expect(vm.focusedMonth.month, now.month);
      expect(vm.selectedDay.year, now.year);
      expect(vm.selectedDay.month, now.month);
      expect(vm.selectedDay.day, now.day);
      expect(find.text('Hôm nay'), findsNothing);
    },
  );

  testWidgets(
    'Tab Tổng quan bấm vào todo sẽ chuyển sang tab Lịch và focus đúng todo đó',
    (tester) async {
      final now = DateTime.now();
      final targetDate = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 2));
      final vm = TodoViewModel(
        repository: FakeTodoRepository(
          initialTodos: [
            Todo(
              id: 't-overview',
              title: 'Việc từ tab tổng quan',
              dueDate: targetDate,
              createdAt: now,
            ),
          ],
        ),
        holidayApiKey: '',
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: TodoScreen(viewModel: vm)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tổng quan'));
      await tester.pumpAndSettle();
      expect(find.text('Việc từ tab tổng quan'), findsOneWidget);

      await tester.tap(find.text('Việc từ tab tổng quan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(vm.selectedDay.year, targetDate.year);
      expect(vm.selectedDay.month, targetDate.month);
      expect(vm.selectedDay.day, targetDate.day);
      expect(vm.focusedTodoId, 't-overview');

      await tester.pump(const Duration(milliseconds: 1900));
      expect(vm.focusedTodoId, isNull);
    },
  );

  testWidgets(
    'Chạm vào thân TodoCard mở sheet chi tiết thay vì tick hoàn thành',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final repo = FakeTodoRepository(
        initialTodos: [
          Todo(
            id: 't-detail',
            title: 'Họp nhóm cuối tuần',
            description:
                'Chuẩn bị slide demo và tổng hợp các đầu việc còn lại.',
            dueDate: today,
            startTime: '09:30',
            reminderMinutes: const [1440, 0],
            createdAt: now,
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

      await tester.tap(find.text('Họp nhóm cuối tuần'));
      await tester.pumpAndSettle();

      // Không tự tick hoàn thành, mở bottom sheet xem chi tiết
      expect(vm.todosForSelectedDay.first.isDone, isFalse);
      expect(find.text('Đang làm'), findsOneWidget);
      expect(find.text('Trước 1 ngày, Đúng giờ'), findsOneWidget);
      expect(
        find.text('Chuẩn bị slide demo và tổng hợp các đầu việc còn lại.'),
        findsNWidgets(2), // 1 trên card (cắt 1 dòng) + 1 trong sheet chi tiết
      );
      expect(find.text('Hoàn thành'), findsOneWidget);
      expect(find.text('Chỉnh sửa'), findsOneWidget);

      // Bấm Hoàn thành ngay trong sheet chi tiết
      await tester.tap(find.text('Hoàn thành'));
      await tester.pumpAndSettle();
      if (find.text('Tuyệt vời').evaluate().isNotEmpty) {
        await tester.tap(find.text('Tuyệt vời'));
        await tester.pumpAndSettle();
      }
      expect(vm.todosForSelectedDay.first.isDone, isTrue);

      // Mở lại sheet chi tiết: ẩn nhắc nhở và hiện trạng thái Đã hoàn thành + Mở lại + nút Xoá
      await tester.tap(find.text('Họp nhóm cuối tuần'));
      await tester.pumpAndSettle();
      expect(find.text('Đã hoàn thành'), findsOneWidget);
      expect(find.text('Mở lại'), findsOneWidget);
      expect(find.text('Trước 1 ngày, Đúng giờ'), findsNothing);
      expect(find.byIcon(Icons.delete_rounded), findsOneWidget);

      // Bấm Xoá trong sheet chi tiết sẽ mở hộp thoại xác nhận xoá
      await tester.tap(find.byIcon(Icons.delete_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Xoá công việc'), findsOneWidget);
    },
  );
}
