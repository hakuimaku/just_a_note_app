import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';

class Tag {
  final int? id;
  final String name;
  final Color color;
  final DateTime? updatedAt;
  final bool isDeleted;

  Tag({
    this.id,
    required this.name,
    this.color = AppColors.defaultTagColor,
    this.updatedAt,
    this.isDeleted = false,
  });
  //Chuyển Tag thành map để lưu SQLite
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      // Lưu màu dưới dạng số nguyên 32-bit vào SQLite
      'color': color.toARGB32(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  //Chuyển Map đọc từ SQLite ngược lại thành đối tượng Tag
  factory Tag.fromMap(Map<String, Object?> map) {
    final updatedStr = map['updatedAt'] as String?;
    return Tag(
      id: map['id'] as int?,
      name: map['name'] as String,
      color: Color(map['color'] as int),
      updatedAt: updatedStr != null ? DateTime.parse(updatedStr) : null,
      isDeleted: (map['isDeleted'] as int? ?? 0) == 1,
    );
  }
  //Tạo bản sao mới khi cần chỉnh sửa Tag
  Tag copyWith({
    int? id,
    String? name,
    Color? color,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return Tag(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
