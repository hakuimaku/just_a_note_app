import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';

class NoteViewModel extends ChangeNotifier {
  final List<Note> _notes = [];
  final NoteRepository _repository = NoteRepository();
  // Getter cho View đọc danh sách ghi chú
  // unmodifiable tránh sai sót khi code
  List<Note> get notes => List.unmodifiable(_notes);
  // Khi khởi tạo ViewModel ở app.dart -> tự động tải dữ liệu từ SQLite lên
  NoteViewModel() {
    loadNotes();
  }
  // ----- QUẢN LÝ GHI CHÚ (NOTE) -----
  //Đọc toàn bộ ghi chú từ SQLite
  Future<void> loadNotes() async {
    final loadedNotes = await _repository.getAllNotes();
    _notes
      ..clear()
      ..addAll(loadedNotes);
    notifyListeners();
  }

  // Logic thêm 1 note mới
  Future<void> addNote(String title, String content, {List<Tag>? tags}) async {
    if (title.trim().isEmpty && content.trim().isEmpty) return;

    final newNote = Note(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: content,
      createdAt: DateTime.now(),
      tags: tags,
    );
    _notes.insert(0, newNote);
    // Báo hiệu cho các View đang lắng nghe vẽ lại giao diện
    notifyListeners();
    await _repository.insertNote(newNote);
  }

  // Cập nhật ghi chú trên RAM (đưa lên đầu danh sách) rồi lưu xuống SQLite
  Future<void> updateNote(
    String id,
    String title,
    String content, {
    List<Tag>? tags,
  }) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final oldNote = _notes[index];
    if (oldNote.title == title &&
        oldNote.content == content &&
        _isSameTags(oldNote.tags, tags)) {
      return;
    }
    if (title.trim().isEmpty && content.trim().isEmpty) return;
    final updatedNote = oldNote.copyWith(
      title: title,
      content: content,
      updatedAt: DateTime.now(),
      tags: tags,
    );
    _notes.removeAt(index);
    _notes.insert(0, updatedNote);
    notifyListeners();
    await _repository.updateNote(updatedNote);
  }

  // Xóa ghi chú trên RAM rồi xóa trong SQLite
  Future<void> deleteNote(String id) async {
    _notes.removeWhere((note) => note.id == id);
    notifyListeners();
    await _repository.deleteNote(id);
  }

  // ----- ĐỒNG BỘ TAG TRÊN RAM CỦA NOTE (Do TagViewModel gọi sang) -----
  // Khi TagViewModel sửa tên/màu 1 tag -> cập nhật luôn tag đó trong các Note trên RAM
  void onTagUpdated(Tag updatedTag) {
    for (int i = 0; i < _notes.length; i++) {
      final noteTags = _notes[i].tags;
      if (noteTags != null && noteTags.any((t) => t.id == updatedTag.id)) {
        final newNoteTags = noteTags
            .map((t) => t.id == updatedTag.id ? updatedTag : t)
            .toList();
        _notes[i] = _notes[i].copyWith(tags: newNoteTags);
      }
    }
    notifyListeners();
  }

  // Khi TagViewModel xóa 1 tag -> gỡ luôn tag đó khỏi các Note trên RAM
  void onTagDeleted(int tagId) {
    for (int i = 0; i < _notes.length; i++) {
      final noteTags = _notes[i].tags;
      if (noteTags != null && noteTags.any((t) => t.id == tagId)) {
        final newNoteTags = noteTags.where((t) => t.id != tagId).toList();
        _notes[i] = _notes[i].copyWith(tags: newNoteTags);
      }
    }
    notifyListeners();
  }

  // Kiểm tra 2 danh sách nhãn có giống nhau không (so sánh theo số lượng và id)
  bool _isSameTags(List<Tag>? oldTags, List<Tag>? newTags) {
    final listA = oldTags ?? const [];
    final listB = newTags ?? const [];
    if (listA.length != listB.length) return false;
    for (int i = 0; i < listA.length; i++) {
      if (listA[i].id != listB[i].id) return false;
    }
    return true;
  }
}
