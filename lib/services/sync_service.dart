import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';
import 'package:just_a_note_app/repositories/settings_repository.dart';
import 'package:just_a_note_app/repositories/tag_repository.dart';
import 'package:just_a_note_app/repositories/todo_gamification_repository.dart';
import 'package:just_a_note_app/repositories/todo_repository.dart';

class SyncService {
  final FirebaseFirestore _firestore;
  final NoteRepository _noteRepo;
  final TagRepository _tagRepo;
  final TodoRepository _todoRepo;
  final TodoGamificationRepository _gamificationRepo;
  final SettingsRepository _settingsRepo;

  SyncService({
    FirebaseFirestore? firestore,
    NoteRepository? noteRepo,
    TagRepository? tagRepo,
    TodoRepository? todoRepo,
    TodoGamificationRepository? gamificationRepo,
    SettingsRepository? settingsRepo,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _noteRepo = noteRepo ?? NoteRepository(),
       _tagRepo = tagRepo ?? TagRepository(),
       _todoRepo = todoRepo ?? TodoRepository(),
       _gamificationRepo = gamificationRepo ?? TodoGamificationRepository(),
       _settingsRepo = settingsRepo ?? SettingsRepository();

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  DateTime? _parseRemoteTime(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  Future<void> _commitBatchOps(
    List<void Function(WriteBatch batch)> ops,
  ) async {
    const chunkSize = 450;
    for (var i = 0; i < ops.length; i += chunkSize) {
      final batch = _firestore.batch();
      final end = (i + chunkSize < ops.length) ? i + chunkSize : ops.length;
      for (var j = i; j < end; j++) {
        ops[j](batch);
      }
      await batch.commit();
    }
  }

  /// Đồng bộ toàn bộ dữ liệu giữa SQLite và Cloud Firestore theo uid
  Future<DateTime> syncAll(String uid) async {
    final batchOps = <void Function(WriteBatch)>[];

    await _syncTags(uid, batchOps);
    await _syncNotes(uid, batchOps);
    await _syncTodos(uid, batchOps);
    await _syncGamification(uid, batchOps);
    await _syncSettings(uid, batchOps);

    if (batchOps.isNotEmpty) {
      await _commitBatchOps(batchOps);
    }

    final syncTime = DateTime.now();
    await _settingsRepo.saveLastSyncAt(syncTime);
    return syncTime;
  }

  Future<void> _syncTags(
    String uid,
    List<void Function(WriteBatch)> batchOps,
  ) async {
    final col = _userDoc(uid).collection('tags');
    final localTags = await _tagRepo.getAllTagsForSync();
    final remoteSnap = await col.get();

    final localById = <String, Tag>{
      for (final t in localTags)
        if (t.id != null) t.id.toString(): t,
    };
    final remoteById = {for (final doc in remoteSnap.docs) doc.id: doc.data()};

    final allIds = {...localById.keys, ...remoteById.keys};
    for (final id in allIds) {
      final local = localById[id];
      final remote = remoteById[id];

      if (local != null && remote == null) {
        batchOps.add(
          (b) => b.set(col.doc(id), _tagToFirestore(local), SetOptions(merge: true)),
        );
      } else if (local == null && remote != null) {
        await _tagRepo.upsertTagFromSync(_tagFromFirestore(id, remote));
      } else if (local != null && remote != null) {
        final localTime =
            local.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final remoteTime =
            _parseRemoteTime(remote['updatedAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0);

        if (localTime.isAfter(remoteTime)) {
          batchOps.add(
            (b) => b.set(col.doc(id), _tagToFirestore(local), SetOptions(merge: true)),
          );
        } else if (remoteTime.isAfter(localTime)) {
          await _tagRepo.upsertTagFromSync(_tagFromFirestore(id, remote));
        }
      }
    }
  }

  Future<void> _syncNotes(
    String uid,
    List<void Function(WriteBatch)> batchOps,
  ) async {
    final col = _userDoc(uid).collection('notes');
    final localNotes = await _noteRepo.getAllNotesForSync();
    final remoteSnap = await col.get();

    final localById = {for (final n in localNotes) n.id: n};
    final remoteById = {for (final doc in remoteSnap.docs) doc.id: doc.data()};

    final allIds = {...localById.keys, ...remoteById.keys};
    for (final id in allIds) {
      final local = localById[id];
      final remote = remoteById[id];

      if (local != null && remote == null) {
        batchOps.add(
          (b) => b.set(col.doc(id), _noteToFirestore(local), SetOptions(merge: true)),
        );
      } else if (local == null && remote != null) {
        final (note, tagIds) = _noteFromFirestore(id, remote);
        await _noteRepo.upsertNoteFromSync(note, tagIds);
      } else if (local != null && remote != null) {
        final localTime = local.updatedAt ?? local.createdAt;
        final remoteTime =
            _parseRemoteTime(remote['updatedAt']) ??
            _parseRemoteTime(remote['createdAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0);

        if (localTime.isAfter(remoteTime)) {
          batchOps.add(
            (b) => b.set(col.doc(id), _noteToFirestore(local), SetOptions(merge: true)),
          );
        } else if (remoteTime.isAfter(localTime)) {
          final (note, tagIds) = _noteFromFirestore(id, remote);
          await _noteRepo.upsertNoteFromSync(note, tagIds);
        }
      }
    }
  }

  Future<void> _syncTodos(
    String uid,
    List<void Function(WriteBatch)> batchOps,
  ) async {
    final col = _userDoc(uid).collection('todos');
    final localTodos = await _todoRepo.getAllTodosForSync();
    final remoteSnap = await col.get();

    final localById = {for (final t in localTodos) t.id: t};
    final remoteById = {for (final doc in remoteSnap.docs) doc.id: doc.data()};

    final allIds = {...localById.keys, ...remoteById.keys};
    for (final id in allIds) {
      final local = localById[id];
      final remote = remoteById[id];

      if (local != null && remote == null) {
        batchOps.add(
          (b) => b.set(col.doc(id), _todoToFirestore(local), SetOptions(merge: true)),
        );
      } else if (local == null && remote != null) {
        await _todoRepo.upsertTodoFromSync(_todoFromFirestore(id, remote));
      } else if (local != null && remote != null) {
        final localTime = local.updatedAt ?? local.createdAt;
        final remoteTime =
            _parseRemoteTime(remote['updatedAt']) ??
            _parseRemoteTime(remote['createdAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0);

        if (localTime.isAfter(remoteTime)) {
          batchOps.add(
            (b) => b.set(col.doc(id), _todoToFirestore(local), SetOptions(merge: true)),
          );
        } else if (remoteTime.isAfter(localTime)) {
          await _todoRepo.upsertTodoFromSync(_todoFromFirestore(id, remote));
        }
      }
    }
  }

  Future<void> _syncGamification(
    String uid,
    List<void Function(WriteBatch)> batchOps,
  ) async {
    final docRef = _userDoc(uid).collection('meta').doc('gamification');
    final localProgress = await _gamificationRepo.getProgress();
    final localAchievements = await _gamificationRepo.getUnlockedAchievements();
    final remoteSnap = await docRef.get();
    final remote = remoteSnap.data();

    final localTime =
        localProgress.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final remoteTime = remote != null
        ? (_parseRemoteTime(remote['updatedAt']) ??
              DateTime.fromMillisecondsSinceEpoch(0))
        : null;

    final mergedAchievements = <String, UnlockedAchievement>{
      for (final a in localAchievements) a.id: a,
    };
    if (remote != null && remote['achievements'] is List) {
      for (final item in (remote['achievements'] as List)) {
        if (item is Map<String, dynamic>) {
          final ach = UnlockedAchievement.fromMap(item);
          mergedAchievements.putIfAbsent(ach.id, () => ach);
        }
      }
    }
    await _gamificationRepo.unlockAchievements(
      mergedAchievements.values.toList(),
    );

    if (remote == null ||
        (remoteTime != null && localTime.isAfter(remoteTime))) {
      batchOps.add(
        (b) => b.set(docRef, {
          'totalXp': localProgress.totalXp,
          'currentStreak': localProgress.currentStreak,
          'bestStreak': localProgress.bestStreak,
          'lastCompletedDate': localProgress.lastCompletedDate,
          'totalCompletedCount': localProgress.totalCompletedCount,
          'onTimeCompletedCount': localProgress.onTimeCompletedCount,
          'updatedAt': (localProgress.updatedAt ?? DateTime.now())
              .toIso8601String(),
          'achievements': mergedAchievements.values
              .map((a) => a.toMap())
              .toList(),
        }, SetOptions(merge: true)),
      );
    } else if (remoteTime != null && remoteTime.isAfter(localTime)) {
      await _gamificationRepo.saveProgress(
        TodoProgress.fromMap(remote).copyWith(updatedAt: remoteTime),
      );
    }
  }

  Future<void> _syncSettings(
    String uid,
    List<void Function(WriteBatch)> batchOps,
  ) async {
    final docRef = _userDoc(uid).collection('meta').doc('settings');
    final localSettings = await _settingsRepo.getSettings();
    final localTime =
        await _settingsRepo.getSettingsUpdatedAt() ??
        DateTime.fromMillisecondsSinceEpoch(0);

    final remoteSnap = await docRef.get();
    final remote = remoteSnap.data();

    if (remote == null) {
      final data = Map<String, dynamic>.from(localSettings.toMap())
        ..remove('exportPath')
        ..remove('exportPathLabel')
        ..['updatedAt'] = DateTime.now().toIso8601String();
      batchOps.add((b) => b.set(docRef, data, SetOptions(merge: true)));
      return;
    }

    final remoteTime =
        _parseRemoteTime(remote['updatedAt']) ??
        DateTime.fromMillisecondsSinceEpoch(0);

    if (localTime.isAfter(remoteTime)) {
      final data = Map<String, dynamic>.from(localSettings.toMap())
        ..remove('exportPath')
        ..remove('exportPathLabel')
        ..['updatedAt'] = localTime.toIso8601String();
      batchOps.add((b) => b.set(docRef, data, SetOptions(merge: true)));
    } else if (remoteTime.isAfter(localTime)) {
      final stringMap = <String, String>{
        for (final e in remote.entries)
          if (e.value != null && e.key != 'updatedAt')
            e.key: e.value.toString(),
      };
      final parsed = AppSettings.fromMap(stringMap).copyWith(
        exportPath: localSettings.exportPath,
        exportPathLabel: localSettings.exportPathLabel,
      );
      await _settingsRepo.saveSettingsFromSync(parsed, remoteTime);
    }
  }

  Map<String, dynamic> _tagToFirestore(Tag tag) => {
    'id': tag.id,
    'name': tag.name,
    'color': tag.color.toARGB32(),
    'updatedAt': (tag.updatedAt ?? DateTime.now()).toIso8601String(),
    'isDeleted': tag.isDeleted,
  };

  Tag _tagFromFirestore(String docId, Map<String, dynamic> map) => Tag(
    id: (map['id'] as num?)?.toInt() ?? int.tryParse(docId),
    name: (map['name'] as String?) ?? '',
    color: Color((map['color'] as num?)?.toInt() ?? 0xFF2B5B7A),
    updatedAt: _parseRemoteTime(map['updatedAt']),
    isDeleted: (map['isDeleted'] as bool?) ?? false,
  );

  Map<String, dynamic> _noteToFirestore(Note note) => {
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'createdAt': note.createdAt.toIso8601String(),
    'updatedAt': (note.updatedAt ?? note.createdAt).toIso8601String(),
    'deletedAt': note.deletedAt?.toIso8601String(),
    'archivedAt': note.archivedAt?.toIso8601String(),
    'isPinned': note.isPinned,
    'imagePath': note.imagePath,
    'backgroundColor': note.backgroundColor,
    'isDeleted': note.isDeleted,
    'tagIds': (note.tags ?? const [])
        .map((t) => t.id)
        .whereType<int>()
        .toList(),
  };

  (Note, List<int>) _noteFromFirestore(
    String docId,
    Map<String, dynamic> map,
  ) {
    final tagIds =
        (map['tagIds'] as List?)?.map((e) => (e as num).toInt()).toList() ??
        const <int>[];
    final note = Note(
      id: (map['id'] as String?) ?? docId,
      title: (map['title'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      createdAt: _parseRemoteTime(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseRemoteTime(map['updatedAt']),
      deletedAt: _parseRemoteTime(map['deletedAt']),
      archivedAt: _parseRemoteTime(map['archivedAt']),
      isPinned: (map['isPinned'] as bool?) ?? false,
      imagePath: map['imagePath'] as String?,
      backgroundColor: (map['backgroundColor'] as num?)?.toInt(),
      isDeleted: (map['isDeleted'] as bool?) ?? false,
    );
    return (note, tagIds);
  }

  Map<String, dynamic> _todoToFirestore(Todo todo) => {
    'id': todo.id,
    'title': todo.title,
    'description': todo.description,
    'dueDate': Todo.formatDateOnly(todo.dueDate),
    'endDate': Todo.formatDateOnly(todo.endDate),
    'startTime': todo.startTime,
    'endTime': todo.endTime,
    'isDone': todo.isDone,
    'completedAt': todo.completedAt?.toIso8601String(),
    'xpAwarded': todo.xpAwarded,
    'createdAt': todo.createdAt.toIso8601String(),
    'updatedAt': (todo.updatedAt ?? todo.createdAt).toIso8601String(),
    'noteId': todo.noteId,
    'reminderMinutes': todo.reminderMinutes,
    'isDeleted': todo.isDeleted,
  };

  Todo _todoFromFirestore(String docId, Map<String, dynamic> map) {
    final startStr =
        (map['dueDate'] as String?) ?? Todo.formatDateOnly(DateTime.now());
    final endStr = (map['endDate'] as String?) ?? startStr;
    return Todo(
      id: (map['id'] as String?) ?? docId,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      dueDate: DateTime.parse(startStr),
      endDate: DateTime.parse(endStr),
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isDone: (map['isDone'] as bool?) ?? false,
      completedAt: _parseRemoteTime(map['completedAt']),
      xpAwarded: (map['xpAwarded'] as bool?) ?? false,
      createdAt: _parseRemoteTime(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseRemoteTime(map['updatedAt']),
      noteId: map['noteId'] as String?,
      reminderMinutes:
          (map['reminderMinutes'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      isDeleted: (map['isDeleted'] as bool?) ?? false,
    );
  }
}
