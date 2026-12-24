import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  ({NoteViewModel noteVm, SettingsViewModel settingsVm, TagViewModel tagVm})
  createViewModels(List<Note> initialNotes) {
    final settingsVm = SettingsViewModel(repository: FakeSettingsRepository());
    final noteRepo = FakeNoteRepository(initialNotes: initialNotes);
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
    return (noteVm: noteVm, settingsVm: settingsVm, tagVm: tagVm);
  }

  testWidgets('cuộn qua vùng Đã ghim xuống cuối vùng Khác không bị trượt ngược', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 6, 10, 0);
    final notes = <Note>[
      Note(
        id: 'pinned-1',
        title: 'Ghi chú ghim 1',
        content: 'Nội dung ghim ngắn',
        isPinned: true,
        createdAt: now,
        updatedAt: now,
      ),
      for (int i = 1; i <= 16; i++)
        Note(
          id: 'other-$i',
          title: 'Ghi chú thường $i',
          content: List.filled(i.isEven ? 6 : 2, 'Dòng nội dung số $i').join('\n'),
          isPinned: false,
          createdAt: now.subtract(Duration(minutes: i)),
          updatedAt: now.subtract(Duration(minutes: i)),
        ),
    ];

    final vms = createViewModels(notes);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListNoteWidget(
            viewModel: vms.noteVm,
            tagViewModel: vms.tagVm,
            settingsViewModel: vms.settingsVm,
            selectedTag: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ĐÃ GHIM'), findsOneWidget);
    expect(find.text('KHÁC'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Ghi chú thường 16'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();

    expect(find.text('Ghi chú thường 16'), findsOneWidget);
  });

  testWidgets('vuốt ngang thẻ đã ghim để lưu trữ sẽ bỏ ghim và Hoàn tác khôi phục ghim', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 6, 10, 0);
    final vms = createViewModels([
      Note(
        id: 'pinned-1',
        title: 'Thẻ cần lưu trữ',
        content: 'Nội dung test',
        isPinned: true,
        createdAt: now,
        updatedAt: now,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListNoteWidget(
            viewModel: vms.noteVm,
            tagViewModel: vms.tagVm,
            settingsViewModel: vms.settingsVm,
            selectedTag: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Thẻ cần lưu trữ'), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(vms.noteVm.notes, isEmpty);
    expect(vms.noteVm.archiveNotes.length, 1);
    expect(vms.noteVm.archiveNotes.first.isPinned, isFalse);

    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();

    expect(vms.noteVm.notes.length, 1);
    expect(vms.noteVm.notes.first.isPinned, isTrue);
  });

  testWidgets('thêm ảnh và đổi thứ tự trong vùng Đã ghim không tạo khoảng trống cột phải', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 6, 10, 0);
    final vms = createViewModels([
      Note(
        id: 'pin-1',
        title: 'Ghi chú 1',
        content: 'Nội dung 1',
        isPinned: true,
        createdAt: now,
        updatedAt: now,
      ),
      Note(
        id: 'pin-2',
        title: 'Ghi chú 2',
        content: 'Nội dung 2',
        isPinned: true,
        createdAt: now.subtract(const Duration(minutes: 1)),
        updatedAt: now.subtract(const Duration(minutes: 1)),
      ),
      Note(
        id: 'pin-3',
        title: 'Ghi chú 3',
        content: 'Nội dung 3',
        isPinned: true,
        createdAt: now.subtract(const Duration(minutes: 2)),
        updatedAt: now.subtract(const Duration(minutes: 2)),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListNoteWidget(
            viewModel: vms.noteVm,
            tagViewModel: vms.tagVm,
            settingsViewModel: vms.settingsVm,
            selectedTag: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Cập nhật ghi chú thứ 2 kèm ảnh (tăng chiều cao và đẩy lên đầu theo updatedAt)
    await vms.noteVm.updateNote(
      'pin-2',
      'Ghi chú 2',
      'Nội dung 2 có thêm ảnh',
      imagePath: '/tmp/non_existent_preview_test.jpg',
    );
    await tester.pumpAndSettle();

    final topLeftPin2 = tester.getTopLeft(find.byKey(const ValueKey('tile-pin-2')));
    final topLeftPin1 = tester.getTopLeft(find.byKey(const ValueKey('tile-pin-1')));
    final topLeftPin3 = tester.getTopLeft(find.byKey(const ValueKey('tile-pin-3')));

    // 2 thẻ đầu phải nằm ngang hàng ở đầu 2 cột (cùng dy, khác dx)
    expect(topLeftPin2.dy, equals(topLeftPin1.dy));
    expect(topLeftPin2.dx, isNot(equals(topLeftPin1.dx)));
    // Thẻ thứ 3 nằm ngay dưới cột ngắn hơn (pin-1)
    expect(topLeftPin3.dx, equals(topLeftPin1.dx));
    expect(topLeftPin3.dy, greaterThan(topLeftPin1.dy));
  });
}
