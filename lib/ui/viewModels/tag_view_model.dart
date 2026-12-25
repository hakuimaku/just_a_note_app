import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/repositories/tag_repository.dart';

import '../../models/tag.dart';

import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';

class TagViewModel extends ChangeNotifier {
  final List<Tag> _tags = [];
  final TagRepository _repository;
  // Getter cho View đọc danh sách nhãn
  // unmodifiable tránh sai sót khi code
  List<Tag> get tags => List.unmodifiable(_tags);
  final NoteViewModel? noteViewModel;
  // Khi khởi tạo ViewModel ở app.dart -> tự động tải dữ liệu từ SQLite lên
  TagViewModel({this.noteViewModel, TagRepository? repository})
    : _repository = repository ?? TagRepository() {
    loadTags();
  }
  // ----- QUẢN LÝ NHÃN (TAG) ----
  //Đọc toàn bộ nhãn từ SQLite
  Future<void> loadTags() => _change(() async {
    final loadedTags = await _repository.getAllTags();
    _tags
      ..clear()
      ..addAll(loadedTags);
    notifyListeners();
  });

  // Logic thêm 1 nhãn mới
  Future<void> addTag(String name, {Color color = AppColors.defaultTagColor}) =>
      _change(() async {
        if (name.trim().isEmpty) return;

        final newTag = Tag(name: name.trim(), color: color);
        // Vì id của Tag là AUTOINCREMENT do SQLite cấp, nên lấy id từ SQLite
        // gắn vào newTag rồi đưa lên RAM _tags
        final id = await _repository.insertTag(newTag);
        _tags.add(newTag.copyWith(id: id));
        notifyListeners();
      });

  Future<void> _change(Future<void> Function() action) =>
      noteViewModel?.enqueueTagChange(action) ?? action();

  Future<void> updateTag(int id, String name, {Color? color}) =>
      _change(() async {
        final oldTag = _tags.where((tag) => tag.id == id).firstOrNull;
        if (oldTag == null || name.trim().isEmpty) return;
        final updated = oldTag.copyWith(name: name.trim(), color: color);
        await _repository.updateTag(updated);
        final index = _tags.indexWhere((tag) => tag.id == id);
        if (index == -1) return;
        _tags[index] = updated;
        noteViewModel?.onTagUpdated(updated);
        notifyListeners();
      });

  Future<void> deleteTag(int id) => _change(() async {
    await _repository.deleteTag(id);
    _tags.removeWhere((tag) => tag.id == id);
    noteViewModel?.onTagDeleted(id);
    notifyListeners();
  });
}
