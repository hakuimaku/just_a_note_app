import 'package:flutter/material.dart';

import 'theme/app_tokens.dart';

/// Cầu nối tạm thời (compatibility bridge) giữ nguyên tên class `Theme` và các
/// field cũ để 18 file UI hiện tại vẫn biên dịch bình thường trong lúc chưa
/// chuyển sang dùng `AppTheme`.
///
/// Mọi hằng số ở đây đều trỏ thẳng sang `app_tokens.dart` (không khai báo lại
/// giá trị màu/kích thước). Sau khi toàn bộ UI bỏ `hide Theme` và chuyển sang
/// import `core/theme/theme.dart`, file này sẽ được xóa.
abstract final class Theme {
  static const String fontFamily = AppTypography.fontFamily;
  static const double fontSize = AppTypography.body;
  static const double fontSizeAppTitle = AppTypography.titleLarge;
  static const double fontSizeNoteTitle = AppTypography.titleMedium;
  static const double fontSizeSmall = AppTypography.bodySmall;
  static const double fontSizeCaption = AppTypography.caption;

  static const Color backgroundColor = AppColors.surface;
  static const Color primaryColor = AppColors.defaultAccent;
  static const Color foregroundColor = AppColors.textPrimary;
  static const Color dangerColor = AppColors.danger;
  static const Color hintColor = AppColors.textMuted;
  static const Color secondaryTextColor = AppColors.textSecondary;
  static const Color borderColor = AppColors.border;
  static const double cardRadius = AppRadius.md;

  static const EdgeInsets defaultPadding = AppInsets.page;
  static const EdgeInsets editorPadding = AppInsets.editor;
  static const EdgeInsets listPadding = AppInsets.listWithFab;

  static const List<Color> tagColors = AppColors.tagColors;
}
