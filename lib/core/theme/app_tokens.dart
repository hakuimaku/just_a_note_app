import 'package:flutter/material.dart';

/// 12 màu nhấn cố định (không custom mã màu). Toàn bộ đều là tông trầm/tối
/// để đảm bảo chữ/icon trắng trên Drawer, FAB, SnackBar và nút bấm luôn rõ nét.
enum AppAccentColor {
  inkBlack(AppColors.defaultAccent, 'Đen mực'),
  deepNavy(Color(0xFF1E3A5F), 'Xanh hải quân'),
  deepIndigo(Color(0xFF2E2A6E), 'Xanh chàm'),
  deepTeal(Color(0xFF164E4A), 'Xanh cổ vịt'),
  deepForest(Color(0xFF1F4D36), 'Xanh rừng'),
  deepOlive(Color(0xFF3E4A24), 'Xanh ô-liu'),
  deepTerracotta(Color(0xFF7C3A1D), 'Cam đất'),
  deepBurgundy(Color(0xFF6E2626), 'Đỏ rượu vang'),
  deepRose(Color(0xFF6B2145), 'Hồng mận'),
  deepPlum(Color(0xFF43285C), 'Tím mận'),
  espressoBrown(Color(0xFF4A3222), 'Nâu espresso'),
  deepSlate(Color(0xFF334155), 'Xám đá');

  final Color color;
  final String label;

  const AppAccentColor(this.color, this.label);

  static AppAccentColor fromName(String? name) {
    return AppAccentColor.values.firstWhere(
      (e) => e.name == name,
      orElse: () => AppAccentColor.inkBlack,
    );
  }
}

/// Bộ 4 sắc độ đồng bộ cho một theme màu của ghi chú:
/// - [chrome]: sắc độ đậm hơn dùng cho AppBar & Scaffold
/// - [base]: sắc độ chính dùng cho thân Note & NoteCard (giá trị lưu vào DB)
/// - [surface]: sắc độ nhạt hơn dùng cho pill Todo, card phụ & modal
/// - [border]: màu viền / divider hài hòa với scheme
/// - [accent]: sắc độ nhấn cho icon & điểm nổi bật
class NoteColorScheme {
  final String label;
  final Color base;
  final Color chrome;
  final Color surface;
  final Color border;
  final Color accent;

  const NoteColorScheme({
    required this.label,
    required this.base,
    required this.chrome,
    required this.surface,
    required this.border,
    required this.accent,
  });
}

/// `abstract final class` (Dart 3) ngăn việc khởi tạo object (`AppColors()`) và
/// ngăn kế thừa (`extends AppColors`), biến class thành namespace thuần chứa
/// hằng số `static const` dùng chung toàn app.
abstract final class AppColors {
  static const Color background = Color(0xFFF6F6F7);
  static const Color chromeSurface = Color(0xFFE6E6EA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFE6E6EA);
  static const Color border = Color(0xFFE4E4E7);

  static const Color textPrimary = Color(0xFF141414);
  static const Color textSecondary = Color(0xFF6B6B70);
  static const Color textMuted = Color(0xFF9E9EA4);
  static const Color onDark = Color(0xFFFFFFFF);

  static const Color defaultAccent = Color(0xFF141414);

  static const Color danger = Color(0xFFB91C1C);
  static const Color holiday = Color(0xFF7C3A1D);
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
  // Bảng 8 scheme màu cho từng ghi chú (null = dùng theme mặc định của app).
  static const List<NoteColorScheme> noteBackgroundColors = [
    NoteColorScheme(
      label: 'Vàng kem',
      base: Color(0xFFFDF0B8),
      chrome: Color(0xFFF3DE8A),
      surface: Color(0xFFFEF7DC),
      border: Color(0xFFE8CE72),
      accent: Color(0xFF8A6D1B),
    ),
    NoteColorScheme(
      label: 'Cam đào',
      base: Color(0xFFFBD9C4),
      chrome: Color(0xFFF2BC9B),
      surface: Color(0xFFFEECE0),
      border: Color(0xFFE8AD89),
      accent: Color(0xFF9A4D24),
    ),
    NoteColorScheme(
      label: 'Hồng phấn',
      base: Color(0xFFF7D6DF),
      chrome: Color(0xFFEBB6C6),
      surface: Color(0xFFFCEBF0),
      border: Color(0xFFE2A2B6),
      accent: Color(0xFF8F3557),
    ),
    NoteColorScheme(
      label: 'Tím oải hương',
      base: Color(0xFFE4D9F7),
      chrome: Color(0xFFCDBBEE),
      surface: Color(0xFFF2ECFC),
      border: Color(0xFFBBA6E2),
      accent: Color(0xFF5A3D94),
    ),
    NoteColorScheme(
      label: 'Xanh trời',
      base: Color(0xFFD4E7FA),
      chrome: Color(0xFFB4D3F2),
      surface: Color(0xFFEAF3FD),
      border: Color(0xFF9EC3E8),
      accent: Color(0xFF235B8C),
    ),
    NoteColorScheme(
      label: 'Xanh bạc hà',
      base: Color(0xFFD1EFE0),
      chrome: Color(0xFFB0DFC8),
      surface: Color(0xFFE8F7EF),
      border: Color(0xFF97D0B5),
      accent: Color(0xFF1E6647),
    ),
    NoteColorScheme(
      label: 'Xanh rêu nhạt',
      base: Color(0xFFE2EECF),
      chrome: Color(0xFFC9DCAB),
      surface: Color(0xFFF1F7E7),
      border: Color(0xFFB5CC93),
      accent: Color(0xFF475E24),
    ),
    NoteColorScheme(
      label: 'Xám đá nhạt',
      base: Color(0xFFE4E6EB),
      chrome: Color(0xFFCFD3DC),
      surface: Color(0xFFF2F3F6),
      border: Color(0xFFBFC4CF),
      accent: Color(0xFF475569),
    ),
  ];

  static NoteColorScheme? noteSchemeOf(int? argb) {
    if (argb == null) return null;
    for (final scheme in noteBackgroundColors) {
      if (scheme.base.toARGB32() == argb) return scheme;
    }
    final base = Color(argb);
    return NoteColorScheme(
      label: 'Tùy chỉnh',
      base: base,
      chrome: Color.lerp(base, Colors.black, 0.08)!,
      surface: Color.lerp(base, Colors.white, 0.45)!,
      border: Color.lerp(base, Colors.black, 0.14)!,
      accent: textPrimary,
    );
  }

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
  static const double xs = 3.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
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

  static const EdgeInsets editor = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    AppSpacing.md,
    AppSpacing.xl,
    0.0,
  );

  static const EdgeInsets sheet = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    0.0,
    AppSpacing.xl,
    AppSpacing.xl,
  );

  static const EdgeInsets banner = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.xs,
    AppSpacing.sm,
  );
}
