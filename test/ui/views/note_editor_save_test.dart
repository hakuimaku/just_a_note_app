import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/add_button.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';
import 'package:just_a_note_app/ui/views/note/note_editor_screen.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';

class _DelayedSave extends FakeNoteRepository {
  _DelayedSave()
    : super(
        initialNotes: [
          Note(
            id: 'a',
            title: 'Original',
            content: 'body',
            createdAt: DateTime(2026),
          ),
        ],
      );
  final write = Completer<void>();
  int calls = 0;

  @override
  Future<Note> insertNote(Note note) async {
    if (++calls == 1) await write.future;
    return super.insertNote(note);
  }

  @override
  Future<Note> updateNote(Note note, {bool toFront = false}) async {
    if (++calls == 1) await write.future;
    return super.updateNote(note, toFront: toFront);
  }
}

void main() {
  final editor = find.byType(NoteEditorScreen);
  final title = find.byType(TextField).first;
  Future<NoteViewModel> setup(WidgetTester tester, _DelayedSave repo) async {
    final vm = NoteViewModel(repository: repo);
    final tags = TagViewModel(
      noteViewModel: vm,
      repository: FakeTagRepository(),
    );
    final settings = SettingsViewModel(repository: FakeSettingsRepository());
    addTearDown(() {
      tags.dispose();
      settings.dispose();
      vm.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          floatingActionButton: AddButton(
            viewModel: vm,
            tagViewModel: tags,
            settingsViewModel: settings,
          ),
          body: ListNoteWidget(
            viewModel: vm,
            tagViewModel: tags,
            settingsViewModel: settings,
            selectedTag: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return vm;
  }

  testWidgets('Lưu chờ SQLite, chặn back lặp và mở lại với nội dung mới', (
    tester,
  ) async {
    final repo = _DelayedSave();
    await setup(tester, repo);
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.enterText(title, 'Edited');
    await tester.tap(find.byTooltip('Lưu'));
    await tester.pumpAndSettle();
    expect(editor, findsOneWidget);
    expect(tester.widget<TextField>(title).readOnly, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(editor, findsOneWidget);
    repo.write.complete();
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(repo.calls, 1);
    await tester.tap(find.text('Edited'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(title).controller!.text, 'Edited');
  });

  testWidgets('back gặp lỗi giữ bản nháp và cho lưu lại', (tester) async {
    final repo = _DelayedSave();
    await setup(tester, repo);
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.enterText(title, 'Draft');
    await tester.binding.handlePopRoute();
    await tester.pump();
    repo.write.completeError(StateError('disk full'));
    await tester.pumpAndSettle();
    expect(editor, findsOneWidget);
    expect(tester.widget<TextField>(title).controller!.text, 'Draft');
    expect(tester.widget<TextField>(title).readOnly, isFalse);
    expect(repo.storedNotes.single.title, 'Original');
    await tester.tap(find.byTooltip('Lưu'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(repo.storedNotes.single.title, 'Draft');
  });

  testWidgets('mở thẻ có lệnh ghi đang chờ lấy dữ liệu sau khi ghi', (
    tester,
  ) async {
    final repo = _DelayedSave();
    final vm = await setup(tester, repo);
    final pending = vm.updateNote('a', 'Updated', 'body');
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    repo.write.complete();
    await pending;
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(title).controller!.text, 'Updated');
  });

  testWidgets(
    'ghi chú mới lưu lỗi khi quay lại vẫn giữ nội dung và thử lại đúng một lần',
    (tester) async {
      final repo = _DelayedSave();
      await setup(tester, repo);
      await tester.tap(find.byType(AddButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'New draft');
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      repo.write.completeError(StateError('disk full'));
      await tester.pumpAndSettle();
      expect(editor, findsOneWidget);
      expect(find.text('New draft'), findsOneWidget);
      expect(repo.insertedNotes, isEmpty);
      await tester.tap(find.byTooltip('Lưu'));
      await tester.pumpAndSettle();
      expect(editor, findsNothing);
      expect(repo.insertedNotes.single.content, 'New draft');
    },
  );

  testWidgets('lỗi lưu bản nháp không chuyển thẻ vào lưu trữ', (tester) async {
    final repo = _DelayedSave();
    final vm = await setup(tester, repo);
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.enterText(title, 'Archived draft');
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu trữ'));
    await tester.pump();
    repo.write.completeError(StateError('disk full'));
    await tester.pumpAndSettle();
    expect(vm.archiveNotes, isEmpty);
    expect(tester.widget<TextField>(title).controller!.text, 'Archived draft');
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu trữ'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(vm.archiveNotes.single.title, 'Archived draft');
  });
}
