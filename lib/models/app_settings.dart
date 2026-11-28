// Các kiểu sắp xếp danh sách ghi chú
enum NoteSortOrder {
  updatedDesc('Thời gian chỉnh sửa mới nhất'),
  createdDesc('Thời gian tạo mới nhất'),
  titleAsc('Tiêu đề (A → Z)');

  final String label;
  const NoteSortOrder(this.label);

  static NoteSortOrder fromName(String? name) {
    return NoteSortOrder.values.firstWhere(
      (e) => e.name == name,
      orElse: () => NoteSortOrder.updatedDesc,
    );
  }
}

class AppSettings {
  final NoteSortOrder sortOrder;
  final int
  maxPreviewLines; // Số dòng xem trước trên NoteCard (Note, Archive, Trash)
  final bool confirmBeforeDelete; // Hỏi xác nhận trước khi chuyển vào Trash (Note, Archive)
  final bool autoFocusOnEdit; // Tự bật bàn phím khi mở xem ghi chú cũ
  final bool
  showCharacterCount; // Hiển thị bộ đếm số ký tự trong NoteEditorScreen
  final bool
  moveCheckedToBottom; // Chuyển công việc đã hoàn thành xuống cuối (Todo)

  const AppSettings({
    this.sortOrder = NoteSortOrder.updatedDesc,
    this.maxPreviewLines = 3,
    this.confirmBeforeDelete = true,
    this.autoFocusOnEdit = false,
    this.showCharacterCount = true,
    this.moveCheckedToBottom = true,
  });

  // Chuyển cấu hình thành Map để lưu vào bảng settings trong SQLite (lưu đúng 1 dòng id = 1)
  Map<String, Object?> toMap() {
    return {
      'id': 1,
      'sortOrder': sortOrder.name,
      'maxPreviewLines': maxPreviewLines,
      'confirmBeforeDelete': confirmBeforeDelete ? 1 : 0,
      'autoFocusOnEdit': autoFocusOnEdit ? 1 : 0,
      'showCharacterCount': showCharacterCount ? 1 : 0,
      'moveCheckedToBottom': moveCheckedToBottom ? 1 : 0,
    };
  }

  // Đọc Map từ SQLite chuyển ngược lại thành đối tượng AppSettings
  factory AppSettings.fromMap(Map<String, Object?> map) {
    return AppSettings(
      sortOrder: NoteSortOrder.fromName(map['sortOrder'] as String?),
      maxPreviewLines: (map['maxPreviewLines'] as int?) ?? 3,
      confirmBeforeDelete: ((map['confirmBeforeDelete'] as int?) ?? 1) == 1,
      autoFocusOnEdit: ((map['autoFocusOnEdit'] as int?) ?? 0) == 1,
      showCharacterCount: ((map['showCharacterCount'] as int?) ?? 1) == 1,
      moveCheckedToBottom: ((map['moveCheckedToBottom'] as int?) ?? 1) == 1,
    );
  }

  AppSettings copyWith({
    NoteSortOrder? sortOrder,
    int? maxPreviewLines,
    bool? confirmBeforeDelete,
    bool? autoFocusOnEdit,
    bool? showCharacterCount,
    bool? moveCheckedToBottom,
  }) {
    return AppSettings(
      sortOrder: sortOrder ?? this.sortOrder,
      maxPreviewLines: maxPreviewLines ?? this.maxPreviewLines,
      confirmBeforeDelete: confirmBeforeDelete ?? this.confirmBeforeDelete,
      autoFocusOnEdit: autoFocusOnEdit ?? this.autoFocusOnEdit,
      showCharacterCount: showCharacterCount ?? this.showCharacterCount,
      moveCheckedToBottom: moveCheckedToBottom ?? this.moveCheckedToBottom,
    );
  }
}
