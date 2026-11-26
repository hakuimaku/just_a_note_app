import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Extension mở rộng trực tiếp cho kiểu DateTime để định dạng thời gian dùng chung toàn ứng dụng
extension DateTimeFormatting on DateTime {
  // Khởi tạo sẵn 1 lần để tối ưu hiệu năng khi cuộn danh sách
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _sameYearFormat = DateFormat('dd/MM, HH:mm');
  static final DateFormat _fullDateFormat = DateFormat('dd/MM/yyyy, HH:mm');

  // 1. Định dạng thời gian rút gọn cho thẻ ghi chú ("Hôm nay, 21:30", "Hôm qua, 18:05", "05/11, 09:15")
  String toRelativeString() {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    // Trong hôm nay -> "Hôm nay, 21:30"
    if (DateUtils.isSameDay(this, now)) {
      return 'Hôm nay, ${_timeFormat.format(this)}';
    }
    // Hôm qua -> "Hôm qua, 18:05"
    if (DateUtils.isSameDay(this, yesterday)) {
      return 'Hôm qua, ${_timeFormat.format(this)}';
    }
    // Cùng năm nay -> "05/11, 09:15" (bỏ năm cho gọn giống Google Keep)
    if (year == now.year) {
      return _sameYearFormat.format(this);
    }
    // Khác năm -> "05/11/2025, 09:15"
    return _fullDateFormat.format(this);
  }

  // 2. Định dạng ngày giờ đầy đủ cho màn hình soạn thảo ("12/11/2026, 20:12")
  String toFullDateTimeString() {
    return _fullDateFormat.format(this);
  }

  // Kiểm tra ghi chú đã nằm trong thùng rác đủ hoặc quá 30 ngày chưa
  bool get isTrashExpired {
    return DateTime.now().difference(this).inDays >= 30;
  }

  // 3. Tính số ngày còn lại trước khi tự động xóa khỏi thùng rác (giới hạn từ 0 đến 30 ngày)
  int get remainingTrashDays {
    final daysPassed = DateTime.now().difference(this).inDays;
    return (30 - daysPassed).clamp(0, 30);
  }
}
