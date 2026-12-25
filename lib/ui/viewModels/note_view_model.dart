import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';

import '../../core/date_time_ext.dart';
import '../../core/note_image_helper.dart';

class NoteViewModel extends ChangeNotifier {
  final List<Note> _notes = [];
  final NoteRepository _repository;
  final VoidCallback? onNotesPermanentlyDeleted;

  NoteViewModel({NoteRepository? repository, this.onNotesPermanentlyDeleted})
    : _repository = repository ?? NoteRepository() {
    loadNotes();
  }

  Future<void> _pending = Future.value();

  // Cả đọc và ghi phải chờ thao tác trước hoàn tất. Lỗi chỉ trả về cho
  // bên gọi thao tác đó, không làm gián đoạn các thao tác đang chờ.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final ready = Completer<void>();
    final previous = _pending;
    _pending = ready.future;
    return previous.then((_) => action()).whenComplete(ready.complete);
  }

  Future<void> enqueueTagChange(Future<void> Function() action) =>
      _enqueue(action);

  Future<Note?> noteForEditor(String id) =>
      _enqueue(() async => getNoteById(id));

  String? _selectedId;
  Note? get selectedNote {
    final id = _selectedId;
    final note = id == null ? null : getNoteById(id);
    return note?.archivedAt == null ? note : null;
  }

  void selectNote(String? id) {
    if (_selectedId == id) return;
    _selectedId = id;
    notifyListeners();
  }

  void clearSelection() => selectNote(null);

  List<Note> get notes => List.unmodifiable([
    for (final pinned in [true, false])
      for (final note in _notes)
        if (note.deletedAt == null &&
            note.archivedAt == null &&
            note.isPinned == pinned)
          note,
  ]);

  // index là vị trí trong nhóm đích sau khi bỏ thẻ đang kéo.
  Future<void> moveNote(
    String id, {
    required bool pinned,
    required int index,
  }) => _enqueue(() async {
    final source = getNoteById(id);
    if (source == null || source.archivedAt != null) return;
    final group = notes.where((n) => n.isPinned == pinned).toList();
    if (source.isPinned == pinned && group.indexOf(source) == index) return;
    group.remove(source);
    if (index < 0 || index > group.length) return;
    final beforeId = index == group.length ? null : group[index].id;
    final pinChange = source.isPinned == pinned
        ? null
        : source.copyWith(isPinned: pinned, updatedAt: DateTime.now());
    await _repository.moveNote(id, beforeId: beforeId, pinChange: pinChange);
    final current = getNoteById(id);
    if (current == null) return;
    _notes.remove(current);
    final target = _notes.indexWhere((n) => n.id == beforeId);
    _notes.insert(
      target < 0 ? _notes.length : target,
      pinChange == null
          ? current
          : current.copyWith(isPinned: pinned, updatedAt: pinChange.updatedAt),
    );
    notifyListeners();
  });

  // Chỉ lấy các ghi chú đang ở trong Thùng rác và CHƯA quá hạn 30 ngày (xếp mới xóa nhất lên đầu)
  List<Note> get trashNotes {
    final list =
        _notes
            .where(
              (note) =>
                  note.deletedAt != null && !note.deletedAt!.isTrashExpired,
            )
            .toList()
          ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
    return List.unmodifiable(list);
  }

  List<Note> get archiveNotes {
    final list =
        _notes
            .where((note) => note.deletedAt == null && note.archivedAt != null)
            .toList()
          ..sort((a, b) {
            if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
            return (b.updatedAt ?? b.createdAt).compareTo(
              a.updatedAt ?? a.createdAt,
            );
          });
    return List.unmodifiable(list);
  }

  // Các getter đếm nhanh số lượng cho màn hình Cài đặt (không tạo List mới, không chạy sort)
  int get noteCount => _notes
      .where((note) => note.deletedAt == null && note.archivedAt == null)
      .length;

  int get archiveCount => _notes
      .where((note) => note.deletedAt == null && note.archivedAt != null)
      .length;

  int get trashCount => _notes
      .where(
        (note) => note.deletedAt != null && !note.deletedAt!.isTrashExpired,
      )
      .length;

  // Tìm ghi chú chưa nằm trong thùng rác theo id (dùng để hiển thị/mở Note liên kết từ Todo)
  Note? getNoteById(String id) {
    for (final note in _notes) {
      if (note.id == id && note.deletedAt == null) {
        return note;
      }
    }
    return null;
  }

  // ----- QUẢN LÝ GHI CHÚ (NOTE) -----
  Future<void> loadNotes() => _enqueue(_loadNotes);

  Future<T> syncAndReload<T>(Future<T> Function() sync) => _enqueue(() async {
    try {
      return await sync();
    } finally {
      // Đồng bộ có thể đã ghi một phần vào SQLite trước khi gặp lỗi mạng.
      await _loadNotes();
    }
  });

  Future<void> _loadNotes() async {
    await _repository.deleteExpiredTrashNotes();
    final loadedNotes = await _repository.getAllNotes();
    _selectedId = null;
    _notes
      ..clear()
      ..addAll(loadedNotes);
    notifyListeners();
  }

  // Logic thêm 1 note mới; trả về Note vừa tạo để màn hình editor có thể gắn Todo ngay
  Future<Note?> addNote(
    String title,
    String content, {
    List<Tag>? tags,
    int? backgroundColor,
    bool isPinned = false,
    String? imagePath,
  }) => _enqueue(() async {
    if (title.trim().isEmpty &&
        content.trim().isEmpty &&
        (imagePath == null || imagePath.isEmpty)) {
      return null;
    }

    var nextId = DateTime.now().microsecondsSinceEpoch;
    while (_notes.any((n) => n.id == nextId.toString())) {
      nextId++;
    }

    final newNote = Note(
      id: nextId.toString(),
      title: title,
      content: content,
      createdAt: DateTime.now(),
      tags: tags,
      backgroundColor: backgroundColor,
      isPinned: isPinned,
      imagePath: imagePath,
    );
    final saved = await _repository.insertNote(newNote);
    _notes.insert(0, saved);
    notifyListeners();
    return saved;
  });

  Future<void> _save(Note note, {bool toFront = false}) async {
    final saved = await _repository.updateNote(note, toFront: toFront);
    final index = _notes.indexWhere((n) => n.id == note.id);
    if (index == -1) return;
    _notes.removeAt(index);
    _notes.insert(toFront ? 0 : index, saved);
    if (_selectedId == note.id &&
        (note.deletedAt != null || note.archivedAt != null)) {
      _selectedId = null;
    }
    notifyListeners();
  }

  Future<void> updateNote(
    String id,
    String title,
    String content, {
    List<Tag>? tags,
    int? backgroundColor,
    bool clearBackgroundColor = false,
    bool? isPinned,
    String? imagePath,
    bool clearImagePath = false,
  }) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final oldNote = _notes[index];
    final nextBackgroundColor = clearBackgroundColor
        ? null
        : (backgroundColor ?? oldNote.backgroundColor);
    final nextImagePath = clearImagePath
        ? null
        : (imagePath ?? oldNote.imagePath);
    final isSameImage = oldNote.imagePath == nextImagePath;
    if (oldNote.title == title &&
        oldNote.content == content &&
        _isSameTags(oldNote.tags, tags ?? oldNote.tags) &&
        oldNote.backgroundColor == nextBackgroundColor &&
        (isPinned == null || oldNote.isPinned == isPinned) &&
        isSameImage) {
      return;
    }
    if (title.trim().isEmpty &&
        content.trim().isEmpty &&
        nextImagePath == null) {
      return;
    }
    final updatedNote = oldNote.copyWith(
      title: title,
      content: content,
      updatedAt: DateTime.now(),
      tags: tags,
      backgroundColor: backgroundColor,
      clearBackgroundColor: clearBackgroundColor,
      isPinned: isPinned,
      imagePath: imagePath,
      clearImagePath: clearImagePath,
    );
    await _save(updatedNote, toFront: true);
    // Điều kiện nếu ảnh cũ bị xóa hoặc bị thay bằng ảnh mới -> dọn file cũ ra khỏi bộ nhớ
    if (oldNote.imagePath != null &&
        oldNote.imagePath != updatedNote.imagePath) {
      await NoteImageHelper.deleteLocalImage(oldNote.imagePath);
    }
  });

  Future<void> togglePinNote(String id) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final updatedNote = _notes[index].copyWith(
      isPinned: !_notes[index].isPinned,
      updatedAt: DateTime.now(),
    );
    await _save(updatedNote, toFront: true);
  });

  // Chuyển ghi chú vào Thùng rác (Xóa mềm - lưu tối đa 30 ngày)
  Future<void> moveToTrash(String id) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final now = DateTime.now();
    final trashedNote = _notes[index].copyWith(deletedAt: now, updatedAt: now);
    await _save(trashedNote);
  });

  // Khôi phục ghi chú từ Thùng rác về lại danh sách chính
  Future<void> restoreNote(String id) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final restoredNote = _notes[index].copyWith(
      clearDeletedAt: true,
      updatedAt: DateTime.now(),
    );
    await _save(restoredNote);
  });

  // Xóa vĩnh viễn 1 ghi chú khỏi Thùng rác và SQLite
  Future<void> deleteNotePermanently(String id) => _enqueue(() async {
    await _repository.deleteNote(id);
    _notes.removeWhere((note) => note.id == id);
    notifyListeners();
    onNotesPermanentlyDeleted?.call();
  });

  // Dọn sạch toàn bộ ghi chú trong Thùng rác
  Future<void> emptyTrash() => _enqueue(() async {
    await _repository.emptyTrash();
    _notes.removeWhere((note) => note.deletedAt != null);
    notifyListeners();
    onNotesPermanentlyDeleted?.call();
  });

  // Dọn dẹp các ghi chú đã quá hạn 30 ngày trên cả RAM và SQLite (gọi khi mở app hoặc khi vào Thùng rác)
  Future<void> purgeExpiredTrashNotes() => _enqueue(() async {
    await _repository.deleteExpiredTrashNotes();
    final beforeCount = _notes.length;
    _notes.removeWhere(
      (note) => note.deletedAt != null && note.deletedAt!.isTrashExpired,
    );
    if (_notes.length != beforeCount) {
      notifyListeners();
      onNotesPermanentlyDeleted?.call();
    }
  });

  // ----- Archive Ghi chú -----
  Future<void> archiveNote(String id) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final now = DateTime.now();
    final archivedNote = _notes[index].copyWith(
      archivedAt: now,
      updatedAt: now,
    );
    await _save(archivedNote);
  });

  Future<void> unarchiveNote(String id) => _enqueue(() async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final unarchivedNote = _notes[index].copyWith(
      clearArchivedAt: true,
      updatedAt: DateTime.now(),
    );
    await _save(unarchivedNote);
  });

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
