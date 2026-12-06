class Todo {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final DateTime endDate;
  final String? startTime;
  final String? endTime;
  final bool isDone;
  final DateTime? completedAt;
  final bool xpAwarded;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? noteId;
  // Danh sách số phút báo trước (vd: 10080 = 7 ngày, 4320 = 3 ngày, 1440 = 1 ngày, 0 = đúng giờ)
  final List<int> reminderMinutes;
  final bool isDeleted;

  Todo({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDate,
    DateTime? endDate,
    this.startTime,
    this.endTime,
    this.isDone = false,
    this.completedAt,
    this.xpAwarded = false,
    required this.createdAt,
    this.updatedAt,
    this.noteId,
    this.reminderMinutes = const [],
    this.isDeleted = false,
  }) : endDate = endDate ?? dueDate;

  DateTime get startDate => dueDate;

  bool get isMultiDay =>
      dueDate.year != endDate.year ||
      dueDate.month != endDate.month ||
      dueDate.day != endDate.day;

  bool get hasTime =>
      (startTime != null && startTime!.isNotEmpty) ||
      (endTime != null && endTime!.isNotEmpty);

  // Chỉ tính quá hạn khi ngày kết thúc đã qua ngày hiện tại (so sánh theo ngày thuần, bỏ phần giờ)
  bool isOverdue([DateTime? reference]) {
    if (isDone) return false;
    final now = reference ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.isBefore(today);
  }

  static String formatDateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      // Lưu dueDate và endDate dạng "yyyy-MM-dd" (ngày thuần, không giờ) để so sánh khoảng ngày trong SQLite
      'dueDate': formatDateOnly(dueDate),
      'endDate': formatDateOnly(endDate),
      'startTime': startTime,
      'endTime': endTime,
      'isDone': isDone ? 1 : 0,
      'completedAt': completedAt?.toIso8601String(),
      'xpAwarded': xpAwarded ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'noteId': noteId,
      'reminderMinutes': reminderMinutes.join(','),
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  factory Todo.fromMap(Map<String, Object?> map) {
    final startStr = map['dueDate'] as String;
    final endStr = (map['endDate'] as String?) ?? startStr;
    final completedAtStr = map['completedAt'] as String?;
    final reminderStr = (map['reminderMinutes'] as String?) ?? '';
    final reminderMinutes = reminderStr.trim().isEmpty
        ? const <int>[]
        : reminderStr
              .split(',')
              .map((e) => int.tryParse(e.trim()))
              .whereType<int>()
              .toList();
    return Todo(
      id: map['id'] as String,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      dueDate: DateTime.parse(startStr),
      endDate: DateTime.parse(endStr),
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isDone: (map['isDone'] as int) == 1,
      completedAt:
          completedAtStr != null ? DateTime.parse(completedAtStr) : null,
      xpAwarded: ((map['xpAwarded'] as int?) ?? 0) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : null,
      noteId: map['noteId'] as String?,
      reminderMinutes: reminderMinutes,
      isDeleted: ((map['isDeleted'] as int?) ?? 0) == 1,
    );
  }

  Todo copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    DateTime? endDate,
    String? startTime,
    bool clearStartTime = false,
    String? endTime,
    bool clearEndTime = false,
    bool? isDone,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? xpAwarded,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? noteId,
    bool clearNoteId = false,
    List<int>? reminderMinutes,
    bool? isDeleted,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      endDate: endDate ?? this.endDate,
      startTime: clearStartTime ? null : (startTime ?? this.startTime),
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      isDone: isDone ?? this.isDone,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      xpAwarded: xpAwarded ?? this.xpAwarded,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      noteId: clearNoteId ? null : (noteId ?? this.noteId),
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
