// Mục đích: Kiểm thử nghiệp vụ quản lý ghi chú của NoteViewModel, gồm phân loại
// (Chính/Lưu trữ/Thùng rác), sắp xếp tiếng Việt, CRUD, vòng đời xóa mềm và đồng bộ nhãn/cài đặt.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_settings_repository.dart';

void main() {
  // Constructor của NoteViewModel tự gọi hàm async loadNotes() nhưng không thể await trực tiếp.
  // Chờ 1 lượt event-loop (Duration.zero) để loadNotes() chạy xong trước khi kiểm tra kết quả.
  Future<NoteViewModel> createViewModel({
    List<Note>? initialNotes,
    SettingsViewModel? settingsViewModel,
    FakeNoteRepository? repository,
  }) async {
    final repo = repository ?? FakeNoteRepository(initialNotes: initialNotes);
    final vm = NoteViewModel(
      settingsViewModel: settingsViewModel,
      repository: repo,
    );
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

  group('NoteViewModel - sắp xếp và đồng bộ SettingsViewModel', () {
    test('sắp xếp đúng theo thời gian sửa, thời gian tạo và bảng chữ cái tiếng Việt', () async {
      final settingsRepo = FakeSettingsRepository(
        storedSettings: const AppSettings(sortOrder: NoteSortOrder.updatedDesc),
      );
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(settingsVm.dispose);

      final t1 = DateTime(2026, 1, 1, 10, 0);
      final t2 = DateTime(2026, 1, 2, 10, 0);
      final t3 = DateTime(2026, 1, 3, 10, 0);
      final t4 = DateTime(2026, 1, 4, 10, 0);

      final vm = await createViewModel(
        settingsViewModel: settingsVm,
        initialNotes: [
          Note(
            id: 'n_ang',
            title: 'Ăn sáng',
            content: '',
            createdAt: t1,
            updatedAt: t4,
          ),
          Note(id: 'n_an', title: 'Áo mới', content: '', createdAt: t3),
          Note(id: 'n_am', title: 'Âm nhạc', content: '', createdAt: t2),
          Note(id: 'n_do', title: 'Đọc sách', content: '', createdAt: t1),
          Note(id: 'n_da', title: 'Dạo phố', content: '', createdAt: t1),
        ],
      );
      addTearDown(vm.dispose);

      // updatedDesc ưu tiên updatedAt nếu có, không thì fallback về createdAt
      expect(vm.notes.first.id, 'n_ang');
      expect(vm.notes[1].id, 'n_an');
      expect(vm.notes[2].id, 'n_am');

      await settingsVm.setSortOrder(NoteSortOrder.createdDesc);
      expect(vm.notes[0].id, 'n_an');
      expect(vm.notes[1].id, 'n_am');

      // Kiểm tra quy tắc bảng chữ cái tiếng Việt: a < ă < â và d < đ
      await settingsVm.setSortOrder(NoteSortOrder.titleAsc);
      expect(vm.notes.map((n) => n.id), [
        'n_an',
        'n_ang',
        'n_am',
        'n_da',
        'n_do',
      ]);
    });

    test('khi xếp theo tiêu đề, ghi chú không có tiêu đề sẽ dùng nội dung và ưu tiên bản mới hơn nếu trùng tên', () async {
      final settingsRepo = FakeSettingsRepository(
        storedSettings: const AppSettings(sortOrder: NoteSortOrder.titleAsc),
      );
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(settingsVm.dispose);

      final older = DateTime(2026, 1, 1);
      final newer = DateTime(2026, 1, 5);

      final vm = await createViewModel(
        settingsViewModel: settingsVm,
        initialNotes: [
          Note(id: 'same_old', title: 'Ghi chú', content: '', createdAt: older),
          Note(id: 'same_new', title: 'Ghi chú', content: '', createdAt: newer),
          Note(
            id: 'no_title',
            title: '   ',
            content: 'Alpha',
            createdAt: older,
          ),
        ],
      );
      addTearDown(vm.dispose);

      expect(vm.notes.map((n) => n.id), ['no_title', 'same_new', 'same_old']);
    });

    test('chỉ thông báo vẽ lại danh sách khi kiểu sắp xếp (sortOrder) thực sự thay đổi', () async {
      final settingsRepo = FakeSettingsRepository();
      final settingsVm = SettingsViewModel(repository: settingsRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(settingsVm.dispose);

      final vm = await createViewModel(settingsViewModel: settingsVm);
      addTearDown(vm.dispose);

      var notifyCount = 0;
      vm.addListener(() => notifyCount++);

      // Đổi màu chủ đạo không ảnh hưởng thứ tự ghi chú -> không được notify
      await settingsVm.setAccentColor(AppAccentColor.deepNavy);
      expect(notifyCount, 0);

      await settingsVm.setSortOrder(NoteSortOrder.createdDesc);
      expect(notifyCount, 1);
    });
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
