// Mục đích: Giả lập TagRepository lưu dữ liệu trên RAM thay cho SQLite,
// tự tăng id giống AUTOINCREMENT để kiểm thử TagViewModel mà không cần DB thật.

import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/repositories/tag_repository.dart';

// Bản giả lập TagRepository lưu trên RAM, tự mô phỏng cơ chế AUTOINCREMENT id
// của bảng `tags` trong SQLite.
class FakeTagRepository implements TagRepository {
  final List<Tag> _storage;
  int _nextId;

  final List<Tag> insertedTags = [];
  final List<Tag> updatedTags = [];
  final List<int> deletedIds = [];

  FakeTagRepository({List<Tag>? initialTags})
    : _storage = List<Tag>.of(initialTags ?? const []),
      _nextId = _computeNextId(initialTags);

  static int _computeNextId(List<Tag>? initialTags) {
    if (initialTags == null || initialTags.isEmpty) return 1;
    var maxId = 0;
    for (final tag in initialTags) {
      if (tag.id != null && tag.id! > maxId) {
        maxId = tag.id!;
      }
    }
    return maxId + 1;
  }

  List<Tag> get storedTags => List.unmodifiable(_storage);

  @override
  Future<List<Tag>> getAllTags() async {
    return List<Tag>.of(_storage);
  }

  @override
  Future<int> insertTag(Tag tag) async {
    final id = _nextId++;
    final stored = tag.copyWith(id: id);
    insertedTags.add(stored);
    _storage.add(stored);
    return id;
  }

  @override
  Future<void> updateTag(Tag tag) async {
    updatedTags.add(tag);
    final index = _storage.indexWhere((t) => t.id == tag.id);
    if (index != -1) {
      _storage[index] = tag;
    }
  }

  @override
  Future<void> deleteTag(int id) async {
    deletedIds.add(id);
    _storage.removeWhere((t) => t.id == id);
  }

  @override
  Future<List<Tag>> getAllTagsForSync() async => List<Tag>.of(_storage);

  @override
  Future<void> upsertTagFromSync(Tag tag) async {
    _storage.removeWhere((t) => t.id == tag.id);
    _storage.add(tag);
  }
}
