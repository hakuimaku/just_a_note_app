// Mục đích: Kiểm thử nghiệp vụ quản lý ghi chú của NoteViewModel, gồm phân loại
// (Chính/Lưu trữ/Thùng rác), thứ tự thủ công, CRUD, vòng đời xóa mềm và đồng bộ nhãn.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

import '../../fakes/fake_note_repository.dart';

void main() {
  // Constructor của NoteViewModel tự gọi hàm async loadNotes() nhưng không thể await trực tiếp.
  // Chờ 1 lượt event-loop (Duration.zero) để loadNotes() chạy xong trước khi kiểm tra kết quả.
  Future<NoteViewModel> createViewModel({
    List<Note>? initialNotes,
    FakeNoteRepository? repository,
  }) async {
    final repo = repository ?? FakeNoteRepository(initialNotes: initialNotes);
    final vm = NoteViewModel(repository: repo);
    await Future<void>.delayed(Duration.zero);
    return vm;
  }

  group('NoteViewModel - lọc danh sách và đếm số lượng', () {
    test('tách riêng ghi chú chính, lưu trữ, thùng rác và loại bỏ ghi chú quá hạn 30 ngày', () async {
      final now = DateTime.now();
      final repo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 'active',
            title: 'Đang hoạt động',
            content: 'A',
            createdAt: now,
          ),
          Note(
            id: 'archived',
            title: 'Đã lưu trữ',
            content: 'B',
            createdAt: now,
            archivedAt: now,
          ),
          Note(
            id: 'trash_recent',
            title: 'Thùng rác mới xóa',
            content: 'C',
            createdAt: now,
            deletedAt: now.subtract(const Duration(days: 5)),
          ),
          Note(
            id: 'trash_expired',
            title: 'Thùng rác quá hạn',
            content: 'D',
            createdAt: now,
            deletedAt: now.subtract(const Duration(days: 31)),
          ),
        ],
      );

      final vm = await createViewModel(repository: repo);
      addTearDown(vm.dispose);

      expect(repo.deleteExpiredTrashCalls, 1);
      expect(vm.notes.map((n) => n.id), ['active']);
      expect(vm.archiveNotes.map((n) => n.id), ['archived']);
      expect(vm.trashNotes.map((n) => n.id), ['trash_recent']);
      expect(vm.noteCount, 1);
      expect(vm.archiveCount, 1);
      expect(vm.trashCount, 1);
    });

    test('sắp xếp thùng rác theo thứ tự mới xóa nhất lên đầu', () async {
      final now = DateTime.now();
      final vm = await createViewModel(
        initialNotes: [
          Note(
            id: 'older_trash',
            title: 'Xóa lâu hơn',
            content: '',
            createdAt: now,
            deletedAt: now.subtract(const Duration(days: 10)),
          ),
          Note(
            id: 'newer_trash',
            title: 'Mới xóa',
            content: '',
            createdAt: now,
            deletedAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      );
      addTearDown(vm.dispose);

      expect(vm.trashNotes.map((n) => n.id), ['newer_trash', 'older_trash']);
    });
  });

  group('NoteViewModel - thứ tự thủ công', () {
    List<Note> sample() => [
      for (final id in ['a', 'b', 'c', 'd'])
        Note(
          id: id,
          title: id,
          content: '',
          createdAt: DateTime(2026),
          isPinned: id == 'a',
        ),
    ];

    test(
      'kéo trong nhóm giữ updatedAt, sửa thật và thêm mới lên đầu Khác',
      () async {
        final vm = await createViewModel(initialNotes: sample());
        addTearDown(vm.dispose);
        await vm.moveNote('b', pinned: false, index: 2);
        await vm.updateNote('b', 'b', '');
        await vm.loadNotes();
        expect(vm.notes.map((n) => n.id), ['a', 'c', 'd', 'b']);
        expect(vm.getNoteById('b')!.updatedAt, isNull);
        await vm.updateNote('d', 'edited', '');
        final added = await vm.addNote('new', '');
        await vm.loadNotes();
        expect(vm.notes.map((n) => n.id), ['a', added!.id, 'd', 'c', 'b']);
      },
    );

    test(
      'đổi nhóm lưu cả ghim và vị trí, sửa ghi chú ghim lên đầu Ghim',
      () async {
        final vm = await createViewModel(initialNotes: sample());
        addTearDown(vm.dispose);
        await vm.moveNote('d', pinned: true, index: 1);
        await vm.loadNotes();
        expect(vm.notes.map((n) => n.id), ['a', 'd', 'b', 'c']);
        expect(vm.getNoteById('d')!.isPinned, isTrue);
        await vm.updateNote('d', 'edited', '');
        await vm.loadNotes();
        expect(vm.notes.first.id, 'd');
        await vm.moveNote('a', pinned: false, index: 1);
        await vm.loadNotes();
        expect(vm.notes.map((n) => n.id), ['d', 'b', 'a', 'c']);
        expect(vm.getNoteById('a')!.isPinned, isFalse);
      },
    );
  });

  group('NoteViewModel - thêm, sửa, xóa và vòng đời ghi chú', () {
    test('addNote bỏ qua khi cả tiêu đề và nội dung đều rỗng hoặc chỉ có khoảng trắng', () async {
      final repo = FakeNoteRepository();
      final vm = await createViewModel(repository: repo);
      addTearDown(vm.dispose);

      await vm.addNote('   ', '\n\t');

      expect(vm.notes, isEmpty);
      expect(repo.insertedNotes, isEmpty);
    });

    test(
      'addNote lưu ghi chú mới kèm nhãn lên RAM và xuống repository',
      () async {
        final repo = FakeNoteRepository();
        final vm = await createViewModel(repository: repo);
        addTearDown(vm.dispose);

        final tag = Tag(id: 1, name: 'Công việc', color: Colors.blue);
        await vm.addNote('Tiêu đề', 'Nội dung', tags: [tag]);

        expect(vm.notes.length, 1);
        expect(vm.notes.first.title, 'Tiêu đề');
        expect(vm.notes.first.content, 'Nội dung');
        expect(vm.notes.first.tags?.map((t) => t.id), [1]);
        expect(repo.insertedNotes.length, 1);
      },
    );

    test('updateNote bỏ qua khi không tìm thấy id, nội dung rỗng hoặc dữ liệu không thay đổi', () async {
      final tag = Tag(id: 1, name: 'Công việc');
      final repo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: '1',
            title: 'Xin chào',
            content: 'Nội dung cũ',
            createdAt: DateTime(2026, 1, 1),
            tags: [tag],
          ),
        ],
      );
      final vm = await createViewModel(repository: repo);
      addTearDown(vm.dispose);

      await vm.updateNote('khong_ton_tai', 'Mới', 'Nội dung');
      await vm.updateNote('1', 'Xin chào', 'Nội dung cũ', tags: [tag]);
      await vm.updateNote('1', '  ', '  ');

      expect(repo.updatedNotes, isEmpty);
      expect(vm.notes.first.updatedAt, isNull);
    });

    test(
      'updateNote cập nhật nội dung, nhãn và gán thời gian updatedAt mới',
      () async {
        final repo = FakeNoteRepository(
          initialNotes: [
            Note(
              id: '1',
              title: 'Cũ',
              content: 'Nội dung',
              createdAt: DateTime(2026, 1, 1),
            ),
          ],
        );
        final vm = await createViewModel(repository: repo);
        addTearDown(vm.dispose);

        final newTag = Tag(id: 2, name: 'Cá nhân');
        await vm.updateNote('1', 'Đã cập nhật', 'Nội dung mới', tags: [newTag]);

        expect(vm.notes.first.title, 'Đã cập nhật');
        expect(vm.notes.first.content, 'Nội dung mới');
        expect(vm.notes.first.tags?.map((t) => t.id), [2]);
        expect(vm.notes.first.updatedAt, isNotNull);
        expect(repo.updatedNotes.length, 1);
      },
    );

    test('chuyển đổi đầy đủ trạng thái: lưu trữ, bỏ lưu trữ, thùng rác, khôi phục, xóa vĩnh viễn và dọn thùng rác', () async {
      final now = DateTime.now();
      final repo = FakeNoteRepository(
        initialNotes: [
          Note(id: '1', title: 'Ghi chú 1', content: 'C1', createdAt: now),
          Note(id: '2', title: 'Ghi chú 2', content: 'C2', createdAt: now),
        ],
      );
      final vm = await createViewModel(repository: repo);
      addTearDown(vm.dispose);

      await vm.archiveNote('1');
      expect(vm.archiveNotes.map((n) => n.id), ['1']);
      expect(vm.notes.map((n) => n.id), ['2']);

      await vm.unarchiveNote('1');
      expect(vm.archiveNotes, isEmpty);
      expect(vm.notes.length, 2);

      await vm.moveToTrash('1');
      expect(vm.trashNotes.map((n) => n.id), ['1']);
      expect(vm.notes.map((n) => n.id), ['2']);

      await vm.restoreNote('1');
      expect(vm.trashNotes, isEmpty);
      expect(vm.notes.length, 2);

      await vm.moveToTrash('1');
      await vm.deleteNotePermanently('1');
      expect(vm.trashNotes, isEmpty);
      expect(repo.deletedIds, ['1']);

      await vm.moveToTrash('2');
      await vm.emptyTrash();
      expect(vm.trashNotes, isEmpty);
      expect(repo.emptyTrashCalls, 1);
    });
  });

  group('NoteViewModel - đồng bộ nhãn trên RAM', () {
    test('onTagUpdated cập nhật tên và màu nhãn mới trong các ghi chú đang gắn nhãn đó', () async {
      final tag = Tag(id: 10, name: 'Tên cũ', color: Colors.red);
      final vm = await createViewModel(
        initialNotes: [
          Note(
            id: '1',
            title: 'Ghi chú có nhãn',
            content: '',
            createdAt: DateTime(2026, 1, 1),
            tags: [tag],
          ),
        ],
      );
      addTearDown(vm.dispose);

      vm.onTagUpdated(Tag(id: 10, name: 'Tên mới', color: Colors.green));

      expect(vm.notes.first.tags?.single.name, 'Tên mới');
      expect(vm.notes.first.tags?.single.color, Colors.green);
    });

    test('onTagDeleted gỡ nhãn đã xóa khỏi danh sách nhãn của các ghi chú trên RAM', () async {
      final vm = await createViewModel(
        initialNotes: [
          Note(
            id: '1',
            title: 'Ghi chú nhiều nhãn',
            content: '',
            createdAt: DateTime(2026, 1, 1),
            tags: [
              Tag(id: 1, name: 'A'),
              Tag(id: 2, name: 'B'),
            ],
          ),
        ],
      );
      addTearDown(vm.dispose);

      vm.onTagDeleted(1);

      expect(vm.notes.first.tags?.map((t) => t.id), [2]);
    });
  });

  group('NoteViewModel - màu nền ghi chú và chống trùng ID', () {
    test(
      'addNote và updateNote lưu, đổi và xóa màu nền ghi chú đúng cách',
      () async {
        final repo = FakeNoteRepository();
        final vm = await createViewModel(repository: repo);
        addTearDown(vm.dispose);

        const yellow = 0xFFFEF9C3;
        const mint = 0xFFDCFCE7;

        await vm.addNote('Ghi chú màu', 'Nội dung', backgroundColor: yellow);
        expect(vm.notes.first.backgroundColor, yellow);

        final id = vm.notes.first.id;

        // Không đổi gì -> không ghi lại DB
        await vm.updateNote(
          id,
          'Ghi chú màu',
          'Nội dung',
          backgroundColor: yellow,
        );
        expect(repo.updatedNotes, isEmpty);

        // Đổi sang màu khác
        await vm.updateNote(
          id,
          'Ghi chú màu',
          'Nội dung',
          backgroundColor: mint,
        );
        expect(vm.notes.first.backgroundColor, mint);
        expect(repo.updatedNotes.length, 1);

        // Xóa màu nền về mặc định (null)
        await vm.updateNote(
          id,
          'Ghi chú màu',
          'Nội dung',
          clearBackgroundColor: true,
        );
        expect(vm.notes.first.backgroundColor, isNull);
        expect(repo.updatedNotes.length, 2);
      },
    );

    test(
      'addNote liên tiếp trong vòng lặp tạo ID duy nhất không ghi đè nhau',
      () async {
        final repo = FakeNoteRepository();
        final vm = await createViewModel(repository: repo);
        addTearDown(vm.dispose);

        for (int i = 0; i < 10; i++) {
          await vm.addNote('Import $i', 'Nội dung $i');
        }

        expect(vm.notes.length, 10);
        expect(vm.notes.map((n) => n.id).toSet().length, 10);
        expect(repo.storedNotes.length, 10);
      },
    );
  });
}
