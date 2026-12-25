import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

import '../../fakes/fake_note_repository.dart';

class _DelayedRepository extends FakeNoteRepository {
  _DelayedRepository()
    : super(
        initialNotes: [
          for (final id in ['a', 'b', 'c'])
            Note(id: id, title: id, content: '', createdAt: DateTime(2026)),
        ],
      );

  final started = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<Note> updateNote(Note note, {bool toFront = false}) async {
    if (!started.isCompleted) {
      started.complete();
      await resume.future;
    }
    return super.updateNote(note, toFront: toFront);
  }
}

void main() {
  late _DelayedRepository repo;
  late NoteViewModel vm;

  setUp(() async {
    repo = _DelayedRepository();
    vm = NoteViewModel(repository: repo);
    await vm.loadNotes();
  });
  tearDown(() => vm.dispose());

  for (final archive in [true, false]) {
    test(
      'ghim và kéo trong lúc ${archive ? "lưu trữ" : "xóa"} không ghi nhầm thẻ',
      () async {
        final removing = archive ? vm.archiveNote('a') : vm.moveToTrash('a');
        await repo.started.future;
        final pinning = vm.togglePinNote('b');
        final moving = vm.moveNote('c', pinned: true, index: 0);
        repo.resume.complete();
        await Future.wait([removing, pinning, moving]);
        expect(vm.notes.map((n) => n.id), ['c', 'b']);
        expect((archive ? vm.archiveNotes : vm.trashNotes).single.id, 'a');
        expect(
          vm.notes.map((n) => n.toMap()),
          repo.storedNotes.where((n) => n.id != 'a').map((n) => n.toMap()),
        );
      },
    );
  }

  test('sửa, ghim và tải lại cùng lúc giữ đủ thay đổi trên cùng ID', () async {
    final editing = vm.updateNote('c', 'edited', 'body');
    await repo.started.future;
    final pinning = vm.togglePinNote('c');
    final loading = vm.loadNotes();
    repo.resume.complete();
    await Future.wait([editing, pinning, loading]);
    expect(vm.notes.first.title, 'edited');
    expect(vm.notes.first.isPinned, isTrue);
    expect(vm.notes.first.toMap(), repo.storedNotes.first.toMap());
  });

  test('ghi lỗi không đổi RAM và không chặn thao tác kế tiếp', () async {
    final failed = expectLater(
      vm.updateNote('a', 'lost', ''),
      throwsStateError,
    );
    await repo.started.future;
    final next = vm.togglePinNote('b');
    repo.resume.completeError(StateError('write failed'));
    await failed;
    await next;
    expect(vm.getNoteById('a')!.title, 'a');
    expect(vm.notes.first.id, 'b');
    expect(
      vm.notes.map((n) => n.toMap()),
      repo.storedNotes.map((n) => n.toMap()),
    );
  });
}
