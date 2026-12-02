// Chỉ phục vụ tạo dữ liệu mẫu khi phát triển ở Debug Mode.
// Không được gọi từ luồng production; khi build release sẽ bị Dart tree-shake cùng nhánh if (kDebugMode).

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/theme/theme.dart';
import '../models/note.dart';
import '../models/tag.dart';
import '../repositories/database_helper.dart';

abstract final class DebugDataSeeder {
  /// Chèn bộ 5 nhãn mẫu + 20 ghi chú test trong 1 transaction.
  /// Dùng id cố định cho ghi chú và tái sử dụng nhãn trùng tên để bấm lại không bị nhân đôi.
  static Future<void> seedSampleData({DatabaseHelper? dbHelper}) async {
    if (!kDebugMode) return;

    final db = await (dbHelper ?? DatabaseHelper.instance).database;
    final now = DateTime.now();

    final tagSpecs = <(String, int)>[
      ('Công việc', 0),
      ('Cá nhân', 4),
      ('Học tập', 5),
      ('Ý tưởng', 6),
      ('Quan trọng', 1),
    ];

    await db.transaction((txn) async {
      final tagIdsByName = <String, int>{};

      for (final (name, colorIndex) in tagSpecs) {
        final existing = await txn.query(
          DatabaseHelper.tagTable,
          columns: ['id'],
          where: 'name = ?',
          whereArgs: [name],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          tagIdsByName[name] = existing.first['id'] as int;
        } else {
          final tag = Tag(name: name, color: AppColors.tagColors[colorIndex]);
          tagIdsByName[name] = await txn.insert(
            DatabaseHelper.tagTable,
            tag.toMap(),
          );
        }
      }

      final seededNotes = <(Note, List<String>)>[
        (
          Note(
            id: 'debug_seed_note_01',
            title: 'Áo mới cho chuyến đi Đà Lạt',
            content:
                'Kiểm tra áo khoác gió, giày đi bộ và máy ảnh trước thứ Sáu.',
            createdAt: now.subtract(const Duration(minutes: 15)),
          ),
          ['Cá nhân'],
        ),
        (
          Note(
            id: 'debug_seed_note_02',
            title: 'Ăn sáng lành mạnh trong tuần',
            content:
                'Thứ 2: Yến mạch sữa chua\nThứ 3: Bánh mì trứng ốp la\nThứ 4: Phở gà ít béo',
            createdAt: now.subtract(const Duration(hours: 2)),
            updatedAt: now.subtract(const Duration(minutes: 5)),
          ),
          ['Cá nhân', 'Quan trọng'],
        ),
        (
          Note(
            id: 'debug_seed_note_03',
            title: 'Âm nhạc tập trung khi lập trình',
            content:
                'Playlist Lo-fi Beats, Piano Instrumental và Ambient Rain không lời.',
            createdAt: now.subtract(const Duration(hours: 5)),
          ),
          ['Cá nhân', 'Học tập'],
        ),
        (
          Note(
            id: 'debug_seed_note_04',
            title: 'Dạo phố cuối tuần cùng bạn',
            content: 'Ghé quán cà phê sách ở quận 1 lúc 9h sáng, sau đó ăn trưa.',
            createdAt: now.subtract(const Duration(days: 1, hours: 2)),
          ),
          ['Cá nhân'],
        ),
        (
          Note(
            id: 'debug_seed_note_05',
            title: 'Đọc sách Clean Architecture',
            content:
                'Tóm tắt chương 22: Dependency Rule chỉ đi từ ngoài vào trong, giữ domain độc lập với UI và DB.',
            createdAt: now.subtract(const Duration(days: 1, hours: 6)),
            updatedAt: now.subtract(const Duration(hours: 1)),
          ),
          ['Học tập', 'Công việc'],
        ),
        (
          Note(
            id: 'debug_seed_note_06',
            title: '',
            content:
                'Ghi chú không có tiêu đề để kiểm tra hiển thị nội dung thay thế trên NoteCard và sắp xếp A-Z.',
            createdAt: now.subtract(const Duration(days: 2)),
          ),
          ['Ý tưởng'],
        ),
        (
          Note(
            id: 'debug_seed_note_07',
            title:
                'Kế hoạch sprint 4: tối ưu hiệu năng truy vấn SQLite, hoàn thiện unit test và kiểm tra trải nghiệm người dùng trên màn hình nhỏ',
            content:
                'Tiêu đề rất dài để kiểm tra xuống dòng và cắt chữ trên thẻ ghi chú cũng như màn hình soạn thảo.',
            createdAt: now.subtract(const Duration(days: 3)),
          ),
          ['Công việc', 'Quan trọng'],
        ),
        (
          Note(
            id: 'debug_seed_note_08',
            title: 'Ghi chú nội dung dài nhiều dòng',
            content:
                'Dòng 1: Kiểm tra tùy chọn số dòng xem trước 2 / 3 / 5 dòng trong Cài đặt.\n'
                'Dòng 2: Kiểm tra cuộn mượt trong NoteEditorScreen khi nội dung vượt quá chiều cao màn hình.\n'
                'Dòng 3: Kiểm tra bộ đếm ký tự khi bật hoặc tắt trong Cài đặt.\n'
                'Dòng 4: Thử gắn nhiều nhãn cùng lúc để xem chip có tự xuống dòng đẹp không.\n'
                'Dòng 5: Thử chỉnh sửa nội dung rồi quay lại để kiểm tra updatedAt có đổi không.\n'
                'Dòng 6: Dòng cuối cùng dùng để kiểm tra cắt dòng ở chế độ xem trước 5 dòng.',
            createdAt: now.subtract(const Duration(days: 4)),
          ),
          ['Công việc', 'Học tập', 'Ý tưởng'],
        ),
        (
          Note(
            id: 'debug_seed_note_09',
            title: 'Ý tưởng tính năng tìm kiếm nhanh',
            content:
                'Hỗ trợ tìm theo tiêu đề, nội dung và lọc kết hợp nhiều nhãn cùng lúc.',
            createdAt: now.subtract(const Duration(days: 7)),
          ),
          ['Ý tưởng', 'Công việc'],
        ),
        (
          Note(
            id: 'debug_seed_note_10',
            title: 'Checklist chuẩn bị thuyết trình môn Mobile',
            content:
                '- Demo luồng tạo/sửa/xóa ghi chú\n- Demo gắn nhãn & lọc theo nhãn\n- Demo Archive & Trash 30 ngày\n- Demo đổi màu nhấn trong Settings',
            createdAt: now.subtract(const Duration(days: 12)),
          ),
          ['Học tập', 'Quan trọng'],
        ),
        (
          Note(
            id: 'debug_seed_note_11',
            title: 'Ghi chú không gắn nhãn nào',
            content:
                'Dùng để kiểm tra giao diện NoteCard khi danh sách tags rỗng.',
            createdAt: now.subtract(const Duration(days: 20)),
          ),
          [],
        ),
        (
          Note(
            id: 'debug_seed_note_12',
            title: 'Tài liệu ôn tập Dart 3',
            content:
                'Records, Pattern Matching, Sealed Classes và Switch Expression.',
            createdAt: DateTime(now.year, 1, 15, 9, 30),
          ),
          ['Học tập'],
        ),
        (
          Note(
            id: 'debug_seed_note_13',
            title: 'Nhật ký dự án năm trước',
            content:
                'Mốc thời gian năm trước để kiểm tra định dạng đầy đủ dd/MM/yyyy, HH:mm.',
            createdAt: DateTime(now.year - 1, 11, 20, 18, 45),
          ),
          ['Cá nhân', 'Ý tưởng'],
        ),
        (
          Note(
            id: 'debug_seed_note_14',
            title: 'Hóa đơn điện nước tháng trước',
            content: 'Đã thanh toán xong, lưu trữ lại để đối chiếu khi cần.',
            createdAt: now.subtract(const Duration(days: 35)),
            archivedAt: now.subtract(const Duration(days: 2)),
          ),
          ['Cá nhân'],
        ),
        (
          Note(
            id: 'debug_seed_note_15',
            title: 'Bản nháp bài báo cáo thực tập',
            content:
                'Phiên bản v1 đã nộp, giữ trong Lưu trữ làm tài liệu tham khảo.',
            createdAt: now.subtract(const Duration(days: 45)),
            archivedAt: now.subtract(const Duration(days: 5)),
          ),
          ['Học tập', 'Công việc'],
        ),
        (
          Note(
            id: 'debug_seed_note_16',
            title: 'Danh sách phim đã xem',
            content: 'Interstellar, Inception, Spirited Away, Parasite.',
            createdAt: now.subtract(const Duration(days: 60)),
            archivedAt: now.subtract(const Duration(days: 10)),
          ),
          [],
        ),
        (
          Note(
            id: 'debug_seed_note_17',
            title: 'Ghi chú cuộc họp khởi động dự án',
            content:
                'Chốt kiến trúc MVVM + SQLite offline-first, không phụ thuộc backend.',
            createdAt: now.subtract(const Duration(days: 90)),
            archivedAt: now.subtract(const Duration(days: 14)),
          ),
          ['Công việc', 'Quan trọng'],
        ),
        (
          Note(
            id: 'debug_seed_note_18',
            title: 'Ghi chú nháp vừa xóa hôm nay',
            content:
                'Dùng để test khôi phục và hiển thị còn 30 ngày trong Thùng rác.',
            createdAt: now.subtract(const Duration(days: 3)),
            deletedAt: now.subtract(const Duration(hours: 1)),
          ),
          ['Ý tưởng'],
        ),
        (
          Note(
            id: 'debug_seed_note_19',
            title: 'Ghi chú đã xóa 15 ngày trước',
            content:
                'Kiểm tra đếm ngược số ngày còn lại ở giữa chu kỳ 30 ngày.',
            createdAt: now.subtract(const Duration(days: 25)),
            deletedAt: now.subtract(const Duration(days: 15)),
          ),
          ['Cá nhân'],
        ),
        (
          Note(
            id: 'debug_seed_note_20',
            title: 'Ghi chú sắp hết hạn thùng rác (còn 1 ngày)',
            content:
                'Mốc biên 29 ngày để kiểm tra ghi chú chưa bị tự động xóa trước hạn 30 ngày.',
            createdAt: now.subtract(const Duration(days: 40)),
            deletedAt: now.subtract(const Duration(days: 29)),
          ),
          ['Quan trọng'],
        ),
      ];

      for (final (note, tagNames) in seededNotes) {
        await txn.insert(
          DatabaseHelper.noteTable,
          note.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.delete(
          DatabaseHelper.noteTagTable,
          where: 'noteId = ?',
          whereArgs: [note.id],
        );
        for (final tagName in tagNames) {
          final tagId = tagIdsByName[tagName];
          if (tagId != null) {
            await txn.insert(DatabaseHelper.noteTagTable, {
              'noteId': note.id,
              'tagId': tagId,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      }
    });
  }
}
