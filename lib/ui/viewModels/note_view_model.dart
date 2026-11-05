import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/note.dart';

class NoteViewModel extends ChangeNotifier {
  final List<Note> _notes = [];

  // Getter cho View đọc danh sách ghi chú
  // unmodifiable tránh sai sót khi code
  List<Note> get notes => List.unmodifiable(_notes);

  // Logic thêm 1 note mới
  void addNote(String title, String content) {
    if (title.trim().isEmpty && content.trim().isEmpty) return;

    final newNote = Note(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: content,
      createdAt: DateTime.now(),
    );

    _notes.insert(0, newNote);

    // Báo hiệu cho các View đang lắng nghe vẽ lại giao diện
    notifyListeners();
  }

  void deleteNote(String id) {
    _notes.removeWhere((note) => note.id == id);
    notifyListeners();
  }
}
