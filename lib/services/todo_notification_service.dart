import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/todo.dart';

class ReminderPreset {
  final int minutes;
  final String label;

  const ReminderPreset(this.minutes, this.label);
}

class TodoNotificationService {
  static const String _channelId = 'todo_reminders';
  static const String _channelName = 'Nhắc nhở công việc';
  static const String _channelDescription =
      'Thông báo nhắc trước hạn cho danh sách công việc';

  static const List<ReminderPreset> presets = [
    ReminderPreset(0, 'Đúng giờ'),
    ReminderPreset(30, 'Trước 30 phút'),
    ReminderPreset(60, 'Trước 1 giờ'),
    ReminderPreset(1440, 'Trước 1 ngày'),
    ReminderPreset(4320, 'Trước 3 ngày'),
    ReminderPreset(10080, 'Trước 7 ngày'),
  ];

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _permissionsRequested = false;

  TodoNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static String formatOffsetLabel(int minutes) {
    for (final preset in presets) {
      if (preset.minutes == minutes) return preset.label;
    }
    if (minutes <= 0) return 'Đúng giờ';
    if (minutes % 1440 == 0) {
      return 'Trước ${minutes ~/ 1440} ngày';
    }
    if (minutes % 60 == 0) {
      return 'Trước ${minutes ~/ 60} giờ';
    }
    return 'Trước $minutes phút';
  }

  /// Ghép ngày bắt đầu (`dueDate`) với giờ bắt đầu (`startTime`, mặc định 09:00
  /// nếu là công việc cả ngày).
  static DateTime resolveEventStart(
    Todo todo, {
    int defaultHour = 9,
    int defaultMinute = 0,
  }) {
    var hour = defaultHour;
    var minute = defaultMinute;
    final rawTime = todo.startTime?.trim();
    if (rawTime != null && rawTime.isNotEmpty) {
      final parts = rawTime.split(':');
      if (parts.length == 2) {
        final parsedHour = int.tryParse(parts[0]);
        final parsedMinute = int.tryParse(parts[1]);
        if (parsedHour != null &&
            parsedMinute != null &&
            parsedHour >= 0 &&
            parsedHour <= 23 &&
            parsedMinute >= 0 &&
            parsedMinute <= 59) {
          hour = parsedHour;
          minute = parsedMinute;
        }
      }
    }
    return DateTime(
      todo.dueDate.year,
      todo.dueDate.month,
      todo.dueDate.day,
      hour,
      minute,
    );
  }

  /// Tính danh sách các mốc thông báo hợp lệ ở tương lai cho một [Todo].
  static List<({int offsetMinutes, DateTime notifyAt})> computeReminderSchedule(
    Todo todo, {
    DateTime? now,
  }) {
    if (todo.isDone || todo.reminderMinutes.isEmpty) return const [];
    final referenceNow = now ?? DateTime.now();
    final eventStart = resolveEventStart(todo);
    final uniqueOffsets = todo.reminderMinutes.toSet().toList()..sort();

    final result = <({int offsetMinutes, DateTime notifyAt})>[];
    for (final offset in uniqueOffsets) {
      if (offset < 0) continue;
      final notifyAt = eventStart.subtract(Duration(minutes: offset));
      if (notifyAt.isAfter(referenceNow)) {
        result.add((offsetMinutes: offset, notifyAt: notifyAt));
      }
    }
    return result;
  }

  /// Tạo notification ID 31-bit ổn định từ `(todoId, offsetMinutes)`.
  static int notificationIdFor(String todoId, int offsetMinutes) {
    final key = '$todoId#$offsetMinutes';
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> init({void Function(String todoId)? onSelectTodo}) async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
      }

      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onSelectTodo?.call(payload);
          }
        },
      );
      _initialized = true;

      if (onSelectTodo != null) {
        final launchDetails = await _plugin.getNotificationAppLaunchDetails();
        final launchPayload = launchDetails?.notificationResponse?.payload;
        if (launchDetails?.didNotificationLaunchApp == true &&
            launchPayload != null &&
            launchPayload.isNotEmpty) {
          onSelectTodo(launchPayload);
        }
      }
    } catch (e) {
      debugPrint('TodoNotificationService.init skipped: $e');
    }
  }

  /// Chỉ xin quyền khi người dùng thực sự đặt nhắc nhở thay vì làm phiền lúc mở app.
  Future<void> requestPermissions() async {
    if (!_initialized || _permissionsRequested) return;
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        final notifEnabled =
            await androidImpl.areNotificationsEnabled() ?? false;
        if (!notifEnabled) {
          await androidImpl.requestNotificationsPermission();
        }
        final canExact =
            await androidImpl.canScheduleExactNotifications() ?? true;
        if (!canExact) {
          await androidImpl.requestExactAlarmsPermission();
        }
      }
      _permissionsRequested = true;
    } catch (e) {
      debugPrint('TodoNotificationService.requestPermissions error: $e');
    }
  }

  Future<void> syncTodo(Todo todo) async {
    if (!_initialized) return;
    await cancelTodo(todo.id);
    if (computeReminderSchedule(todo).isNotEmpty) {
      await requestPermissions();
    }
    await _scheduleTodo(todo);
  }

  Future<void> _scheduleTodo(Todo todo) async {
    final schedule = computeReminderSchedule(todo);
    if (schedule.isEmpty) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    for (final item in schedule) {
      final id = notificationIdFor(todo.id, item.offsetMinutes);
      final scheduledDate = tz.TZDateTime.from(item.notifyAt, tz.local);
      final body = _buildNotificationBody(todo, item.offsetMinutes);

      try {
        await _plugin.zonedSchedule(
          id: id,
          title: todo.title.trim().isEmpty ? 'Nhắc nhở công việc' : todo.title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: todo.id,
        );
        debugPrint(
          'TodoNotificationService: scheduled exact id=$id at $scheduledDate',
        );
      } catch (_) {
        // Fallback nếu thiết bị chưa cấp quyền exact alarm trên Android 14+
        try {
          await _plugin.zonedSchedule(
            id: id,
            title: todo.title.trim().isEmpty
                ? 'Nhắc nhở công việc'
                : todo.title,
            body: body,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: todo.id,
          );
          debugPrint(
            'TodoNotificationService: scheduled inexact id=$id at $scheduledDate',
          );
        } catch (e) {
          debugPrint('TodoNotificationService.syncTodo error: $e');
        }
      }
    }
  }

  Future<void> cancelTodo(String todoId) async {
    if (!_initialized) return;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.payload == todoId) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (e) {
      debugPrint('TodoNotificationService.cancelTodo error: $e');
    }
  }

  Future<void> rescheduleAll(List<Todo> todos) async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('TodoNotificationService.rescheduleAll cancelAll error: $e');
    }
    for (final todo in todos) {
      if (!todo.isDone && todo.reminderMinutes.isNotEmpty) {
        await _scheduleTodo(todo);
      }
    }
  }

  String _buildNotificationBody(Todo todo, int offsetMinutes) {
    final prefix = formatOffsetLabel(offsetMinutes);
    final timePart = todo.startTime != null && todo.startTime!.isNotEmpty
        ? 'lúc ${todo.startTime}'
        : 'cả ngày';
    final datePart =
        '${todo.dueDate.day.toString().padLeft(2, '0')}/${todo.dueDate.month.toString().padLeft(2, '0')}';
    return '$prefix • $datePart ($timePart)';
  }
}
