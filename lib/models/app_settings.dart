import 'package:just_a_note_app/core/theme/theme.dart';

class AppSettings {
  final AppAccentColor accentColor;
  final bool confirmBeforeDelete; // Hỏi xác nhận trước khi chuyển vào Trash (Note, Archive)
  final bool autoFocusOnEdit; // Tự bật bàn phím khi mở xem ghi chú cũ
  final bool
  showCharacterCount; // Hiển thị bộ đếm số ký tự trong NoteEditorScreen
  final bool
  moveCheckedToBottom; // Chuyển công việc đã hoàn thành xuống cuối (Todo)
  // null = thư mục Downloads mặc định; khác null = SAF tree URI (Android) hoặc path tùy chỉnh
  final String? exportPath;
  final String? exportPathLabel;

  const AppSettings({
    this.accentColor = AppAccentColor.inkBlack,
    this.confirmBeforeDelete = true,
    this.autoFocusOnEdit = false,
    this.showCharacterCount = true,
    this.moveCheckedToBottom = true,
    this.exportPath,
    this.exportPathLabel,
  });

  // Chuyển cấu hình thành Map<String, String> (Key - Value) để lưu vào bảng settings
  Map<String, String> toMap() {
    return {
      'accentColor': accentColor.name,
      'confirmBeforeDelete': confirmBeforeDelete.toString(),
      'autoFocusOnEdit': autoFocusOnEdit.toString(),
      'showCharacterCount': showCharacterCount.toString(),
      'moveCheckedToBottom': moveCheckedToBottom.toString(),
      'exportPath': exportPath ?? '',
      'exportPathLabel': exportPathLabel ?? '',
    };
  }

  // Đọc Map<String, String> (Key - Value) từ SQLite chuyển ngược lại thành AppSettings
  factory AppSettings.fromMap(Map<String, String> map) {
    final rawExportPath = map['exportPath']?.trim();
    final rawExportPathLabel = map['exportPathLabel']?.trim();
    return AppSettings(
      accentColor: AppAccentColor.fromName(map['accentColor']),
      confirmBeforeDelete: (map['confirmBeforeDelete'] ?? 'true') == 'true',
      autoFocusOnEdit: (map['autoFocusOnEdit'] ?? 'false') == 'true',
      showCharacterCount: (map['showCharacterCount'] ?? 'true') == 'true',
      moveCheckedToBottom: (map['moveCheckedToBottom'] ?? 'true') == 'true',
      exportPath: rawExportPath != null && rawExportPath.isNotEmpty
          ? rawExportPath
          : null,
      exportPathLabel:
          rawExportPathLabel != null && rawExportPathLabel.isNotEmpty
          ? rawExportPathLabel
          : null,
    );
  }

  AppSettings copyWith({
    AppAccentColor? accentColor,
    bool? confirmBeforeDelete,
    bool? autoFocusOnEdit,
    bool? showCharacterCount,
    bool? moveCheckedToBottom,
    String? exportPath,
    String? exportPathLabel,
    bool clearExportPath = false,
  }) {
    return AppSettings(
      accentColor: accentColor ?? this.accentColor,
      confirmBeforeDelete: confirmBeforeDelete ?? this.confirmBeforeDelete,
      autoFocusOnEdit: autoFocusOnEdit ?? this.autoFocusOnEdit,
      showCharacterCount: showCharacterCount ?? this.showCharacterCount,
      moveCheckedToBottom: moveCheckedToBottom ?? this.moveCheckedToBottom,
      exportPath: clearExportPath ? null : (exportPath ?? this.exportPath),
      exportPathLabel: clearExportPath
          ? null
          : (exportPathLabel ?? this.exportPathLabel),
    );
  }
}
