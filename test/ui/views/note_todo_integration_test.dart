import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/confirm_delete_note_dialog.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';
import 'package:just_a_note_app/ui/views/todo/todo_screen.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';
import '../../fakes/fake_todo_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets('TodoScreen hiển thị nhãn Note liên kết và bấm vào mở NoteEditorScreen', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final note = Note(
      id: 'n1',
      title: 'Kế hoạch sprint',
      content: 'Chi tiết kế hoạch',
      createdAt: now,
    );

    final settingsVm = SettingsViewModel(repository: FakeSettingsRepository());
    final noteVm = NoteViewModel(
      settingsViewModel: settingsVm,
      repository: FakeNoteRepository(initialNotes: [note]),
    );
    final tagVm = TagViewModel(
      noteViewModel: noteVm,
      repository: FakeTagRepository(),
    );
    final todoVm = TodoViewModel(
      settingsViewModel: settingsVm,
      repository: FakeTodoRepository(
        initialTodos: [
          Todo(
            id: 't1',
            title: 'Chốt thiết kế DB',
            dueDate: today,
            createdAt: now,
            noteId: 'n1',
          ),
        ],
      ),
      holidayApiKey: '',
    );
    addTearDown(() {
      todoVm.dispose();
      tagVm.dispose();
      noteVm.dispose();
      settingsVm.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TodoScreen(
            viewModel: todoVm,
            noteViewModel: noteVm,
            tagViewModel: tagVm,
            settingsViewModel: settingsVm,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kế hoạch sprint'), findsOneWidget);

    await tester.tap(find.text('Kế hoạch sprint'));
    await tester.pumpAndSettle();

    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(find.text('Việc cần làm (0/1)'), findsOneWidget);
  });

  testWidgets('NoteEditorScreen tự lưu Note mới khi tạo Todo gắn sẵn noteId và cập nhật footer', (
    tester,
  ) async {
    final settingsVm = SettingsViewModel(repository: FakeSettingsRepository());
    final noteRepo = FakeNoteRepository();
    final noteVm = NoteViewModel(
      settingsViewModel: settingsVm,
      repository: noteRepo,
    );
    final tagVm = TagViewModel(
      noteViewModel: noteVm,
      repository: FakeTagRepository(),
    );
    final todoRepo = FakeTodoRepository();
    final todoVm = TodoViewModel(
      settingsViewModel: settingsVm,
      repository: todoRepo,
      holidayApiKey: '',
    );
    addTearDown(() {
      todoVm.dispose();
      tagVm.dispose();
      noteVm.dispose();
      settingsVm.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: NoteEditorScreen(
          viewModel: noteVm,
          tagViewModel: tagVm,
          settingsViewModel: settingsVm,
          todoViewModel: todoVm,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Nhập tiêu đề Note mới rồi bấm nút thêm công việc ở footer
    await tester.enterText(find.byType(TextField).first, 'Ghi chú học tập');
    await tester.tap(find.byTooltip('Thêm công việc'));
    await tester.pumpAndSettle();

    // Note đã được tự động lưu và TodoEditorDialog khóa chip đúng tên Note
    expect(noteVm.notes.length, 1);
    final createdNoteId = noteVm.notes.first.id;
    expect(find.text('Ghi chú học tập'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề *'),
      'Làm bài tập Flutter',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Thêm'));
    await tester.pumpAndSettle();

    expect(todoRepo.storedTodos.length, 1);
    expect(todoRepo.storedTodos.first.noteId, createdNoteId);
    expect(find.text('Việc cần làm (0/1)'), findsOneWidget);

    // Mở BottomSheet footer để kiểm tra danh sách Todo
    await tester.tap(find.text('Việc cần làm (0/1)'));
    await tester.pumpAndSettle();
    expect(find.text('Làm bài tập Flutter'), findsOneWidget);
  });

  testWidgets('ConfirmDelete.showWithTodoOption hiển thị checkbox khi có todo liên kết và trả về lựa chọn', (
    tester,
  ) async {
    ConfirmDeleteResult? capturedResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () async {
                    capturedResult = await ConfirmDelete.showWithTodoOption(
                      context,
                      title: 'Note có việc',
                      linkedTodoCount: 2,
                    );
                  },
                  child: const Text('OpenWithTodos'),
                ),
                TextButton(
                  onPressed: () async {
                    capturedResult = await ConfirmDelete.showWithTodoOption(
                      context,
                      title: 'Note trống',
                      linkedTodoCount: 0,
                    );
                  },
                  child: const Text('OpenWithoutTodos'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OpenWithTodos'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa luôn 2 công việc đi kèm'), findsOneWidget);

    await tester.tap(find.text('Xóa luôn 2 công việc đi kèm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Xóa'));
    await tester.pumpAndSettle();

    expect(capturedResult?.confirmed, isTrue);
    expect(capturedResult?.deleteLinkedTodos, isTrue);

    await tester.tap(find.text('OpenWithoutTodos'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Xóa'));
    await tester.pumpAndSettle();

    expect(capturedResult?.confirmed, isTrue);
    expect(capturedResult?.deleteLinkedTodos, isFalse);
  });

  testWidgets('Nút mở TodoScreen bên trái nút + và mục Xem trên lịch gọi focusTodo đúng ngày và highlight', (
    tester,
  ) async {
    final now = DateTime.now();
    final targetDate = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 3),
    );
    final note = Note(
      id: 'n-focus',
      title: 'Note có lịch',
      content: 'Nội dung',
      createdAt: now,
    );
    final todo1 = Todo(
      id: 't-first',
      title: 'Việc ưu tiên 1',
      dueDate: targetDate,
      createdAt: now,
      noteId: 'n-focus',
    );
    final todo2 = Todo(
      id: 't-second',
      title: 'Việc ưu tiên 2',
      dueDate: targetDate.add(const Duration(days: 1)),
      createdAt: now.add(const Duration(minutes: 1)),
      noteId: 'n-focus',
    );

    final settingsVm = SettingsViewModel(repository: FakeSettingsRepository());
    final noteVm = NoteViewModel(
      settingsViewModel: settingsVm,
      repository: FakeNoteRepository(initialNotes: [note]),
    );
    final tagVm = TagViewModel(
      noteViewModel: noteVm,
      repository: FakeTagRepository(),
    );
    final todoVm = TodoViewModel(
      settingsViewModel: settingsVm,
      repository: FakeTodoRepository(initialTodos: [todo1, todo2]),
      holidayApiKey: '',
    );
    addTearDown(() {
      todoVm.dispose();
      tagVm.dispose();
      noteVm.dispose();
      settingsVm.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TodoScreen(
            viewModel: todoVm,
            noteViewModel: noteVm,
            tagViewModel: tagVm,
            settingsViewModel: settingsVm,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Nhảy sang NoteEditorScreen bằng cách mở trực tiếp route trên Navigator của TodoScreen
    final navContext = tester.element(find.byType(TodoScreen));
    Navigator.of(navContext).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          viewModel: noteVm,
          tagViewModel: tagVm,
          settingsViewModel: settingsVm,
          todoViewModel: todoVm,
          note: note,
          onOpenTodoScreen: (targetTodo) {
            if (targetTodo != null) {
              todoVm.focusTodo(targetTodo);
            }
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mở BottomSheet Todo trong Note
    await tester.tap(find.text('Việc cần làm (0/2)'));
    await tester.pumpAndSettle();

    // Kiểm tra nút mở TodoScreen nằm bên trái nút thêm (+)
    final openBtn = find.byTooltip('Mở màn hình To-do');
    final addBtn = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byTooltip('Thêm công việc'),
    );
    expect(openBtn, findsOneWidget);
    expect(addBtn, findsOneWidget);
    expect(
      tester.getTopLeft(openBtn).dx,
      lessThan(tester.getTopLeft(addBtn).dx),
    );

    // Bấm nút ở header -> thoát về TodoScreen và focus vào todo ưu tiên đầu tiên (t-first)
    await tester.tap(openBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TodoScreen), findsOneWidget);
    expect(todoVm.selectedDay.year, targetDate.year);
    expect(todoVm.selectedDay.month, targetDate.month);
    expect(todoVm.selectedDay.day, targetDate.day);
    expect(todoVm.focusedTodoId, 't-first');

    // Sau 1.8s highlight tự động tắt
    await tester.pump(const Duration(milliseconds: 1900));
    expect(todoVm.focusedTodoId, isNull);
  });

  testWidgets('NoteCard hiển thị tiến độ todo dạng done/total ở bên phải ngày', (
    tester,
  ) async {
    final note = Note(
      id: 'n-card',
      title: 'Ghi chú có todo',
      content: 'Nội dung',
      createdAt: DateTime(2026, 12, 3),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              NoteCard(
                note: note,
                timeText: '03/12/2026',
                todoProgress: (done: 2, total: 5),
                onTap: () {},
              ),
              NoteCard(
                note: note,
                timeText: '02/12/2026',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    final timeFinder = find.text('03/12/2026');
    final badgeFinder = find.text('2/5');
    expect(timeFinder, findsOneWidget);
    expect(badgeFinder, findsOneWidget);
    expect(
      tester.getTopLeft(badgeFinder).dx,
      greaterThan(tester.getTopLeft(timeFinder).dx),
    );
    expect(find.byIcon(Icons.checklist_rounded), findsOneWidget);
  });
}
