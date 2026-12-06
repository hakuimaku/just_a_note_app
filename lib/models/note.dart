import 'package:just_a_note_app/models/tag.dart';

class Note {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final List<Tag>? tags;
  final DateTime? archivedAt;
  final bool isPinned;
  // Ảnh có thể null khi khởi tạo một note mới
  final String? imagePath;
  final int? backgroundColor;
  final bool isDeleted;
  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.tags,
    this.archivedAt,
    this.isPinned = false,
    this.imagePath,
    this.backgroundColor,
    this.isDeleted = false,
  });
  //Chuyển đối tượng Note thành Map để lưu vào SQLite
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      // Đổi DateTime sang chuỗi ISO-8601 (VD: "2026-11-09T20:18:07.000")
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'archivedAt': archivedAt?.toIso8601String(),
      // 1 là đang ghim 0 là chưa ghim
      'isPinned': isPinned ? 1 : 0,
      'imagePath': imagePath,
      'backgroundColor': backgroundColor,
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  // Chuyển Map đọc từ SQLite ngược lại thành đối tượng Note
  factory Note.fromMap(Map<String, Object?> map, {List<Tag>? tags}) {
    return Note(
      id: map['id'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : null,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
      archivedAt: map['archivedAt'] != null
          ? DateTime.parse(map['archivedAt'] as String)
          : null,
      isPinned: (map['isPinned'] as int? ?? 0) == 1,
      imagePath: map['imagePath'] as String?,
      tags: tags,
      backgroundColor: map['backgroundColor'] as int?,
      isDeleted: (map['isDeleted'] as int? ?? 0) == 1,
    );
  }
  //Tạo bản sao mới khi cần chỉnh sửa Note
  // clearDeletedAt = true dùng khi khôi phục ghi chú từ thùng rác (đặt deletedAt về null)
  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    bool? isPinned,
    String? imagePath,
    bool clearImagePath = false,
    List<Tag>? tags,
    int? backgroundColor,
    bool clearBackgroundColor = false,
    bool? isDeleted,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      isPinned: isPinned ?? this.isPinned,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      tags: tags ?? this.tags,
      backgroundColor: clearBackgroundColor
          ? null
          : (backgroundColor ?? this.backgroundColor),
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
