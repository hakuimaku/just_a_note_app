class Todo{
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final bool isDone;
  final DateTime createdAt;

  Todo({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDate,
    this.isDone = false,
    required this.createdAt,
  });
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      // Lưu dueDate dạng "yyyy-MM-dd" (ngày thuần, không giờ)
      'dueDate': dueDate.toIso8601String().substring(0, 10),
      'isDone': isDone ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Todo.fromMap(Map<String, Object?> map) {
    return Todo(
      id: map['id'] as String,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      dueDate: DateTime.parse(map['dueDate'] as String),
      isDone: (map['isDone'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  // Tạo một bản sao của Todos với một vài thuộc tính được cập nhật
  Todo copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    bool? isDone,
    DateTime? createdAt,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
    );
  }

}