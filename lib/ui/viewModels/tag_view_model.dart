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
  Future<void> loadTags() async {
    final loadedTags = await _repository.getAllTags();
    _tags
      ..clear()
      ..addAll(loadedTags);
    notifyListeners();
  }

  // Logic thêm 1 nhãn mới
  Future<void> addTag(
    String name, {
    Color color = AppColors.defaultTagColor,
  }) async {
    if (name.trim().isEmpty) return;

    final newTag = Tag(name: name.trim(), color: color);
    // Vì id của Tag là AUTOINCREMENT do SQLite cấp, nên lấy id từ SQLite
    // gắn vào newTag rồi đưa lên RAM _tags
    final id = await _repository.insertTag(newTag);
    _tags.add(newTag.copyWith(id: id));
    notifyListeners();
  }

  // Cập nhật nhãn trên cả RAM (_tags và _notes) rồi lưu xuống SQLite
  Future<void> updateTag(int id, String name, {Color? color}) async {
    final index = _tags.indexWhere((tag) => tag.id == id);
    if (index == -1) return;
    final oldTag = _tags[index];
    if (name.trim().isEmpty) return;
    final updatedTag = oldTag.copyWith(name: name.trim(), color: color);
    // 1. Cập nhật trên RAM của TagViewModel
    _tags[index] = updatedTag;
    notifyListeners();
    // 2. Báo cho NoteViewModel cập nhật các Note đang giữ nhãn này trên RAM
    noteViewModel?.onTagUpdated(updatedTag);
    // 3. Lưu xuống SQLite
    await _repository.updateTag(updatedTag);
  }

  // Xóa nhãn khỏi cả RAM (_tags và _notes) và SQLite
  Future<void> deleteTag(int id) async {
    // 1. Xóa khỏi RAM của TagViewModel
    _tags.removeWhere((tag) => tag.id == id);
    notifyListeners();
    // 2. Báo cho NoteViewModel gỡ nhãn này khỏi các Note trên RAM
    noteViewModel?.onTagDeleted(id);
    // 3. Xóa dưới SQLite (tự động CASCADE xóa trong bảng note_tags)
    await _repository.deleteTag(id);
  }
}
