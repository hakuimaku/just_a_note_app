// Mục đích: Giả lập NoteRepository lưu dữ liệu trên RAM thay cho SQLite,
// giúp unit test của NoteViewModel/TagViewModel chạy nhanh, độc lập và kiểm tra được số lần ghi/xóa.

import 'package:just_a_note_app/core/date_time_ext.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';

// Bản giả lập NoteRepository lưu trên RAM thay cho SQLite để unit test
// ViewModel chạy nhanh, độc lập và không phụ thuộc plugin native của sqflite.
class FakeNoteRepository implements NoteRepository {
  final List<Note> _storage;

  // Lưu vết các lời gọi ghi/xóa để test kiểm chứng ViewModel có gọi xuống DB không
  int deleteExpiredTrashCalls = 0;
  int emptyTrashCalls = 0;
  final List<Note> insertedNotes = [];
  final List<Note> updatedNotes = [];
  final List<String> deletedIds = [];

  FakeNoteRepository({List<Note>? initialNotes})
    : _storage = List<Note>.of(initialNotes ?? const []);

  List<Note> get storedNotes => List.unmodifiable(_storage);

  @override
  Future<List<Note>> getAllNotes() async {
    return List<Note>.of(_storage);
  }

  @override
  Future<Note> insertNote(Note note) async {
    insertedNotes.add(note);
    _storage.removeWhere((n) => n.id == note.id);
    _storage.insert(0, note);
    return note;
  }

  @override
  Future<Note> updateNote(Note note, {bool toFront = false}) async {
    updatedNotes.add(note);
    final index = _storage.indexWhere((n) => n.id == note.id);
    if (index != -1) {
      _storage.removeAt(index);
      _storage.insert(toFront ? 0 : index, note);
    }
    return note;
  }

  @override
  Future<void> moveNote(String id, {String? beforeId, Note? pinChange}) async {
    final source = _storage.removeAt(_storage.indexWhere((n) => n.id == id));
    final target = _storage.indexWhere((n) => n.id == beforeId);
    _storage.insert(target < 0 ? _storage.length : target, pinChange ?? source);
  }

  @override
  Future<void> deleteNote(String id) async {
    deletedIds.add(id);
    _storage.removeWhere((n) => n.id == id);
  }

  @override
  Future<void> deleteExpiredTrashNotes() async {
    deleteExpiredTrashCalls++;
    _storage.removeWhere(
      (n) => n.deletedAt != null && n.deletedAt!.isTrashExpired,
    );
  }

  @override
  Future<void> emptyTrash() async {
    emptyTrashCalls++;
    _storage.removeWhere((n) => n.deletedAt != null);
  }

  @override
  Future<List<Note>> getAllNotesForSync() async => List<Note>.of(_storage);

  @override
  Future<void> upsertNoteFromSync(Note note, List<int> tagIds) async {
    _storage.removeWhere((n) => n.id == note.id);
    _storage.add(note);
  }
}
