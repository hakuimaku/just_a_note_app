// Mục đích: Kiểm thử giao diện thanh tìm kiếm AppSearchBar và lọc tiêu đề tiếng Việt
// trên màn hình Note (ListNoteWidget) và Todo (TodoScreen).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/ui/app_search_bar.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';
import 'package:just_a_note_app/ui/views/todo/todo_screen.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';
import '../../fakes/fake_todo_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  group('AppSearchBar', () {
    testWidgets('hiển thị hint, nhận nhập liệu và xóa query', (
      tester,
    ) async {
      String latestQuery = '';
      var cleared = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            appBar: AppBar(
              title: AppSearchBar(
                query: '',
                hintText: 'Tìm kiếm ghi chú',
                onChanged: (value) => latestQuery = value,
                onClear: () => cleared = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tìm kiếm ghi chú'), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsNothing);

      await tester.enterText(find.byType(TextField), 'di cho');
      expect(latestQuery, 'di cho');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            appBar: AppBar(
              title: AppSearchBar(
                query: 'di cho',
                hintText: 'Tìm kiếm ghi chú',
                onChanged: (value) => latestQuery = value,
                onClear: () => cleared = true,
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cleared, isTrue);
    });

    testWidgets('PullToSearchContainer mặc định ẩn và hiện khi kéo xuống ở đầu list', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: PullToSearchContainer(
              enabled: true,
              query: '',
              hintText: 'Tìm kiếm ghi chú',
              onChanged: (_) {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [ListTile(title: Text('Ghi chú 1'))],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AppSearchBar), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();

      expect(find.byType(AppSearchBar), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(AppSearchBar), findsNothing);
    });

    testWidgets('PullToSearchContainer tự ẩn khi cuộn xuống dưới lúc ô nhập rỗng', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: PullToSearchContainer(
              enabled: true,
              query: '',
              hintText: 'Tìm kiếm ghi chú',
              onChanged: (_) {},
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: 30,
                itemBuilder: (_, index) =>
                    ListTile(title: Text('Ghi chú $index')),
              ),
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(find.byType(AppSearchBar), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.byType(AppSearchBar), findsNothing);
    });

    testWidgets('PullToSearchContainer bấm X khi có chữ sẽ xóa query nhưng giữ thanh search mở', (
      tester,
    ) async {
      var query = '';
      late StateSetter setHostState;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return PullToSearchContainer(
                  enabled: true,
                  query: query,
                  hintText: 'Tìm kiếm ghi chú',
                  onChanged: (value) => setHostState(() => query = value),
                  onClear: () => setHostState(() => query = ''),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [ListTile(title: Text('Ghi chú 1'))],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, 120));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'flutter');
      await tester.pumpAndSettle();
      expect(query, 'flutter');

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(query, '');
      expect(find.byType(AppSearchBar), findsOneWidget);
    });
  });

  group('Lọc tiêu đề tiếng Việt trên Note và Todo', () {
    testWidgets('ListNoteWidget lọc tiêu đề ghi chú không dấu và hiện empty state', (
      tester,
    ) async {
      final now = DateTime.now();
      final settingsRepo = FakeSettingsRepository();
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      final noteRepo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 'n1',
            title: 'Đi chợ cuối tuần',
            content: 'Mua rau',
            createdAt: now,
            updatedAt: now,
          ),
          Note(
            id: 'n2',
            title: 'Học Flutter',
            content: 'MVVM',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );
      final noteVm = NoteViewModel(
        settingsViewModel: settingsVm,
        repository: noteRepo,
      );
      final tagVm = TagViewModel(
        noteViewModel: noteVm,
        repository: FakeTagRepository(),
      );
      addTearDown(() {
        tagVm.dispose();
        noteVm.dispose();
        settingsVm.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ListNoteWidget(
              viewModel: noteVm,
              tagViewModel: tagVm,
              settingsViewModel: settingsVm,
              selectedTag: null,
              searchQuery: 'di cho',
              onSearchChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đi chợ cuối tuần'), findsOneWidget);
      expect(find.text('Học Flutter'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ListNoteWidget(
              viewModel: noteVm,
              tagViewModel: tagVm,
              settingsViewModel: settingsVm,
              selectedTag: null,
              searchQuery: 'khong ton tai',
              onSearchChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không tìm thấy ghi chú nào cho "khong ton tai"'),
        findsOneWidget,
      );
    });

    testWidgets('TodoScreen lọc tiêu đề công việc tiếng Việt qua nhiều ngày', (
      tester,
    ) async {
      final today = DateTime.now();
      final nextWeek = today.add(const Duration(days: 7));
      final todoRepo = FakeTodoRepository(
        initialTodos: [
          Todo(
            id: 't1',
            title: 'Nộp đồ án môn học',
            dueDate: nextWeek,
            createdAt: today,
          ),
          Todo(
            id: 't2',
            title: 'Chạy bộ buổi sáng',
            dueDate: today,
            createdAt: today,
          ),
        ],
      );
      final todoVm = TodoViewModel(repository: todoRepo, holidayApiKey: '');
      addTearDown(todoVm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TodoScreen(
              viewModel: todoVm,
              searchQuery: 'do an',
              onSearchChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nộp đồ án môn học'), findsOneWidget);
      expect(
        find.textContaining(DateFormat('dd/MM/yyyy').format(nextWeek)),
        findsOneWidget,
      );
      expect(find.text('Chạy bộ buổi sáng'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TodoScreen(
              viewModel: todoVm,
              searchQuery: 'khong co viec',
              onSearchChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không tìm thấy công việc nào cho "khong co viec"'),
        findsOneWidget,
      );
    });

    testWidgets('TodoScreen tab Tổng quan kéo xuống mở được AppSearchBar', (
      tester,
    ) async {
      final todoVm = TodoViewModel(
        repository: FakeTodoRepository(),
        holidayApiKey: '',
      );
      addTearDown(todoVm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TodoScreen(
              viewModel: todoVm,
              onSearchChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tổng quan'));
      await tester.pumpAndSettle();

      expect(find.byType(AppSearchBar), findsNothing);

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 120));
      await tester.pumpAndSettle();

      expect(find.byType(AppSearchBar), findsOneWidget);
    });
  });
}
