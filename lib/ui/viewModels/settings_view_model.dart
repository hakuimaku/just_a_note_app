import 'package:flutter/material.dart';
import 'package:just_a_note_app/core/theme/theme.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  // Cờ đánh dấu người dùng đã thao tác đổi setting trước khi loadSettings() hoàn tất
  bool _hasUserModified = false;
  bool _isResettingData = false;

  SettingsViewModel({SettingsRepository? repository})
    : _repository = repository ?? SettingsRepository() {
    loadSettings();
  }

  // Đọc cấu hình cài đặt từ SQLite khi mở ứng dụng
  Future<void> loadSettings() async {
    final loaded = await _repository.getSettings();
    // Nếu trong lúc chờ đọc DB mà người dùng đã kịp gạt nút đổi setting thì không ghi đè ngược
    if (_hasUserModified) return;
    _settings = loaded;
    notifyListeners();
  }

  // Hàm chung: cập nhật RAM trước để UI mượt, có try/catch rollback nếu lưu SQLite lỗi
  Future<void> _updateSettings(AppSettings newSettings) async {
    _hasUserModified = true;
    final previousSettings = _settings;
    _settings = newSettings;
    notifyListeners();
    try {
      await _repository.saveSettings(newSettings);
    } catch (_) {
      _settings = previousSettings;
      notifyListeners();
    }
  }

  Future<void> setAccentColor(AppAccentColor accentColor) async {
    if (_settings.accentColor == accentColor) return;
    await _updateSettings(_settings.copyWith(accentColor: accentColor));
  }

  // 1. Đổi thứ tự sắp xếp ghi chú (Note & Archive)
  Future<void> setSortOrder(NoteSortOrder order) async {
    if (_settings.sortOrder == order) return;
    await _updateSettings(_settings.copyWith(sortOrder: order));
  }

  // 2. Đổi số dòng xem trước nội dung trên thẻ NoteCard (2, 3, hoặc 5 dòng)
  Future<void> setMaxPreviewLines(int lines) async {
    if (_settings.maxPreviewLines == lines) return;
    await _updateSettings(_settings.copyWith(maxPreviewLines: lines));
  }

  // 3. Bật/tắt hỏi xác nhận trước khi chuyển vào Thùng rác
  Future<void> setConfirmBeforeDelete(bool value) async {
    if (_settings.confirmBeforeDelete == value) return;
    await _updateSettings(_settings.copyWith(confirmBeforeDelete: value));
  }

  // 4. Bật/tắt tự động mở bàn phím khi xem ghi chú cũ
  Future<void> setAutoFocusOnEdit(bool value) async {
    if (_settings.autoFocusOnEdit == value) return;
    await _updateSettings(_settings.copyWith(autoFocusOnEdit: value));
  }

  // 5. Bật/tắt hiển thị bộ đếm số ký tự trong màn hình soạn thảo
  Future<void> setShowCharacterCount(bool value) async {
    if (_settings.showCharacterCount == value) return;
    await _updateSettings(_settings.copyWith(showCharacterCount: value));
  }

  // 6. Bật/tắt chuyển công việc đã hoàn thành xuống cuối (dành cho Todo)
  Future<void> setMoveCheckedToBottom(bool value) async {
    if (_settings.moveCheckedToBottom == value) return;
    await _updateSettings(_settings.copyWith(moveCheckedToBottom: value));
  }

  Future<void> setExportPath(String path, {String? label}) async {
    final normalizedPath = path.trim();
    if (normalizedPath.isEmpty) {
      await resetExportPath();
      return;
    }
    final normalizedLabel = label?.trim();
    final effectiveLabel =
        normalizedLabel != null && normalizedLabel.isNotEmpty
        ? normalizedLabel
        : normalizedPath;
    if (_settings.exportPath == normalizedPath &&
        _settings.exportPathLabel == effectiveLabel) {
      return;
    }
    await _updateSettings(
      _settings.copyWith(
        exportPath: normalizedPath,
        exportPathLabel: effectiveLabel,
      ),
    );
  }

  Future<void> resetExportPath() async {
    if (_settings.exportPath == null && _settings.exportPathLabel == null) {
      return;
    }
    await _updateSettings(_settings.copyWith(clearExportPath: true));
  }

  // Trả snapshot về cho ngữ cảnh gọi (SnackBar) tự quản lý vòng đời, tránh xung đột khi reset liên tiếp
  Future<AppDataSnapshot?> resetAllAppData({
    Future<void> Function()? onReloadData,
  }) async {
    if (_isResettingData) return null;
    _isResettingData = true;
    try {
      final snapshot = await _repository.resetAndCreateBackup(_settings);
      _hasUserModified = true;
      _settings = const AppSettings();
      notifyListeners();
      if (onReloadData != null) {
        await onReloadData();
      }
      return snapshot;
    } finally {
      _isResettingData = false;
    }
  }

  Future<bool> undoResetAppData(
    AppDataSnapshot snapshot, {
    Future<void> Function()? onReloadData,
  }) async {
    if (_isResettingData) return false;
    _isResettingData = true;
    try {
      await _repository.restoreBackup(snapshot);
      _hasUserModified = true;
      _settings = snapshot.settings;
      notifyListeners();
      if (onReloadData != null) {
        await onReloadData();
      }
      return true;
    } finally {
      _isResettingData = false;
    }
  }
}
