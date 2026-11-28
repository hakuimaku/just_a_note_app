import 'package:flutter/material.dart';
import 'package:just_a_note_app/models/app_settings.dart';
import 'package:just_a_note_app/repositories/note_repository.dart';
import 'package:just_a_note_app/ui/viewModels/note_view_model.dart';
import 'package:just_a_note_app/ui/viewModels/tag_view_model.dart';
import 'package:just_a_note_app/models/note.dart';
import 'package:just_a_note_app/models/tag.dart';

class SettingsViewModel extends ChangeNotifier {
  final NoteRepository _repository = NoteRepository();
  final NoteViewModel? noteViewModel;
  final TagViewModel? tagViewModel;
  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;
  List<Note>? _backupNotes;
  List<Tag>? _backupTags;
  AppSettings? _backupSettings;

  SettingsViewModel({this.noteViewModel, this.tagViewModel}) {
    loadSettings();
  }
  // Đọc cấu hình cài đặt từ SQLite khi mở ứng dụng
  Future<void> loadSettings() async {
    _settings = await _repository.getSettings();
    noteViewModel?.onSettingsUpdated(_settings);
    notifyListeners();
  }

  // Hàm chung để lưu cấu hình mới xuống SQLite rồi cập nhật giao diện
  Future<void> _updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    noteViewModel?.onSettingsUpdated(_settings);
    notifyListeners();
    await _repository.saveSettings(newSettings);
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

  // 7. Đặt lại toàn bộ dữ liệu ứng dụng (có giữ bản sao tạm để Hoàn tác)
  Future<void> resetAllAppData() async {
    _backupNotes = await _repository.getAllNotes();
    _backupTags = await _repository.getAllTag();
    _backupSettings = _settings;

    await _repository.clearAllData();
    const defaultSettings = AppSettings();
    await _repository.saveSettings(defaultSettings);
    _settings = defaultSettings;
    noteViewModel?.onSettingsUpdated(_settings);
    await noteViewModel?.loadNotes();
    await tagViewModel?.loadTags();
    notifyListeners();
  }

  // 8. Hoàn tác khi người dùng lỡ bấm Đặt lại toàn bộ dữ liệu
  Future<void> undoResetAppData() async {
    if (_backupNotes == null ||
        _backupTags == null ||
        _backupSettings == null) {
      return;
    }
    await _repository.restoreBackupData(
      notes: _backupNotes!,
      tags: _backupTags!,
      settings: _backupSettings!,
    );
    _settings = _backupSettings!;
    _backupNotes = null;
    _backupTags = null;
    _backupSettings = null;

    noteViewModel?.onSettingsUpdated(_settings);
    await noteViewModel?.loadNotes();
    await tagViewModel?.loadTags();
    notifyListeners();
  }
}
