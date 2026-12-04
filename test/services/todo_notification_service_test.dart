import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/todo.dart';
import 'package:just_a_note_app/services/todo_notification_service.dart';

void main() {
  group('Todo.reminderMinutes serialization', () {
    test('toMap và fromMap lưu và đọc lại reminderMinutes đúng', () {
      final todo = Todo(
        id: 't1',
        title: 'Nộp báo cáo',
        dueDate: DateTime(2026, 12, 20),
        startTime: '14:30',
        createdAt: DateTime(2026, 12, 1),
        reminderMinutes: const [10080, 4320, 1440, 0],
      );

      final map = todo.toMap();
      expect(map['reminderMinutes'], '10080,4320,1440,0');

      final decoded = Todo.fromMap(map);
      expect(decoded.reminderMinutes, [10080, 4320, 1440, 0]);
    });

    test('fromMap xử lý chuỗi rỗng hoặc null thành danh sách rỗng', () {
      final map = Todo(
        id: 't2',
        title: 'Không nhắc',
        dueDate: DateTime(2026, 12, 20),
        createdAt: DateTime(2026, 12, 1),
      ).toMap();
      map['reminderMinutes'] = '';

      final decoded = Todo.fromMap(map);
      expect(decoded.reminderMinutes, isEmpty);
    });
  });

  group('TodoNotificationService.computeReminderSchedule', () {
    test('tính đúng mốc trước 7 ngày, 3 ngày, 1 ngày theo startTime', () {
      final todo = Todo(
        id: 't3',
        title: 'Thuyết trình',
        dueDate: DateTime(2026, 12, 20),
        startTime: '10:30',
        createdAt: DateTime(2026, 12, 1),
        reminderMinutes: const [10080, 4320, 1440, 0],
      );

      final schedule = TodoNotificationService.computeReminderSchedule(
        todo,
        now: DateTime(2026, 12, 10, 8, 0),
      );

      expect(schedule.length, 4);
      expect(schedule[0].offsetMinutes, 0);
      expect(schedule[0].notifyAt, DateTime(2026, 12, 20, 10, 30));

      expect(schedule[1].offsetMinutes, 1440);
      expect(schedule[1].notifyAt, DateTime(2026, 12, 19, 10, 30));

      expect(schedule[2].offsetMinutes, 4320);
      expect(schedule[2].notifyAt, DateTime(2026, 12, 17, 10, 30));

      expect(schedule[3].offsetMinutes, 10080);
      expect(schedule[3].notifyAt, DateTime(2026, 12, 13, 10, 30));
    });

    test('công việc cả ngày mặc định lấy 09:00 và bỏ qua mốc đã qua', () {
      final todo = Todo(
        id: 't4',
        title: 'Mua đồ',
        dueDate: DateTime(2026, 12, 20),
        createdAt: DateTime(2026, 12, 1),
        reminderMinutes: const [10080, 1440],
      );

      // Hiện tại là 18/12 -> mốc trước 7 ngày (13/12) đã qua, chỉ còn mốc 19/12 09:00
      final schedule = TodoNotificationService.computeReminderSchedule(
        todo,
        now: DateTime(2026, 12, 18, 12, 0),
      );

      expect(schedule.length, 1);
      expect(schedule[0].offsetMinutes, 1440);
      expect(schedule[0].notifyAt, DateTime(2026, 12, 19, 9, 0));
    });

    test('trả về rỗng nếu Todo đã hoàn thành', () {
      final todo = Todo(
        id: 't5',
        title: 'Đã xong',
        dueDate: DateTime(2026, 12, 20),
        isDone: true,
        createdAt: DateTime(2026, 12, 1),
        reminderMinutes: const [1440],
      );

      final schedule = TodoNotificationService.computeReminderSchedule(
        todo,
        now: DateTime(2026, 12, 10),
      );
      expect(schedule, isEmpty);
    });

    test('notificationIdFor tạo ID ổn định và khác nhau theo từng mốc', () {
      final id1 = TodoNotificationService.notificationIdFor('todo_1', 1440);
      final id2 = TodoNotificationService.notificationIdFor('todo_1', 10080);
      final id1Again = TodoNotificationService.notificationIdFor('todo_1', 1440);

      expect(id1, id1Again);
      expect(id1, isNot(id2));
      expect(id1, greaterThanOrEqualTo(0));
    });
  });
}
