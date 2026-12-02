import 'package:flutter/material.dart';

/// `abstract final class` (Dart 3) ngăn việc khởi tạo object (`AppColors()`) và
/// ngăn kế thừa (`extends AppColors`), biến class thành namespace thuần chứa
/// hằng số `static const` dùng chung toàn app.
abstract final class AppColors {
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF4F4F5);
  static const Color border = Color(0xFFE4E4E7);

  static const Color textPrimary = Color(0xFF18181B);
  static const Color textSecondary = Color(0xFF52525B);
  static const Color textMuted = Color(0xFFA1A1AA);
  static const Color onDark = Color(0xFFFFFFFF);

  static const Color defaultAccent = Color(0xFF2B5B7A);

  static const List<Color> accentPresets = [
    Color(0xFF18181B),
    Color(0xFF2B5B7A),
    Color(0xFF1F5E5B),
    Color(0xFF2D5A43),
    Color(0xFF9A4A3A),
    Color(0xFF5B3E6B),
  ];

  static const Color danger = Color(0xFFB91C1C);
  static const Color actionShare = Color(0xFF3F3F46);
  static const Color actionArchive = Color(0xFF52525B);
  static const Color actionRestore = Color(0xFF2D5A43);

  static const List<Color> tagColors = [
    Color(0xFF2B5B7A),
    Color(0xFFA63434),
    Color(0xFFB45309),
    Color(0xFF9A7B2C),
    Color(0xFF2D6A4F),
    Color(0xFF1E6B6B),
    Color(0xFF6B3FA0),
    Color(0xFF4A5568),
  ];

  static const Color defaultTagColor = Color(0xFF2B5B7A);

  /// `computeLuminance()` tính độ sáng cảm nhận của màu trong khoảng 0.0 (đen)
  /// đến 1.0 (trắng). Ngưỡng 0.5 quyết định dùng chữ tối (trên nền sáng) hay
  /// chữ trắng (trên nền tối) để đảm bảo độ tương phản khi đổi accent/tag color.
  static Color onColor(Color background) {
    return background.computeLuminance() > 0.5 ? textPrimary : onDark;
  }
}

abstract final class AppTypography {
  static const String fontFamily = 'Roboto';

  static const double titleLarge = 24.0;
  static const double titleMedium = 18.0;
  static const double body = 16.0;
  static const double bodySmall = 14.0;
  static const double caption = 12.0;
}

abstract final class AppSpacing {
  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 6.0;
  static const double md = 8.0;
  static const double lg = 12.0;
  static const double xl = 16.0;
  static const double xxl = 20.0;
  static const double xxxl = 24.0;
}

abstract final class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double pill = 999.0;
}

abstract final class AppIconSize {
  static const double sm = 18.0;
  static const double md = 20.0;
  static const double lg = 24.0;
  static const double swipeAction = 28.0;
  static const double emptyState = 56.0;
}

abstract final class AppInsets {
  static const EdgeInsets page = EdgeInsets.all(AppSpacing.xl);

  // Chừa 88dp ở đáy để FloatingActionButton không che ghi chú cuối khi cuộn.
  static const EdgeInsets listWithFab = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    AppSpacing.xl,
    AppSpacing.xl,
    88.0,
  );

  static const EdgeInsets editor = EdgeInsets.symmetric(
    horizontal: AppSpacing.xl,
  );

  static const EdgeInsets sheet = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    0.0,
    AppSpacing.xl,
    AppSpacing.xl,
  );

  static const EdgeInsets banner = EdgeInsets.symmetric(
    horizontal: AppSpacing.xl,
    vertical: AppSpacing.md,
  );

  static const EdgeInsets chip = EdgeInsets.symmetric(
    horizontal: 10.0,
    vertical: AppSpacing.xs,
  );
}
