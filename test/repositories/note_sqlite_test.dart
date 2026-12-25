import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/repositories/database_helper.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';
import 'package:just_a_note_app/repositories/tag_repository.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _createV11(String directory) async {
  final sql = await File('test/repositories/fixtures/notes_v11.sql')
      .readAsString();
  final db = await openDatabase(
    path.join(directory, 'just_a_note.db'),
    version: 11,
    onCreate: (db, _) async {
      for (final statement in sql.split(';')) {
        if (statement.trim().isNotEmpty) await db.execute(statement);
      }
      for (final (i, id) in ['a', 'b', 'c'].indexed) {
        await db.insert('notes', {
          'id': id,
          'title': id,
          'content': 'body $id',
          'createdAt': DateTime(2026, 1, i + 1).toIso8601String(),
          if (i == 0) 'updatedAt': DateTime(2026, 2).toIso8601String(),
        });
      }
      await db.insert('tags', {'id': 1, 'name': 'Việc', 'color': 123});
      for (final id in ['a', 'b']) {
        await db.insert('note_tags', {'noteId': id, 'tagId': 1});
      }
      await db.insert('todos', {
        'id': 't',
        'title': 'linked',
        'noteId': 'a',
        'dueDate': '2026-12-24',
        'endDate': '2026-12-24',
        'createdAt': '2026-12-24',
      });
      await db.insert('settings', {'key': 'sortOrder', 'value': 'titleAsc'});
      await db.insert('settings', {
        'key': 'confirmBeforeDelete',
        'value': 'false',
      });
    },
  );
  await db.close();
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final helper = DatabaseHelper.instance;
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('notes-v12-');
    await databaseFactory.setDatabasesPath(directory.path);
  });
  tearDown(() async {
    await helper.close();
    await directory.delete(recursive: true);
  });

  Future<void> checkLinks() async {
    final db = await helper.database;
    expect((await db.query('todos')).single['noteId'], 'a');
    expect(
      (await db.query('note_tags')).map((row) => (row['noteId'], row['tagId'])),
      unorderedEquals([('a', 1), ('b', 1)]),
    );
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  }

  test(
    'nâng v11 lên v12, kéo thả và khởi động lại giữ đủ ghi chú, nhãn và Todo',
    () async {
      await _createV11(directory.path);
      final db = await helper.database;
      expect(await db.getVersion(), 12);
      expect((await db.query('settings')).single['key'], 'confirmBeforeDelete');
      final vm = NoteViewModel();
      await vm.loadNotes();
      expect(vm.notes.map((n) => n.id), ['a', 'c', 'b']);
      await checkLinks();
      final updated = vm.notes.first.updatedAt;
      await vm.moveNote('a', pinned: false, index: 2);
      expect(vm.notes.map((n) => n.id), ['c', 'b', 'a']);
      await vm.moveNote('b', pinned: true, index: 0);
      vm.dispose();
      await helper.close();
      final restarted = NoteViewModel();
      addTearDown(restarted.dispose);
      await restarted.loadNotes();
      expect(restarted.notes.map((n) => n.id), ['b', 'c', 'a']);
      expect(restarted.notes.first.isPinned, isTrue);
      expect(restarted.notes.last.updatedAt, updated);
      expect(restarted.notes.map((n) => n.content), [
        'body b',
        'body c',
        'body a',
      ]);
      await checkLinks();
    },
  );

  test(
    'đồng bộ nhãn và ghi chú giữ thứ tự, liên kết, thay đổi tiếp theo',
    () async {
      await _createV11(directory.path);
      final repo = NoteRepository();
      final vm = NoteViewModel(repository: repo);
      addTearDown(vm.dispose);
      await vm.loadNotes();
      final a = vm.notes.first;
      await vm.moveNote('a', pinned: false, index: 1);
      final sync = vm.syncAndReload(() async {
        await TagRepository().upsertTagFromSync(
          a.tags!.single.copyWith(name: 'Đã đổi'),
        );
        await repo.upsertNoteFromSync(
          a.copyWith(title: 'remote', updatedAt: DateTime(2027)),
          [1],
        );
        await repo.upsertNoteFromSync(
          Note(id: 'd', title: 'new', content: '', createdAt: DateTime(2027)),
          [],
        );
      });
      final pin = vm.togglePinNote('b');
      await Future.wait([sync, pin]);
      expect(vm.notes.map((n) => n.id), ['b', 'd', 'c', 'a']);
      expect(vm.notes.last.title, 'remote');
      expect(vm.notes.first.tags!.map((t) => t.name), ['Đã đổi']);
      expect(vm.notes.last.tags!.single.name, 'Đã đổi');
      await helper.close();
      await vm.loadNotes();
      expect(vm.notes.map((n) => n.id), ['b', 'd', 'c', 'a']);
      await checkLinks();
    },
  );

  test('đồng bộ lỗi giữa chừng vẫn tải lại trước khi ghi tiếp', () async {
    await _createV11(directory.path);
    final repo = NoteRepository();
    final vm = NoteViewModel(repository: repo);
    addTearDown(vm.dispose);
    await vm.loadNotes();
    final note = vm.notes.first;
    final sync = vm.syncAndReload<void>(() async {
      await repo.upsertNoteFromSync(note.copyWith(content: 'remote'), [1]);
      throw StateError('network interrupted');
    });
    final pin = vm.togglePinNote(note.id);
    await expectLater(sync, throwsStateError);
    await pin;
    expect(vm.notes.first.content, 'remote');
    expect((await repo.getAllNotes()).first.content, 'remote');
    await checkLinks();
  });

  test(
    'lỗi khóa ngoại hoàn tác nội dung, nhãn và vị trí trước lần ghi kế tiếp',
    () async {
      await _createV11(directory.path);
      final vm = NoteViewModel();
      addTearDown(vm.dispose);
      await vm.loadNotes();
      await expectLater(
        vm.updateNote('b', 'invalid', '', tags: [Tag(id: 99, name: 'missing')]),
        throwsA(isA<DatabaseException>()),
      );
      expect(vm.notes.last.title, 'b');
      await vm.loadNotes();
      expect(vm.notes.last.title, 'b');
      await checkLinks();
      await vm.updateNote('b', 'edited', '');
      await vm.loadNotes();
      expect(vm.notes.first.title, 'edited');
      await checkLinks();
    },
  );

  test('v12 mới, ghi chồng thời gian và đọc lại từ SQLite', () async {
    final vm = NoteViewModel();
    addTearDown(vm.dispose);
    await vm.loadNotes();
    final ids = vm.notes.map((n) => n.id).toList();
    await Future.wait([
      vm.moveNote(ids.last, pinned: true, index: 0),
      vm.archiveNote(ids.first),
      vm.updateNote(ids.last, 'edited', ''),
      vm.moveToTrash(ids[1]),
      vm.togglePinNote(ids.last),
    ]);
    expect(vm.notes.single.title, 'edited');
    expect(vm.notes.single.isPinned, isFalse);
    expect(vm.trashNotes.single.id, ids[1]);
    expect(vm.archiveNotes.single.id, ids.first);
    final before = [
      vm.notes.single,
      vm.archiveNotes.single,
      vm.trashNotes.single,
    ].map((n) => n.toMap()).toList();
    await helper.close();
    await vm.loadNotes();
    expect(
      [
        vm.notes.single,
        vm.archiveNotes.single,
        vm.trashNotes.single,
      ].map((n) => n.toMap()),
      before,
    );
  });

  test(
    'ghi chồng với đổi tên và xóa nhãn không khôi phục nhãn từ bản nháp cũ',
    () async {
      await _createV11(directory.path);
      final vm = NoteViewModel();
      final tags = TagViewModel(noteViewModel: vm);
      addTearDown(vm.dispose);
      addTearDown(tags.dispose);
      await vm.loadNotes();
      await tags.loadTags();
      final stale = vm.getNoteById('a')!.tags!;
      await Future.wait([
        vm.togglePinNote('a'),
        tags.updateTag(1, 'Mới'),
        vm.updateNote('b', 'edited', '', tags: stale),
      ]);
      for (final note in vm.notes.where((n) => n.id != 'c')) {
        expect(note.tags!.single.name, 'Mới');
      }
      await Future.wait([
        vm.archiveNote('a'),
        tags.deleteTag(1),
        vm.updateNote('b', 'edited again', '', tags: stale),
        tags.updateTag(1, 'Không được hồi sinh'),
      ]);
      final created = await vm.addNote('new', '', tags: stale);
      expect(created!.tags, isEmpty);
      expect(tags.tags, isEmpty);
      for (final note in [...vm.notes, ...vm.archiveNotes]) {
        expect(note.tags, isEmpty);
      }
      await helper.close();
      await vm.loadNotes();
      final db = await helper.database;
      expect((await db.query('tags')).single['isDeleted'], 1);
      expect(await db.query('note_tags'), isEmpty);
      expect(vm.notes.length, 3);
      expect(vm.archiveNotes.single.tags, isEmpty);
      expect(vm.getNoteById('b')!.title, 'edited again');
      expect((await db.query('todos')).single['noteId'], 'a');
    },
  );
}
