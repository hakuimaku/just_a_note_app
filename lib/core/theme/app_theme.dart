import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// `ThemeExtension<T>` là cơ chế chuẩn của Flutter để gắn thêm các thuộc tính
/// tự định nghĩa (không có sẵn trong `ColorScheme`) vào trong `ThemeData`.
///
/// Cách hoạt động:
/// 1. Đăng ký instance vào `ThemeData(extensions: [AppSemanticColors.light])`.
/// 2. Ở bất kỳ widget nào bên dưới `MaterialApp`, đọc lại bằng
///    `Theme.of(context).extension<AppSemanticColors>()` (hoặc `context.semanticColors`).
///
/// `@immutable` báo cho trình phân tích Dart bắt buộc mọi field đều là `final`
/// để object không bị thay đổi ngầm lúc chạy.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color bodyBackground;
  final Color chromeSurface;
  final Color border;
  final Color subtleSurface;
  final Color textSecondary;
  final Color textMuted;
  final Color danger;
  final Color holiday;
  final Color actionShare;
  final Color actionArchive;
  final Color actionRestore;
  final Color onAction;

  const AppSemanticColors({
    required this.bodyBackground,
    required this.chromeSurface,
    required this.border,
    required this.subtleSurface,
    required this.textSecondary,
    required this.textMuted,
    required this.danger,
    required this.holiday,
    required this.actionShare,
    required this.actionArchive,
    required this.actionRestore,
    required this.onAction,
  });

  static const AppSemanticColors light = AppSemanticColors(
    bodyBackground: AppColors.background,
    chromeSurface: AppColors.chromeSurface,
    border: AppColors.border,
    subtleSurface: AppColors.surfaceSubtle,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    danger: AppColors.danger,
    holiday: AppColors.holiday,
    actionShare: AppColors.actionShare,
    actionArchive: AppColors.actionArchive,
    actionRestore: AppColors.actionRestore,
    onAction: AppColors.onDark,
  );

  /// Bắt buộc bởi `ThemeExtension`: tạo bản sao mới và chỉ ghi đè các field
  /// được truyền vào (toán tử `??` giữ nguyên giá trị cũ nếu tham số là `null`).
  @override
  AppSemanticColors copyWith({
    Color? bodyBackground,
    Color? chromeSurface,
    Color? border,
    Color? subtleSurface,
    Color? textSecondary,
    Color? textMuted,
    Color? danger,
    Color? holiday,
    Color? actionShare,
    Color? actionArchive,
    Color? actionRestore,
    Color? onAction,
  }) {
    return AppSemanticColors(
      bodyBackground: bodyBackground ?? this.bodyBackground,
      chromeSurface: chromeSurface ?? this.chromeSurface,
      border: border ?? this.border,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      danger: danger ?? this.danger,
      holiday: holiday ?? this.holiday,
      actionShare: actionShare ?? this.actionShare,
      actionArchive: actionArchive ?? this.actionArchive,
      actionRestore: actionRestore ?? this.actionRestore,
      onAction: onAction ?? this.onAction,
    );
  }

  /// Bắt buộc bởi `ThemeExtension`: Flutter tự gọi hàm này khi có animation
  /// chuyển đổi giữa 2 `ThemeData`. Tham số `t` chạy từ 0.0 (theme cũ) đến
  /// 1.0 (theme mới), `Color.lerp` trộn tuyến tính từng màu theo `t`.
  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      bodyBackground: Color.lerp(bodyBackground, other.bodyBackground, t)!,
      chromeSurface: Color.lerp(chromeSurface, other.chromeSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      holiday: Color.lerp(holiday, other.holiday, t)!,
      actionShare: Color.lerp(actionShare, other.actionShare, t)!,
      actionArchive: Color.lerp(actionArchive, other.actionArchive, t)!,
      actionRestore: Color.lerp(actionRestore, other.actionRestore, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
    );
  }
}

/// Đổi tên thành `AppTheme` thay vì `Theme` để không trùng với widget `Theme`
/// của `package:flutter/material.dart`, nhờ đó không cần `hide Theme` khi import.
abstract final class AppTheme {
  /// Tham số đặt tên tùy chọn (`{Color accentColor = ...}`): có thể gọi
  /// `AppTheme.light()` dùng màu mặc định, hoặc truyền màu khác vào lúc build
  /// `MaterialApp(theme: AppTheme.light(accentColor: ...))` để đổi toàn app.
  static ThemeData light({Color accentColor = AppColors.defaultAccent}) {
    final onAccent = AppColors.onColor(accentColor);

    // Khởi tạo trực tiếp `ColorScheme.light(...)` thay vì `ColorScheme.fromSeed`:
    // `fromSeed` tự sinh các sắc độ pha màu seed lên surface/viền/dialog, còn
    // gán tường minh giúp giữ bề mặt trung tính và chỉ đưa accent vào `primary`.
    // `.withValues(alpha: 0.12)` tạo màu mới giữ nguyên RGB, đặt độ mờ 12%.
    final colorScheme = ColorScheme.light(
      primary: accentColor,
      onPrimary: onAccent,
      primaryContainer: accentColor.withValues(alpha: 0.12),
      onPrimaryContainer: accentColor,
      secondary: AppColors.textSecondary,
      onSecondary: AppColors.onDark,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.background,
      surfaceContainer: AppColors.surfaceSubtle,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
      onError: AppColors.onDark,
    );

    final textTheme = const TextTheme(
      headlineSmall: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.titleLarge,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.titleMedium,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.body,
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.bodySmall,
        color: AppColors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.caption,
        color: AppColors.textSecondary,
      ),
      labelSmall: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: AppColors.textSecondary,
      ),
    );

    // Các `*Theme` bên dưới hoạt động như cấu hình mặc định toàn cục: khi màn
    // hình dùng `Card()`, `AppBar()`, `AlertDialog()`, `Divider()`, Flutter tự
    // kế thừa style ở đây trừ khi widget đó truyền giá trị riêng để ghi đè.
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      // Đặt nền Scaffold trùng `chromeSurface` (cùng màu AppBar) để 2 góc ngoài
      // phía trên của phần body bo cong tự lộ đúng màu nền AppBar.
      scaffoldBackgroundColor: AppColors.chromeSurface,
      textTheme: textTheme,
      extensions: const [AppSemanticColors.light],

      // AppBar và Drawer dùng chung nền `chromeSurface`; tắt surfaceTintColor
      // và scrolledUnderElevation để Material 3 không tự phủ màu khi cuộn.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.chromeSurface,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: AppTypography.titleMedium,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),

      // Card trắng không viền, tách khối bằng độ tương phản với nền body xám nhạt.
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),

      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.chromeSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            right: Radius.circular(AppRadius.lg),
          ),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.textMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentColor,
        foregroundColor: onAccent,
        elevation: 2,
        highlightElevation: 3,
        shape: const CircleBorder(),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
        selectedColor: accentColor,
        selectedTileColor: accentColor.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),

      // `WidgetStateProperty.resolveWith` nhận tập trạng thái hiện tại (`states`:
      // selected, disabled, pressed...) của Switch/Checkbox rồi trả về màu tương ứng.
      // `WidgetStatePropertyAll` là dạng rút gọn khi mọi trạng thái dùng chung 1 giá trị.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return onAccent;
          return AppColors.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentColor;
          return AppColors.surfaceSubtle;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentColor;
          return AppColors.surfaceSubtle;
        }),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: AppTypography.bodySmall,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: AppTypography.bodySmall,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Ô nhập liệu mặc định dạng hộp nền xám nhạt bo góc (dùng trong dialog).
      // Các ô không viền như Editor/Search sẽ đặt `filled: false` + `InputBorder.none`.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.background,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: accentColor,
        contentTextStyle: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: AppTypography.bodySmall,
          color: onAccent,
        ),
        actionTextColor: onAccent,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
      ),
    );
  }

  /// Tạo bản sao `ThemeData` đồng bộ theo `NoteColorScheme` cho `NoteEditorScreen`
  /// và các modal/dialog mở trực tiếp trên màn hình đó.
  static ThemeData forNoteScheme(ThemeData baseTheme, NoteColorScheme? scheme) {
    if (scheme == null) return baseTheme;

    final accent = scheme.accent;
    final onAccent = AppColors.onColor(accent);
    final semantic =
        baseTheme.extension<AppSemanticColors>() ?? AppSemanticColors.light;

    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: accent,
        onPrimary: onAccent,
        primaryContainer: accent.withValues(alpha: 0.14),
        onPrimaryContainer: accent,
        surface: scheme.surface,
        surfaceContainerLowest: scheme.surface,
        surfaceContainerLow: scheme.base,
        surfaceContainer: scheme.chrome,
        outline: scheme.border,
        outlineVariant: scheme.border,
      ),
      scaffoldBackgroundColor: scheme.chrome,
      appBarTheme: baseTheme.appBarTheme.copyWith(
        backgroundColor: scheme.chrome,
      ),
      cardTheme: baseTheme.cardTheme.copyWith(color: scheme.base),
      dialogTheme: baseTheme.dialogTheme.copyWith(
        backgroundColor: scheme.surface,
      ),
      bottomSheetTheme: baseTheme.bottomSheetTheme.copyWith(
        backgroundColor: scheme.surface,
        dragHandleColor: accent.withValues(alpha: 0.45),
      ),
      dividerTheme: baseTheme.dividerTheme.copyWith(color: scheme.border),
      listTileTheme: baseTheme.listTileTheme.copyWith(
        iconColor: accent,
        selectedColor: accent,
        selectedTileColor: accent.withValues(alpha: 0.12),
      ),
      checkboxTheme: baseTheme.checkboxTheme.copyWith(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return scheme.base;
        }),
        checkColor: WidgetStatePropertyAll(onAccent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accent,
          foregroundColor: onAccent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: AppTypography.bodySmall,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: AppTypography.bodySmall,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: baseTheme.inputDecorationTheme.copyWith(
        fillColor: scheme.base,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      extensions: [
        semantic.copyWith(
          bodyBackground: scheme.base,
          chromeSurface: scheme.chrome,
          border: scheme.border,
          subtleSurface: scheme.base,
        ),
      ],
    );
  }
}

/// Dart `extension` gắn thêm getter lên kiểu có sẵn (`BuildContext`) tương tự
/// `DateTimeFormatting` trong `date_time_ext.dart`.
///
/// Trong hàm `build(BuildContext context)`, thay vì viết dài:
///   `Theme.of(context).colorScheme.primary`
/// có thể viết gọn:
///   `context.colorScheme.primary`
/// Toán tử `?? AppSemanticColors.light` phòng trường hợp widget chạy trong môi
/// trường chưa gắn `AppTheme` (như widget test lẻ) để không bị trả về `null`.
extension AppThemeContext on BuildContext {
  ThemeData get appTheme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
