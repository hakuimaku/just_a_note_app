import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/ui/views/note/list_note_widget.dart';
import 'package:just_a_note_app/ui/views/note/note_card.dart';
import 'package:just_a_note_app/ui/views/note/note_list_app_bar.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';
import '../../fakes/fake_tag_repository.dart';

void main() {
  final cards = find.byType(NoteCard);
  final feedback = find.byKey(const ValueKey('note-drag-feedback'));
  final slot = find.byKey(const ValueKey('note-drop-slot'));
  Future<NoteViewModel> setup(
    WidgetTester tester, {
    int count = 3,
    String query = '',
  }) async {
    final notes = [
      for (int i = 0; i < count; i++)
        Note(
          id: '$i',
          title: 'Note $i',
          content: i == 0 ? "${'a' * 200}\r\n\nthird\nfourth" : 'body',
          createdAt: DateTime(2026),
          isPinned: i == 0,
        ),
    ];
    final vm = NoteViewModel(
      repository: FakeNoteRepository(initialNotes: notes),
    );
    final settings = SettingsViewModel(repository: FakeSettingsRepository());
    final tags = TagViewModel(
      noteViewModel: vm,
      repository: FakeTagRepository(initialTags: [Tag(id: 1, name: 'Học tập')]),
    );
    addTearDown(() {
      tags.dispose();
      settings.dispose();
      vm.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          appBar: NoteListAppBar(
            title: 'Ghi chú',
            viewModel: vm,
            settingsViewModel: settings,
            tagViewModel: tags,
          ),
          body: ListNoteWidget(
            viewModel: vm,
            tagViewModel: tags,
            settingsViewModel: settings,
            selectedTag: null,
            searchQuery: query,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return vm;
  }

  Future<TestGesture> hold(WidgetTester tester, int index) async {
    final drag = await tester.startGesture(tester.getCenter(cards.at(index)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    return drag;
  }

  testWidgets('xem trước giữ dòng trống cuối và tối đa ba dòng', (
    tester,
  ) async {
    for (final (content, expected) in [
      ('', <String>[]),
      ('a\n', ['a', '']),
      ('a\r\nb\r\n', ['a', 'b', '']),
      ('\n\n', ['', '', '']),
      ('a\nb\nc\n', ['a', 'b', 'c']),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: NoteCard(
              note: Note(
                id: 'a',
                title: '',
                content: content,
                createdAt: DateTime(2026),
              ),
              timeText: 'now',
              onTap: () {},
            ),
          ),
        ),
      );
      final text = tester.widgetList<Text>(
        find.descendant(of: cards, matching: find.byType(Text)),
      );
      expect(text.map((t) => t.data), [...expected, 'now'], reason: content);
    }
  });

  testWidgets('ba dòng thật, giữ dòng trống và cắt riêng dòng dài', (
    tester,
  ) async {
    await setup(tester);
    expect(find.text('Ghim'), findsOneWidget);
    expect(find.text('Khác'), findsOneWidget);
    final line = tester.widget<Text>(find.text('a' * 200));
    expect(line.maxLines, 1);
    expect(line.overflow, TextOverflow.ellipsis);
    expect(
      find.descendant(of: cards.first, matching: find.text('')),
      findsOneWidget,
    );
    expect(find.text('third'), findsOneWidget);
    expect(find.text('fourth'), findsNothing);
  });

  testWidgets('mở và đóng giữ vị trí, sửa nội dung đưa thẻ lên đầu Khác', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final vm = await setup(tester);
    await tester.tap(cards.at(2));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(vm.notes.last.id, '2');
    await tester.tap(cards.at(2));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Đã sửa');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(vm.notes.map((n) => n.id), ['0', '2', '1']);
    expect(
      tester.getTopLeft(find.text('Đã sửa')).dy,
      lessThan(tester.getTopLeft(find.text('Note 1')).dy),
    );
  });

  testWidgets('kéo tới nhóm Ghim trống và lưu trữ từ menu', (tester) async {
    final vm = await setup(tester);
    await vm.togglePinNote('0');
    await tester.pumpAndSettle();
    expect(find.text('Ghim'), findsNothing);
    final drag = await hold(tester, 1);
    expect(find.text('Ghim'), findsNothing);
    await drag.moveTo(tester.getCenter(find.text('Thả để ghim')));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(vm.notes.first.id, '1');
    expect(vm.notes.first.isPinned, isTrue);
    await tester.longPress(cards.first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thêm thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu trữ'));
    await tester.pumpAndSettle();
    expect(vm.archiveNotes.single.id, '1');
    expect(find.text('Ghim'), findsNothing);
    expect(vm.selectedNote, isNull);
  });

  testWidgets('hover giữ đúng thẻ khi đi qua thẻ khác lên AppBar', (
    tester,
  ) async {
    final vm = await setup(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    await mouse.moveTo(tester.getCenter(cards.at(2)));
    await tester.pump();
    expect(vm.selectedNote?.id, '2');
    await mouse.moveTo(tester.getCenter(cards.first));
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(tester.getCenter(find.byTooltip('Ghim ghi chú')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Ghim ghi chú'));
    await tester.pumpAndSettle();
    expect(vm.notes.first.id, '2');
    expect(vm.notes.first.isPinned, isTrue);
    await mouse.removePointer();
  });

  testWidgets('giữ để gán nhãn rồi chọn xoá và hoàn tác', (tester) async {
    final vm = await setup(tester);
    await tester.longPress(cards.at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gán nhãn'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(vm.notes[1].id, '2');
    expect(vm.notes[1].tags!.single.id, 1);
    await tester.longPress(cards.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thêm thao tác'));
    await tester.pumpAndSettle();
    expect(find.text('Xuất'), findsOneWidget);
    expect(find.text('Lưu trữ'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận xóa'), findsOneWidget);
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(vm.trashNotes.single.id, '2');
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(vm.trashNotes, isEmpty);
  });

  testWidgets('vuốt chỉ mở Lưu trữ, có thể hoàn tác', (tester) async {
    final vm = await setup(tester);
    await tester.drag(cards.at(1), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_rounded), findsNothing);
    await tester.tap(find.byIcon(Icons.archive));
    await tester.pumpAndSettle();
    expect(vm.archiveNotes.single.id, '1');
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(vm.archiveNotes, isEmpty);
  });

  testWidgets('kéo lên Ghim rồi xuống Khác', (tester) async {
    final vm = await setup(tester);
    final drag = await hold(tester, 2);
    await drag.moveTo(tester.getCenter(find.text('Ghim')));
    await tester.pump();
    expect(slot, findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
    expect(vm.notes.first.id, '2');
    expect(vm.notes.first.isPinned, isTrue);
    final out = await hold(tester, 0);
    await out.moveTo(tester.getCenter(find.text('Khác')));
    await tester.pump();
    await out.up();
    await tester.pumpAndSettle();
    expect(vm.notes[1].id, '2');
    expect(vm.notes[1].isPinned, isFalse);
  });

  testWidgets('cả thẻ nổi theo ngón tay kể cả khi chưa đổi nấc', (
    tester,
  ) async {
    await setup(tester);
    final bounds = tester.getRect(cards.at(1));
    final drag = await hold(tester, 1);
    expect(find.descendant(of: feedback, matching: cards), findsOneWidget);
    expect(tester.getRect(feedback).width, closeTo(bounds.width * 0.9, 0.01));
    for (final dx in [12.0, 22.0]) {
      final point = bounds.center + Offset(dx, 0);
      await drag.moveTo(point);
      await tester.pump();
      expect((tester.getCenter(feedback) - point).distance, lessThan(0.01));
    }
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(feedback, findsNothing);
  });

  testWidgets('thu gọn ở scrollbar, thả đúng nấc trong Khác', (tester) async {
    final vm = await setup(tester);
    final drag = await hold(tester, 1);
    await drag.moveTo(const Offset(795, 350));
    await tester.pump();
    await tester.pump();
    expect(cards, findsOneWidget);
    expect(tester.widget<NoteCard>(cards).note.id, '1');
    expect(
      tester.getRect(feedback).width,
      closeTo((800 - AppInsets.listWithFab.horizontal) * 0.55, 0.01),
    );
    expect(slot, findsOneWidget);
    await drag.moveTo(
      tester.getBottomRight(find.text('Note 2')) + const Offset(0, 6),
    );
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(vm.notes.map((n) => n.id), ['0', '2', '1']);
    expect(cards, findsNWidgets(3));
  });

  testWidgets('kéo sát đáy tự cuộn, hủy không lưu vị trí', (tester) async {
    final vm = await setup(tester, count: 60);
    final drag = await hold(tester, 1);
    await drag.moveTo(const Offset(795, 590));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('Note 15'), findsOneWidget);
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(slot, findsNothing);
    expect(cards, findsWidgets);
    expect(vm.notes[1].id, '1');
  });

  testWidgets('tìm kiếm vẫn chọn được nhưng không đổi vị trí', (tester) async {
    final vm = await setup(tester, query: 'Note');
    final drag = await hold(tester, 2);
    await drag.moveTo(tester.getCenter(find.text('Ghim')));
    await tester.pump();
    expect(slot, findsNothing);
    await drag.up();
    await tester.pumpAndSettle();
    expect(vm.selectedNote?.id, '2');
    expect(vm.notes.last.id, '2');
  });
}
