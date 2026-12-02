// Mục đích: Kiểm thử nghiệp vụ quản lý nhãn của TagViewModel (tải, thêm, sửa, xóa nhãn),
// kiểm tra chặn tên rỗng/cắt khoảng trắng và đồng bộ nhãn đang gắn sang NoteViewModel.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';

import '../../fakes/fake_note_repository.dart';
import '../../fakes/fake_tag_repository.dart';

void main() {
  group('TagViewModel', () {
    test('tải danh sách nhãn ban đầu từ repository', () async {
      final repo = FakeTagRepository(
        initialTags: [
          Tag(id: 1, name: 'Công việc'),
          Tag(id: 2, name: 'Cá nhân'),
        ],
      );
      final vm = TagViewModel(repository: repo);
      // Chờ loadTags() chạy trong constructor hoàn tất
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      expect(vm.tags.map((t) => t.name), ['Công việc', 'Cá nhân']);
    });

    test('addTag bỏ qua tên rỗng và tự cắt khoảng trắng thừa ở hai đầu', () async {
      final repo = FakeTagRepository();
      final vm = TagViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      await vm.addTag('   ');
      expect(vm.tags, isEmpty);
      expect(repo.insertedTags, isEmpty);

      await vm.addTag('  Flutter  ', color: Colors.blue);
      expect(vm.tags.length, 1);
      expect(vm.tags.first.id, 1);
      expect(vm.tags.first.name, 'Flutter');
      expect(vm.tags.first.color, Colors.blue);
    });

    test('updateTag bỏ qua khi id không tồn tại hoặc tên mới bị rỗng', () async {
      final repo = FakeTagRepository(
        initialTags: [Tag(id: 1, name: 'Công việc')],
      );
      final vm = TagViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(vm.dispose);

      await vm.updateTag(999, 'Mới');
      await vm.updateTag(1, '   ');

      expect(repo.updatedTags, isEmpty);
      expect(vm.tags.first.name, 'Công việc');
    });

    test('updateTag cập nhật trên RAM, đồng bộ sang NoteViewModel và lưu xuống repository', () async {
      final initialTag = Tag(id: 1, name: 'Tên cũ', color: Colors.red);
      final noteRepo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 'n1',
            title: 'Ghi chú',
            content: 'Nội dung',
            createdAt: DateTime(2026, 1, 1),
            tags: [initialTag],
          ),
        ],
      );
      final noteVm = NoteViewModel(repository: noteRepo);
      final tagRepo = FakeTagRepository(initialTags: [initialTag]);
      final tagVm = TagViewModel(noteViewModel: noteVm, repository: tagRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(() {
        tagVm.dispose();
        noteVm.dispose();
      });

      await tagVm.updateTag(1, '  Tên mới  ', color: Colors.green);

      expect(tagVm.tags.single.name, 'Tên mới');
      expect(tagVm.tags.single.color, Colors.green);
      expect(noteVm.notes.single.tags?.single.name, 'Tên mới');
      expect(noteVm.notes.single.tags?.single.color, Colors.green);
      expect(tagRepo.updatedTags.single.name, 'Tên mới');
    });

    test('deleteTag xóa nhãn trên RAM, gỡ khỏi NoteViewModel và xóa dưới repository', () async {
      final tag1 = Tag(id: 1, name: 'Giữ lại');
      final tag2 = Tag(id: 2, name: 'Xóa bỏ');
      final noteRepo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 'n1',
            title: 'Ghi chú',
            content: 'Nội dung',
            createdAt: DateTime(2026, 1, 1),
            tags: [tag1, tag2],
          ),
        ],
      );
      final noteVm = NoteViewModel(repository: noteRepo);
      final tagRepo = FakeTagRepository(initialTags: [tag1, tag2]);
      final tagVm = TagViewModel(noteViewModel: noteVm, repository: tagRepo);
      await Future<void>.delayed(Duration.zero);
      addTearDown(() {
        tagVm.dispose();
        noteVm.dispose();
      });

      await tagVm.deleteTag(2);

      expect(tagVm.tags.map((t) => t.id), [1]);
      expect(noteVm.notes.single.tags?.map((t) => t.id), [1]);
      expect(tagRepo.deletedIds, [2]);
    });
  });
}
