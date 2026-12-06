import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';
import 'package:just_a_note_app/ui/viewModels/settings_view_model.dart';

import '../../core/date_time_ext.dart';
import '../../core/note_image_helper.dart';

class NoteViewModel extends ChangeNotifier {
  final List<Note> _notes = [];
  final NoteRepository _repository;
  final SettingsViewModel? settingsViewModel;
  final VoidCallback? onNotesPermanentlyDeleted;

  // Lưu lại kiểu sắp xếp hiện tại để chỉ rebuild danh sách Note khi sortOrder thực sự đổi
  late NoteSortOrder _sortOrder;

  // Khi khởi tạo ViewModel ở app.dart -> tự động tải dữ liệu và lắng nghe SettingsViewModel
  NoteViewModel({
    this.settingsViewModel,
    NoteRepository? repository,
    this.onNotesPermanentlyDeleted,
  }) : _repository = repository ?? NoteRepository() {
    _sortOrder =
        settingsViewModel?.settings.sortOrder ?? NoteSortOrder.updatedDesc;
    settingsViewModel?.addListener(_onSettingsChanged);
    loadNotes();
  }

  void _onSettingsChanged() {
    final newOrder = settingsViewModel?.settings.sortOrder;
    if (newOrder != null && newOrder != _sortOrder) {
      _sortOrder = newOrder;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    settingsViewModel?.removeListener(_onSettingsChanged);
    super.dispose();
  }

  // Hàm sắp xếp dùng chung theo cài đặt của người dùng
  int _compareNotes(Note a, Note b) {
    // Hàm này có ý nghĩa khi trả về -1 là a đứng trước b trả về 1 là b đứng trước a
    // thì ghi chú ghim luôn nằm trên cùng
    if (a.isPinned != b.isPinned) {
      return a.isPinned ? -1 : 1;
    }
    switch (_sortOrder) {
      case NoteSortOrder.updatedDesc:
        final timeA = a.updatedAt ?? a.createdAt;
        final timeB = b.updatedAt ?? b.createdAt;
        return timeB.compareTo(timeA);
      case NoteSortOrder.createdDesc:
        return b.createdAt.compareTo(a.createdAt);
      case NoteSortOrder.titleAsc:
        final rawA = a.title.trim().isNotEmpty
            ? a.title.trim()
            : a.content.trim();
        final rawB = b.title.trim().isNotEmpty
            ? b.title.trim()
            : b.content.trim();
        final keyA = _toVietnameseSortKey(rawA);
        final keyB = _toVietnameseSortKey(rawB);
        final result = keyA.compareTo(keyB);
        if (result != 0) return result;
        // Nếu trùng tên thì xếp ghi chú mới cập nhật hơn lên trước
        final timeA = a.updatedAt ?? a.createdAt;
        final timeB = b.updatedAt ?? b.createdAt;
        return timeB.compareTo(timeA);
    }
  }

  // Chuẩn hóa chuỗi tiếng Việt để sắp xếp đúng thứ tự bảng chữ cái:
  // a < ă < â < b < c < d < đ < e < ê ... < o < ô < ơ ... < u < ư
  String _toVietnameseSortKey(String input) {
    var str = input.toLowerCase();
    const toneGroups = <String, String>{
      'a': 'àáảãạ',
      'a{': 'ăằắẳẵặ',
      'a|': 'âầấẩẫậ',
      'd{': 'đ',
      'e': 'èéẻẽẹ',
      'e{': 'êềếểễệ',
      'i': 'ìíỉĩị',
      'o': 'òóỏõọ',
      'o{': 'ôồốổỗộ',
      'o|': 'ơờớởỡợ',
      'u': 'ùúủũụ',
      'u{': 'ưừứửữự',
      'y': 'ỳýỷỹỵ',
    };
    toneGroups.forEach((replacement, chars) {
      for (int i = 0; i < chars.length; i++) {
        str = str.replaceAll(chars[i], replacement);
      }
    });
    return str;
  }

  // Getter cho View đọc danh sách ghi chú
  // Chỉ lấy các ghi chú chưa xóa cho màn hình Ghi chú chính (đã sắp xếp theo cài đặt)
  List<Note> get notes {
    final list =
        _notes
            .where((note) => note.deletedAt == null && note.archivedAt == null)
            .toList()
          ..sort(_compareNotes);
    return List.unmodifiable(list);
  }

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
          ..sort(_compareNotes);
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
  //Đọc toàn bộ ghi chú từ SQLite
  Future<void> loadNotes() async {
    await _repository.deleteExpiredTrashNotes();
    final loadedNotes = await _repository.getAllNotes();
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
  }) async {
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
    _notes.insert(0, newNote);
    // Báo hiệu cho các View đang lắng nghe vẽ lại giao diện
    notifyListeners();
    await _repository.insertNote(newNote);
    return newNote;
  }

  // Cập nhật ghi chú trên RAM (đưa lên đầu danh sách) rồi lưu xuống SQLite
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
  }) async {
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
        _isSameTags(oldNote.tags, tags) &&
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
    _notes.removeAt(index);
    _notes.insert(0, updatedNote);
    notifyListeners();
    await _repository.updateNote(updatedNote);
    // Điều kiện nếu ảnh cũ bị xóa hoặc bị thay bằng ảnh mới -> dọn file cũ ra khỏi bộ nhớ
    if (oldNote.imagePath != null &&
        oldNote.imagePath != updatedNote.imagePath) {
      await NoteImageHelper.deleteLocalImage(oldNote.imagePath);
    }
  }

  Future<void> togglePinNote(String id) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final updatedNote = _notes[index].copyWith(
      isPinned: !_notes[index].isPinned,
      updatedAt: DateTime.now(),
    );
    _notes[index] = updatedNote;
    notifyListeners();
    await _repository.updateNote(updatedNote);
  }

  // Chuyển ghi chú vào Thùng rác (Xóa mềm - lưu tối đa 30 ngày)
  Future<void> moveToTrash(String id) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final now = DateTime.now();
    final trashedNote = _notes[index].copyWith(
      deletedAt: now,
      updatedAt: now,
    );
    await _repository.updateNote(trashedNote);
    _notes[index] = trashedNote;
    notifyListeners();
  }

  // Khôi phục ghi chú từ Thùng rác về lại danh sách chính
  Future<void> restoreNote(String id) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final restoredNote = _notes[index].copyWith(
      clearDeletedAt: true,
      updatedAt: DateTime.now(),
    );
    await _repository.updateNote(restoredNote);
    _notes[index] = restoredNote;
    notifyListeners();
  }

  // Xóa vĩnh viễn 1 ghi chú khỏi Thùng rác và SQLite
  Future<void> deleteNotePermanently(String id) async {
    await _repository.deleteNote(id);
    _notes.removeWhere((note) => note.id == id);
    notifyListeners();
    onNotesPermanentlyDeleted?.call();
  }

  // Dọn sạch toàn bộ ghi chú trong Thùng rác
  Future<void> emptyTrash() async {
    await _repository.emptyTrash();
    _notes.removeWhere((note) => note.deletedAt != null);
    notifyListeners();
    onNotesPermanentlyDeleted?.call();
  }

  // Dọn dẹp các ghi chú đã quá hạn 30 ngày trên cả RAM và SQLite (gọi khi mở app hoặc khi vào Thùng rác)
  Future<void> purgeExpiredTrashNotes() async {
    await _repository.deleteExpiredTrashNotes();
    final beforeCount = _notes.length;
    _notes.removeWhere(
      (note) => note.deletedAt != null && note.deletedAt!.isTrashExpired,
    );
    if (_notes.length != beforeCount) {
      notifyListeners();
      onNotesPermanentlyDeleted?.call();
    }
  }

  // ----- Archive Ghi chú -----
  Future<void> archiveNote(String id) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final now = DateTime.now();
    final archivedNote = _notes[index].copyWith(
      archivedAt: now,
      isPinned: false,
      updatedAt: now,
    );
    // Cập nhật RAM trước để Dismissible loại bỏ item ngay trong frame kế tiếp.
    _notes[index] = archivedNote;
    notifyListeners();
    await _repository.updateNote(archivedNote);
  }

  Future<void> unarchiveNote(String id, {bool restorePinned = false}) async {
    final index = _notes.indexWhere((note) => note.id == id);
    if (index == -1) return;
    final unarchivedNote = _notes[index].copyWith(
      clearArchivedAt: true,
      isPinned: restorePinned ? true : null,
      updatedAt: DateTime.now(),
    );
    _notes[index] = unarchivedNote;
    notifyListeners();
    await _repository.updateNote(unarchivedNote);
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
