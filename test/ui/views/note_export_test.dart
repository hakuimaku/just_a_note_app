import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/services/note_export_service.dart';
import 'package:just_a_note_app/ui/viewModels/auth_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/todo_view_model.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';
import 'package:just_a_note_app/ui/views/settings/settings_screen.dart';

import '../../fakes/fake_auth_service.dart';
import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';
import '../../fakes/fake_todo_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  group('NoteEditorScreen export .txt', () {
    const testChannel = MethodChannel('test/note_editor_export');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, null);
    });

    testWidgets('xuất 1 bấm không hiện dialog khi chưa trùng tên', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        calls.add(call);
        return {'status': 'written', 'fileName': 'Kế hoạch.txt'};
      });

      final settingsVm = SettingsViewModel(
        repository: FakeSettingsRepository(),
      );
      final noteVm = NoteViewModel(
        settingsViewModel: settingsVm,
        repository: FakeNoteRepository(),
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

      final note = Note(
        id: 'n1',
        title: 'Kế hoạch',
        content: 'Nội dung chi tiết',
        createdAt: DateTime(2026, 12, 6, 7, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: NoteEditorScreen(
            viewModel: noteVm,
            tagViewModel: tagVm,
            settingsViewModel: settingsVm,
            note: note,
            exportService: NoteExportService(
              channel: testChannel,
              useNativeChannel: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Xuất'), findsOneWidget);
      await tester.tap(find.text('Xuất'));
      await tester.pumpAndSettle();

      expect(find.text('File đã tồn tại'), findsNothing);
      expect(
        find.text('Đã xuất "Kế hoạch.txt" vào Downloads'),
        findsOneWidget,
      );
      expect(calls.length, 1);
      final args = Map<String, dynamic>.from(calls.first.arguments as Map);
      expect(args['fileName'], 'Kế hoạch.txt');
      expect(args['content'], 'Kế hoạch\n\nNội dung chi tiết');
      expect(args['treeUri'], isNull);
    });

    testWidgets('hiện dialog khi trùng tên và hỗ trợ Tạo tên mới', (
      tester,
    ) async {
      final strategies = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final strategy = args['conflictStrategy'] as String;
        strategies.add(strategy);
        if (strategy == 'ask') {
          return {'status': 'exists', 'fileName': 'Kế hoạch.txt'};
        }
        return {'status': 'written', 'fileName': 'Kế hoạch (1).txt'};
      });

      final settingsVm = SettingsViewModel(
        repository: FakeSettingsRepository(
          storedSettings: const AppSettings(
            exportPath: 'content://tree/custom',
            exportPathLabel: 'Documents/Notes',
          ),
        ),
      );
      final noteVm = NoteViewModel(
        settingsViewModel: settingsVm,
        repository: FakeNoteRepository(),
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

      final note = Note(
        id: 'n1',
        title: 'Kế hoạch',
        content: 'Nội dung chi tiết',
        createdAt: DateTime(2026, 12, 6, 7, 30),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: NoteEditorScreen(
            viewModel: noteVm,
            tagViewModel: tagVm,
            settingsViewModel: settingsVm,
            note: note,
            exportService: NoteExportService(
              channel: testChannel,
              useNativeChannel: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xuất'));
      await tester.pumpAndSettle();

      expect(find.text('File đã tồn tại'), findsOneWidget);
      expect(find.text('Ghi đè'), findsOneWidget);
      expect(find.text('Tạo tên mới'), findsOneWidget);

      await tester.tap(find.text('Tạo tên mới'));
      await tester.pumpAndSettle();

      expect(strategies, ['ask', 'rename']);
      expect(
        find.text('Đã xuất "Kế hoạch (1).txt" vào Documents/Notes'),
        findsOneWidget,
      );
    });
  });

  group('SettingsScreen export path', () {
    const testChannel = MethodChannel('test/settings_export');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, null);
    });

    testWidgets('chọn thư mục xuất và khôi phục mặc định trong Settings', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, (call) async {
        return {'uri': 'content://tree/notes', 'label': 'Documents/Notes'};
      });

      final settingsVm = SettingsViewModel(
        repository: FakeSettingsRepository(),
      );
      final noteVm = NoteViewModel(
        settingsViewModel: settingsVm,
        repository: FakeNoteRepository(),
      );
      final tagVm = TagViewModel(
        noteViewModel: noteVm,
        repository: FakeTagRepository(),
      );
      final todoVm = TodoViewModel(repository: FakeTodoRepository());
      final authVm = AuthViewModel(authService: FakeAuthService());
      addTearDown(() {
        authVm.dispose();
        todoVm.dispose();
        tagVm.dispose();
        noteVm.dispose();
        settingsVm.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SettingsScreen(
              settingsViewModel: settingsVm,
              noteViewModel: noteVm,
              tagViewModel: tagVm,
              todoViewModel: todoVm,
              authViewModel: authVm,
              exportService: NoteExportService(
                channel: testChannel,
                useNativeChannel: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final exportTile = find.text('Thư mục xuất ghi chú (.txt)');
      await tester.scrollUntilVisible(exportTile, 200);
      expect(find.text('Downloads (Mặc định)'), findsOneWidget);

      await tester.tap(exportTile);
      await tester.pumpAndSettle();

      expect(settingsVm.settings.exportPath, 'content://tree/notes');
      expect(find.text('Documents/Notes'), findsOneWidget);

      await tester.tap(exportTile);
      await tester.pumpAndSettle();
      expect(find.text('Khôi phục mặc định (Downloads)'), findsOneWidget);

      await tester.tap(find.text('Khôi phục mặc định (Downloads)'));
      await tester.pumpAndSettle();

      expect(settingsVm.settings.exportPath, isNull);
      expect(find.text('Downloads (Mặc định)'), findsOneWidget);
    });
  });
}
